#!/usr/bin/env bash
# deploy.sh: provisions infrastructure and deploys the voting app. Run it from the repository root.
#
# What a good deploy script does:
#   - strict mode (set -euo pipefail)
#   - the addresses come from `terraform output`, never typed by hand
#   - the order is: the data machine first, then the worker, then the web machine
#   - a health check after each tier, and a non-zero exit if anything fails
#   - idempotent: running it twice breaks nothing
#
# The application's code is in this repository (vote/, worker/, result/), and every server must run the same code.
set -euo pipefail
cd "$(dirname "$0")"

mkdir -p .secrets

if [[ ${SKIP_TERRAFORM:-false} == true ]]; then
  : "${WEB_IP:?Set WEB_IP when SKIP_TERRAFORM=true}"
  : "${WEB_PRIVATE:?Set WEB_PRIVATE when SKIP_TERRAFORM=true}"
  : "${WORKER_IP:?Set WORKER_IP when SKIP_TERRAFORM=true}"
  : "${DATA_IP:?Set DATA_IP when SKIP_TERRAFORM=true}"
else
  terraform -chdir=terraform init -input=false
  terraform -chdir=terraform apply -input=false -auto-approve

  WEB_IP=$(terraform -chdir=terraform output -raw web_public_ip)
  WEB_PRIVATE=$(terraform -chdir=terraform output -raw web_private_ip)
  WORKER_IP=$(terraform -chdir=terraform output -raw worker_private_ip)
  DATA_IP=$(terraform -chdir=terraform output -raw data_private_ip)
fi

find_key() {
  local pattern="$1"
  for key in ".secrets/$pattern.pem" "$pattern.pem" ".secrets/$pattern"; do
    [ -f "$key" ] && { printf '%s' "$key"; return 0; }
  done
  return 1
}

WEB_KEY=$(find_key "votingapp-web-20261218" || true)
WORKER_KEY=$(find_key "votingapp-worker-20261218" || true)
DATA_KEY=$(find_key "votingapp-data-20261218" || true)

for key in "$WEB_KEY" "$WORKER_KEY" "$DATA_KEY"; do
  [ -n "$key" ] || {
    echo "Missing an SSH PEM file. Put the three existing keys in .secrets/." >&2
    exit 1
  }
done

if [ -z "${DB_PASSWORD:-}" ]; then
  if [ -f .secrets/db-password ]; then
    DB_PASSWORD=$(cat .secrets/db-password)
  else
    DB_PASSWORD=$(openssl rand -hex 24)
  fi
fi
printf '%s' "$DB_PASSWORD" > .secrets/db-password
chmod 600 .secrets/db-password

SSH_KEY_DIR=$(mktemp -d)
trap 'rm -f "$SSH_KEY_DIR/web.pem" "$SSH_KEY_DIR/worker.pem" "$SSH_KEY_DIR/data.pem"; rmdir "$SSH_KEY_DIR"' EXIT
cp "$WEB_KEY" "$SSH_KEY_DIR/web.pem"
cp "$WORKER_KEY" "$SSH_KEY_DIR/worker.pem"
cp "$DATA_KEY" "$SSH_KEY_DIR/data.pem"
chmod 600 "$SSH_KEY_DIR/web.pem" "$SSH_KEY_DIR/worker.pem" "$SSH_KEY_DIR/data.pem"
WEB_KEY="$SSH_KEY_DIR/web.pem"
WORKER_KEY="$SSH_KEY_DIR/worker.pem"
DATA_KEY="$SSH_KEY_DIR/data.pem"

SSH_WEB=(ssh -o StrictHostKeyChecking=accept-new -o BatchMode=yes -i "$WEB_KEY" "ubuntu@$WEB_IP")
SSH_WORKER=(ssh -o StrictHostKeyChecking=accept-new -o BatchMode=yes -o "ProxyCommand=ssh -W %h:%p -o StrictHostKeyChecking=accept-new -i $WEB_KEY ubuntu@$WEB_IP" -i "$WORKER_KEY" "ubuntu@$WORKER_IP")
SSH_DATA=(ssh -o StrictHostKeyChecking=accept-new -o BatchMode=yes -o "ProxyCommand=ssh -W %h:%p -o StrictHostKeyChecking=accept-new -i $WEB_KEY ubuntu@$WEB_IP" -i "$DATA_KEY" "ubuntu@$DATA_IP")

