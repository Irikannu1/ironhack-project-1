#!/usr/bin/env bash
# deploy.sh: deploys the voting app on the three servers. Run it from the root of the repository after terraform apply.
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

# ... your deployment goes here
