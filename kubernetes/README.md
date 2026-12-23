# Kubernetes lab

[All 16 stages](../stages/README.md) · [Deploy](../stages/06-deploy.md) · [Verify](../stages/13-verification.md)

[Cluster and DNS](stages/01-cluster.md) · [Workloads and storage](stages/02-workloads.md) · [Routing and TLS](stages/03-routing.md) · [Command sheet](cheatsheet.md)

| Namespace | Responsibilities | Source |
|---|---|---|
| `listmonk-prod` | App, PostgreSQL, Adminer, Mailpit, claims and app routes | [Manifests](manifests/) |
| `traefik` | Public load balancer, HTTP and HTTPS entry points, dashboard | [Helm values](traefik/values.yaml) |
| `cert-manager` | Certificate issuance and renewal | [Installer](../scripts/deploy.sh) and [issuers](manifests/10-cluster-issuers.yaml) |
| `portainer` | Workload management and its own data volume | [Helm values](portainer/values.yaml) |

**Deployment order matters.** Helm installs the controllers and their custom resource definitions. Then the deployment script creates the namespace, checks for Secrets, waits for PostgreSQL and starts the application. Finally it applies the routes and certificates. Applying the manifests directory alone would skip important prerequisites.