echo "Installing Docker and starting data tier..."
"${SSH_WEB[@]}" 'sudo apt-get update -qq && sudo apt-get install -y -qq docker.io'
"${SSH_WORKER[@]}" 'sudo apt-get update -qq && sudo apt-get install -y -qq docker.io'
"${SSH_DATA[@]}" 'sudo apt-get update -qq && sudo apt-get install -y -qq docker.io'

"${SSH_DATA[@]}" 'sudo systemctl enable --now docker'
"${SSH_DATA[@]}" "sudo mkdir -p /opt/votingapp
sudo docker rm -f postgres redis 2>/dev/null || true
sudo docker volume create votingapp-postgres
sudo docker run -d --name postgres --restart=always --network=host \
  -e POSTGRES_PASSWORD='$(printf '%q' "$DB_PASSWORD")' \
  -e POSTGRES_USER=postgres -e POSTGRES_DB=postgres \
  -v votingapp-postgres:/var/lib/postgresql \
  postgres:18-alpine
sudo docker run -d --name redis --restart=always --network=host redis:alpine"

for attempt in $(seq 1 30); do
  if "${SSH_DATA[@]}" 'sudo docker exec postgres pg_isready -U postgres >/dev/null 2>&1 && sudo docker exec redis redis-cli ping 2>/dev/null | grep -q PONG'; then
    break
  fi
  [ "$attempt" -eq 30 ] && { echo "Data tier did not become ready." >&2; exit 1; }
  sleep 2
done

echo "Deploying worker tier..."
tar czf - worker | "${SSH_WORKER[@]}" 'sudo rm -rf /opt/votingapp && sudo mkdir -p /opt/votingapp && sudo tar xzf - -C /opt/votingapp'
"${SSH_WORKER[@]}" "sudo docker build -t votingapp-worker /opt/votingapp/worker
sudo tee /etc/votingapp-worker.env >/dev/null <<'EOF'
DB_HOST=$DATA_IP
DB_USERNAME=postgres
DB_PASSWORD=$DB_PASSWORD
DB_NAME=postgres
REDIS_HOST=$DATA_IP
VOTING_MODE=every-click
EOF
sudo install -d -m 0755 /etc/systemd/system
sudo tee /etc/systemd/system/worker.service >/dev/null <<'EOF'
$(sed 's/^  //' systemd/worker.service)
EOF
sudo systemctl daemon-reload
sudo systemctl enable worker.service
sudo systemctl restart worker.service"

for attempt in $(seq 1 30); do
  "${SSH_WORKER[@]}" 'sudo systemctl is-active --quiet worker.service' && break
  [ "$attempt" -eq 30 ] && { echo "Worker service did not become active." >&2; exit 1; }
  sleep 2
done

echo "Deploying web tier..."
tar czf - vote result | "${SSH_WEB[@]}" 'sudo rm -rf /opt/votingapp && sudo mkdir -p /opt/votingapp && sudo tar xzf - -C /opt/votingapp'
"${SSH_WEB[@]}" "sudo docker build -t votingapp-vote /opt/votingapp/vote
sudo docker build -t votingapp-result /opt/votingapp/result
sudo tee /etc/votingapp.env >/dev/null <<'EOF'
REDIS_HOST=$DATA_IP
REDIS_PORT=6379
VOTING_MODE=every-click
OPTION_A=Cats
OPTION_B=Dogs
PG_HOST=$DATA_IP
PG_PORT=5432
PG_USER=postgres
PG_PASSWORD=$DB_PASSWORD
PG_DATABASE=postgres
EOF
sudo install -d -m 0755 /etc/systemd/system
sudo tee /etc/systemd/system/vote.service >/dev/null <<'EOF'
$(sed 's/^  //' systemd/vote.service)
EOF
sudo tee /etc/systemd/system/result.service >/dev/null <<'EOF'
$(sed 's/^  //' systemd/result.service)
EOF
sudo systemctl daemon-reload
sudo systemctl enable vote.service result.service
sudo systemctl restart vote.service result.service"

for url in "http://$WEB_IP/" "http://$WEB_IP:8080/"; do
  for attempt in $(seq 1 30); do
    if curl --fail --silent --show-error --max-time 3 "$url" >/dev/null; then break; fi
    [ "$attempt" -eq 30 ] && { echo "Health check failed: $url" >&2; exit 1; }
    sleep 2
  done
done

echo "Deployment complete"
echo "Vote:    http://$WEB_IP/"
echo "Results: http://$WEB_IP:8080/"
