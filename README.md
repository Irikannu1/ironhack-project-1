# Project 1: the Voting App on three AWS servers

This is the repository of Project 1 of the Ironhack DevOps and Cloud Engineering bootcamp. **Fork it and work in your fork.** The brief, with everything you must build, is in the course.

## What is here

| Path | What it is |
|------|------------|
| `vote/`, `worker/`, `result/` | The application: five services in three languages (Redis and PostgreSQL are the other two). **You may not change this code.** You configure it from the outside |
| `terraform/` | Your infrastructure. `providers.tf` and `variables.tf` are given because the teardown proof relies on them. The other files are yours |
| `deploy.sh` | Your deployment script. It only has a few lines of advice |
| `systemd/` | Your unit files, one per service |
| `verify-teardown.sh` | After your `terraform destroy`, it proves nothing that bills is left in AWS |
| `.lab/handle.sh` | Prints your handle (your IAM user name in lowercase). Terraform and the teardown proof use it. **Do not delete it** |

## Your own README

When you write the project's README (how to provision, deploy and reach the private servers, plus your diagram), **replace this file**. You present the project, so your README is the first thing people read.
