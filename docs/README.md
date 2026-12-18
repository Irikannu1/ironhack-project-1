# Cats vs Dogs AWS Voting App — 10-Minute Presentation

**Duration:** 10 minutes · **Slides:** 6 · [Open the HTML presentation](presentation.html) · [Architecture diagram](architecture.png)

![Vote and results flow across the AWS tiers](architecture.png)

## Slide 1 — Assignment and individual work (0:45)

**Say:** “I completed this assignment individually, using Copilot as a technical assistant for repository inspection, troubleshooting, and deployment fixes. I made the implementation decisions and checked the result. The goal was to deploy the Cats vs Dogs voting app to AWS and have a working version ready to demonstrate.”

**Show:** The two public app URLs:

- Vote: <http://34.201.26.189/>
- Results: <http://34.201.26.189:8080/>

## Slide 2 — Architecture and vote flow (2:15)

**Say:** “The web tier is the only public application tier. The vote page is served on port 80 and the results page on port 8080. The worker and data tiers are in private subnets. The VPC, routes, security groups, and three EC2 instances are defined in Terraform.”

Walk through the diagram:

1. A visitor opens the vote URL and clicks **Cats** or **Dogs**.
2. The vote app publishes the selection to Redis on the private data server.
3. The worker reads the vote from Redis and writes it to PostgreSQL.
4. The visitor opens the results URL. The results app reads the stored votes from PostgreSQL and renders the totals.

“The private instances have no public IPs. The web server is also the SSH jump host. A NAT Gateway gives private instances outbound access for package installation without making them directly reachable from the internet.”

## Slide 3 — What I deployed (2:00)

**Say:** “I first checked the application and its infrastructure requirements. The supplied VPC was not a match for the required public and private tiers, so the project provisions a dedicated VPC. I configured the HCP Terraform workspace and its AWS dynamic credentials, then reviewed the plan before applying it.”

“Terraform created 18 resources: the VPC, subnets, gateways, routes, security groups, and web, worker, and data EC2 instances. After that, the deployment script installed Docker remotely, started PostgreSQL and Redis, built the application images on EC2, and started the worker, vote, and results services under systemd.”

**Show:** `terraform/network.tf`, `terraform/security.tf`, `terraform/servers.tf`, then `deploy.sh` and `systemd/`.

## Slide 4 — Problems encountered and fixes (2:30)

| Problem | What I did |
|---|---|
| The suggested VPC did not provide the app's required public/private tier layout. | Used the project's dedicated Terraform VPC instead of attaching the app to an unsuitable existing VPC. |
| Docker was not installed locally and time was limited. | Kept the assignment on AWS and let the deployment script install Docker and build images on the EC2 hosts. |
| The Terraform CLI had no persisted HCP token. | Used temporary CLI authentication for the infrastructure run; no token was added to the repository. |
| OpenSSH rejected PEM files on the Windows-mounted WSL path because their permissions appeared as `0777`. | Copied the keys into a private temporary Linux directory with mode `0600` for SSH, without changing or publishing the originals. |
| The SSH jump-host command was assembled as a string, so shell quoting split its options. | Changed it to Bash argument arrays so the proxy command and key paths remain single arguments. |
| The first app deployment failed with `EACCES` because unprivileged containers tried to listen on port 80. | Changed both containers to listen on port 8080 internally and mapped host port 80 to the vote app and host port 8080 to the results app. |
| Re-running deployment could replace the local database password. | Made the script reuse `.secrets/db-password` when it already exists. |

“The first application health check exposed the port-binding problem. I used the systemd logs to find the cause, fixed the container ports, and redeployed only the app tier. I explicitly skipped Terraform on that rerun, so the working infrastructure was left untouched.”

## Slide 5 — Verification and live demo (1:30)

**Say:** “The Terraform apply completed with 18 resources added, zero changed, and zero destroyed. The app-only deployment then built the images, started the services, and passed its HTTP health checks. I opened both pages in the browser: the vote page shows the Cats and Dogs buttons, and the results page loads.”

**Demo cue:** Open the vote URL, click one option, then open or refresh the results URL to show where totals appear. The deployment check verified that both pages load; it did not submit a vote, so make the click live during the presentation.

## Slide 6 — Wrap-up and limitations (1:00)

**Say:** “This demonstrates the complete path from a public vote page, through a queue and worker, to persistent storage and a results page. The work was mine, with AI assistance for troubleshooting and deployment. The main lesson was to verify each layer and use service logs rather than treating a successful infrastructure apply as proof that the application works.”

“These are public-IP URLs over HTTP, not a custom domain or HTTPS, so this is an assignment demo rather than a production security design. I left the AWS resources running for the presentation; AWS charges may continue until the resources are torn down.”

## Presentation checklist

- Keep the vote and results pages open in browser tabs.
- If demonstrating data flow, cast one vote and refresh the results page.
- Do not show or commit PEM files, database passwords, or Terraform/HCP tokens.
- The AWS resources are intentionally still running for the demo.
