# Listmonk workshop

Follow one message from the source build to an SMTP inbox. Use Bash in Linux or WSL. Steps 1 and 2 work without Google Cloud credentials.

| Stage | Task | What to show |
|---|---|---|
| 1 | [Local rehearsal](01-local.md) | An isolated PostgreSQL database, the admin UI and a test message |
| 2 | [Build from source](02-image.md) | How Vue and Go become one tagged image |
| 3 | [GKE and DNS](../kubernetes/stages/01-cluster.md) | A reserved IP and five A records |
| 4 | [Workloads and storage](../kubernetes/stages/02-workloads.md) | How a Service selects a pod and where its data lives |
| 5 | [Ingress and TLS](../kubernetes/stages/03-routing.md) | Host rules, certificates and authentication |
| 6 | [Live demonstration](../game-day/README.md) | A five-minute walkthrough and a recovery plan |

**Already deployed?** Go straight to the [read-only command sheet](../kubernetes/cheatsheet.md). There is no need to run deployment scripts to demonstrate a working cluster.

The staged format takes inspiration from [the DevOps course workshop](https://github.com/Mohammed-Alhuraibi/DevOps_course). This lab follows Listmonk on GKE.
