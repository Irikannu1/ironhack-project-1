# AWS Deployment Record

The full 10-minute talk track is in [docs/README.md](README.md), with a navigable [HTML presentation](presentation.html) and [architecture diagram](architecture.png).

## Confirmed deployment

- HCP Terraform applied the AWS infrastructure successfully: 18 resources added, 0 changed, 0 destroyed.
- The app-only deployment reused the verified Terraform outputs and skipped Terraform, leaving the infrastructure untouched.
- Docker images were built on the EC2 hosts. PostgreSQL and Redis run on the private data host; the worker runs on its private host; vote and results run on the public web host under systemd.
- Both public pages were checked with HTTP health checks and opened in the browser:
  - Vote: <http://34.201.26.189/>
  - Results: <http://34.201.26.189:8080/>
- AWS resources are intentionally left running for the presentation. Charges may continue until teardown.

## Issues encountered

| Issue | Resolution |
|---|---|
| The suggested VPC did not match the required public/private tier design. | Used the project's dedicated VPC. |
| Docker was unavailable locally. | Installed Docker and built the app images on the AWS hosts. |
| WSL treated Windows-mounted PEM files as broadly readable. | Staged temporary copies in Linux storage with restrictive permissions for SSH. |
| SSH proxy options were split by shell quoting. | Used Bash argument arrays for the jump-host commands. |
| Non-root app containers could not bind to port 80 (`EACCES`). | Containers now listen on port 8080; Docker publishes host ports 80 and 8080. |
| The initial application health checks failed. | Inspected systemd logs, corrected the port configuration, and redeployed only the app tier. |

No PEM files, database passwords, or Terraform/HCP tokens belong in the repository. The public URLs use plain HTTP and an IP address; no custom domain or TLS certificate is configured.
