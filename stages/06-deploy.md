# 06 · Deploy Helm charts and workloads

**Stage 6 of 16** · Cluster write · [All stages](README.md)

Run the installation in dependency order and inspect its namespaces.

> **How to explain it**
>
> Helm installs the shared controllers. The deployment script then creates the application resources in an order that lets each dependency become ready.

## Understand the single deployment command

Read [deploy.sh](../scripts/deploy.sh) before running it. **Stages 07–12 inspect the resources this one script installs.** An existing demo can skip straight to the inspection commands.

```mermaid
flowchart TD
  A["Helm releases and custom resource definitions"] --> B["Namespace and Secrets"]
  B --> C["ConfigMap and PostgreSQL"]
  C --> D["Listmonk and Adminer"]
  D --> E["Root URL and SMTP defaults"]
  E --> F["Routes, certificates and Mailpit"]
```

| Namespace | Contents |
|---|---|
| `cert-manager` | Certificate controller and related components |
| `traefik` | Ingress controller, external Service and dashboard |
| `portainer` | Management application and its persistent data |
| `listmonk-prod` | Listmonk, PostgreSQL, Adminer, Mailpit and application claims |

## Fresh installation or planned update

First run `kubectl config current-context`, check the domain and IP, and run `make test`. Keep your screen private. The script uses the active kubectl context and can update settings and restart Listmonk. Back up existing data before an upgrade.

```bash
scripts/deploy.sh
```

On a **fresh install**, complete Portainer's administrator setup promptly. See [stage 11](11-portainer.md) immediately if its setup window expires. Return here to verify the releases.

## Inspect without redeploying

```bash
helm list -A
kubectl get namespaces
kubectl -n listmonk-prod get deploy,svc,pvc
kubectl -n listmonk-prod get secret pg-root pg-app lm-admin -o name
```

[create-secrets.sh](../scripts/create-secrets.sh) generates credentials on first installation and stores a private local copy in `.secrets/credentials.env`. The installer checks for `pg-app` as its signal. A partial installation can have that one Secret while others are missing. Inspect names privately before diagnosing a failed rollout. Never print credentials during a presentation.

## Checkpoint

Verify Helm releases for cert-manager, Traefik and Portainer. The application namespace should contain four Deployments. Use the following stages to verify each one.

---

← [05 · Connect DNS to the load balancer](05-dns.md) &nbsp; | &nbsp; [All stages](README.md) &nbsp; | &nbsp; [07 · Inspect PostgreSQL and storage](07-postgresql.md) →
