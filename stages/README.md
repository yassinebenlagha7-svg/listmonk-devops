# Listmonk on GKE · 16-stage workshop

Follow one club newsletter from the source checkout to a captured email. Each lesson includes an explanation you can give aloud, links to the implementation and a checkpoint.

**[Start at stage 01](01-local.md)** · **[Present in five minutes](14-live-demo.md)** · **[Nine-minute walkthrough and questions](../docs/walkthrough.md)**

## Choose your route

- **Already deployed?** Confirm `kubectl config current-context` privately, check [stage 13](13-verification.md) and present [stage 14](14-live-demo.md). Use stages 07–12 to answer questions. Skip publishing, provisioning, installation and cleanup.
- **Only a laptop?** Complete stages 01–02, use local URLs for the Adminer and Mailpit exercises and run `make test`.
- **New GKE environment?** Work through 01–06 in order. Stage 06 installs the whole stack. Complete Portainer's first login promptly. Then inspect each component in 07–12.

```mermaid
flowchart TD
  A["01–02 · Local lab and build"] --> B["03 · Docker Hub"]
  B --> C["04–06 · GKE, DNS and deployment"]
  C --> D["07–09 · Data, Pods and routing"]
  D --> E["10–12 · Adminer, Portainer and Mailpit"]
  E --> F["13–14 · Verify and present"]
  F -->|If needed| G["15 · Troubleshoot"]
  F -->|After assessment| H["16 · Recovery and cleanup"]
```

## All stages

| Stage | Lesson | What you can demonstrate |
|---|---|---|
| 01 | [Run the local lab](01-local.md) | Open the app and capture a local message. |
| 02 | [Build Listmonk from source](02-image.md) | Match the upstream commit and inspect the runtime image. |
| 03 | [Publish to Docker Hub](03-docker-hub.md) | Connect a published tag to both Kubernetes containers. |
| 04 | [Create or inspect GKE](04-gke.md) | Identify the cluster, worker nodes and regional address. |
| 05 | [Connect DNS to the load balancer](05-dns.md) | Map five hostnames to one reserved IP. |
| 06 | [Deploy Helm charts and workloads](06-deploy.md) | Run the installation in dependency order and inspect its namespaces. |
| 07 | [Inspect PostgreSQL and storage](07-postgresql.md) | Identify which data survives Pod replacement. |
| 08 | [Trace a running Listmonk Pod](08-listmonk.md) | Connect the image, installer, health checks and Service endpoint. |
| 09 | [Trace Traefik and HTTPS](09-traefik-tls.md) | Follow an HTTPS request from the shared IP to the correct application. |
| 10 | [Prove a saved list reached PostgreSQL](10-adminer.md) | Match one Listmonk list to a database query in Adminer. |
| 11 | [Inspect Kubernetes in Portainer](11-portainer.md) | Match Portainer's view to kubectl output. |
| 12 | [Capture a test email in Mailpit](12-mailpit.md) | Explain the SMTP and web ports with one captured subject. |
| 13 | [Verify the repository and live system](13-verification.md) | Separate static tests, cluster checks and browser evidence. |
| 14 | [Present the project live](14-live-demo.md) | Deliver a five-minute walkthrough or expand it to nine minutes. |
| 15 | [Diagnose a failed demonstration](15-troubleshooting.md) | Find which layer failed and demonstrate a working fallback. |
| 16 | [Plan recovery and cleanup](16-recovery.md) | Protect records and uploads before retiring cloud resources. |

## Before starting

Use Bash on Linux or Ubuntu in WSL. Run commands from the deployment repository root. For a new checkout, run the following once.

```bash
git clone https://github.com/yassinebenlagha7-svg/listmonk-devops.git
cd listmonk-devops
git log -1 --oneline
```

| Task | What you need |
|---|---|
| Local rehearsal | Git, Docker with Compose v2, Make, curl, Python 3 and PyYAML |
| Publish a build | A Docker Hub repository you can publish to |
| Deploy to GKE | Billing-enabled Google Cloud project, gcloud, GKE auth plugin, kubectl, Helm, OpenSSL, Python bcrypt, dig and a domain you control |
| Run all CI checks locally | ShellCheck, yamllint and kubeconform in addition to Python and PyYAML |

**Keep private** — `.env`, `.env.lab`, `.secrets/`, database archives, logs and subscriber records. Use demo-only data. The domains, IP address and image tag shown throughout match the checked-in example. Substitute your configuration for a new deployment.

[Project home](../README.md) · [Kubernetes reference](../kubernetes/README.md) · [Read-only command sheet](../kubernetes/cheatsheet.md)

The staged format takes inspiration from [the DevOps course workshop](https://github.com/Mohammed-Alhuraibi/DevOps_course).
