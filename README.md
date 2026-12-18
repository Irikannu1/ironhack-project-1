# Voting App - AWS Deployment

The app runs on three EC2 instances. The web server is public and runs vote and result; the worker and data servers are private. Redis and PostgreSQL run on the data server.

## Architecture

```text
Internet
   |
   | HTTP 80 / 8080
   v
+-------------------+ public subnet
| Web EC2           |
| vote + result     |
+---------+---------+
          |
          | 6379 / 5432
          v
+-------------------+ worker private subnet
| Worker EC2        |
+---------+---------+
          |
          | 6379 / 5432
          v
+-------------------+ data private subnet
| Redis + PostgreSQL|
+-------------------+
```

Private servers are reached through the web server as an SSH jump host.

![AWS architecture and vote flow](docs/architecture.png)

See the [10-minute presentation](docs/README.md), the [HTML slide deck](docs/presentation.html), and the [architecture diagram](docs/architecture.png).

## Prerequisites

- Terraform CLI 1.17.3 and access to the `Ahumanbrain/CatDogVote` Terraform Cloud workspace
- Terraform Cloud CLI authentication and AWS credentials (or dynamic AWS provider credentials) configured for that workspace
- The workspace Terraform variables `student` (your stable lowercase handle, 1-14 characters) and `my_ip` (your public IPv4 in `/32` notation)
- AWS CLI configured locally if running `verify-teardown.sh`
- Bash and SSH
- EC2 key pairs created in AWS:
  - `votingapp-web-20261218`
  - `votingapp-worker-20261218`
  - `votingapp-data-20261218`
- Download each private `.pem` from the AWS key-pair creation and store it in `.secrets/` using these filenames:
  - `.secrets/votingapp-web-20261218.pem`
  - `.secrets/votingapp-worker-20261218.pem`
  - `.secrets/votingapp-data-20261218.pem`
- Your public IPv4 address

Set these Terraform variables in the `CatDogVote` workspace. For local-only Terraform runs, you can instead create `terraform/terraform.tfvars`:

```hcl
my_ip = "YOUR.PUBLIC.IP.ADDRESS/32"
```

## SSH setup in AWS

The key pairs are created in the EC2 console under **Network & Security > Key Pairs** in `us-east-1`. Each uses RSA with the `.pem` format for OpenSSH. AWS only provides each private key file once at creation; keep it private and store it under `.secrets/` with the filenames above. Do not commit or share the PEM files.

After deployment, SSH to the public web host:

```bash
ssh -i .secrets/votingapp-web-20261218.pem ubuntu@WEB_PUBLIC_IP
```

The worker and data hosts have no public IP. Connect through the web host using its key as the proxy identity and the relevant private key for the target host.

```bash
ssh -o "ProxyCommand=ssh -W %h:%p -i .secrets/votingapp-web-20261218.pem ubuntu@WEB_PUBLIC_IP" \
  -i .secrets/votingapp-worker-20261218.pem ubuntu@WORKER_PRIVATE_IP
```

Place the PEM files in `.secrets/`:

```text
.secrets/votingapp-web-20261218.pem
.secrets/votingapp-worker-20261218.pem
.secrets/votingapp-data-20261218.pem
```

## Deploy

```bash
./deploy.sh
```

The script initializes and applies Terraform, installs Docker, starts Redis and PostgreSQL, deploys the worker, deploys vote and result with systemd, and performs HTTP health checks.

Terraform state and runs use the configured Terraform Cloud workspace. Authenticate the CLI to Terraform Cloud before running the script; the workspace must have AWS credentials, and its `student` and `my_ip` variables must be set.

If infrastructure is already applied, the app-only deploy can use its Terraform outputs without running Terraform again:

```bash
SKIP_TERRAFORM=true \
WEB_IP="WEB_PUBLIC_IP" WEB_PRIVATE="WEB_PRIVATE_IP" \
WORKER_IP="WORKER_PRIVATE_IP" DATA_IP="DATA_PRIVATE_IP" \
./deploy.sh
```

## Service Status

```bash
ssh -i .secrets/votingapp-web-20261218.pem ubuntu@WEB_PUBLIC_IP \
  systemctl status vote.service

ssh -i .secrets/votingapp-web-20261218.pem ubuntu@WEB_PUBLIC_IP \
  systemctl status result.service

ssh -o "ProxyCommand=ssh -W %h:%p -i .secrets/votingapp-web-20261218.pem ubuntu@WEB_PUBLIC_IP" \
  -i .secrets/votingapp-worker-20261218.pem \
  ubuntu@WORKER_PRIVATE_IP systemctl status worker.service
```

## Teardown

```bash
terraform -chdir=terraform destroy
./verify-teardown.sh
```
