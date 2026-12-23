# Follow a request into the database

[06 · Deploy](../../stages/06-deploy.md) · [07 · Storage](../../stages/07-postgresql.md) · [08 · Listmonk](../../stages/08-listmonk.md)

Run `scripts/deploy.sh` only after [preparing GKE](01-cluster.md) and checking the current context. On a new deployment initialize Portainer promptly when its route comes online. Store the generated credentials privately.

```mermaid
flowchart TD
  S["Service listmonk · 9000"] -->|app = listmonk| P["Ready Listmonk pod"]
  P -->|SQL| D["Service postgres · 5432"]
  D --> Q["PostgreSQL pod"]
  Q --> V[("postgres-data · 5 GiB")]
  P --> U[("listmonk-uploads · 2 GiB")]
  P -->|SMTP| M["Mailpit · 1025"]
```

```bash
kubectl -n listmonk-prod get deploy,pods,svc,pvc
kubectl -n listmonk-prod get pods -l app=listmonk --show-labels
kubectl -n listmonk-prod get endpointslices -l kubernetes.io/service-name=listmonk
kubectl -n listmonk-prod get configmap listmonk-config -o yaml
```

Compare the pod label with the [Service selector](../manifests/06-listmonk.yaml). Check for an endpoint address and two **Bound** claims. The [ConfigMap](../manifests/04-config.yaml) supplies the database hostname. The pod reads its password from a Secret.

**What happens during an update?** Listmonk and PostgreSQL each use one replica and `Recreate`. Kubernetes stops the existing pod before starting the next one. A replacement reuses the claim, but there can be downtime. A persistent disk alone does not protect against data deletion. Back up the database and uploaded files independently.

Next, [trace the public route](03-routing.md).
