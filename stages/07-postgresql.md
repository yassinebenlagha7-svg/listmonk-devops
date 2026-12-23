# 07 · Inspect PostgreSQL and storage

**Stage 7 of 16** · Read-only checks · [All stages](README.md)

Identify which data survives Pod replacement.

> **How to explain it**
>
> PostgreSQL keeps campaign and list records on its own disk. Listmonk stores uploaded media separately. I can replace a Pod and mount its claim again.

## Read the database manifest from top to bottom

Open [05-postgres.yaml](../kubernetes/manifests/05-postgres.yaml). Find the claim, initialization SQL, Deployment and Service. On an empty data directory, the initialization script creates the `listmonk` database and login role. Later, Listmonk creates its application tables.

```mermaid
flowchart TD
  A["Listmonk"] --> B["postgres Service · 5432"]
  C["Adminer"] --> B
  B --> D["PostgreSQL Pod"]
  D --> E[("postgres-data · 5 GiB")]
  A --> F[("listmonk-uploads · 2 GiB")]
```

| Reference | Purpose |
|---|---|
| [listmonk-config](../kubernetes/manifests/04-config.yaml) | Database hostname `postgres`, port `5432` and other ordinary settings |
| `pg-root` | PostgreSQL administrator password |
| `pg-app` | Password for the application's database role |
| `lm-admin` | Initial application administrator password |

## Check the database

```bash
kubectl -n listmonk-prod get deploy postgres
kubectl -n listmonk-prod get svc postgres
kubectl -n listmonk-prod get pvc
kubectl -n listmonk-prod exec deploy/postgres -- pg_isready -h 127.0.0.1 -U listmonk -d listmonk
```

`ClusterIP` gives the database an internal endpoint. The checked-in public routes do not expose PostgreSQL. `pg_isready` checks whether the server accepts connections. Stage 10 tests a database query separately.

**If a claim is Pending**, inspect its events with `kubectl -n listmonk-prod describe pvc postgres-data`. Check scheduling, the StorageClass and disk provisioning. Keep existing claims intact.

## Checkpoint

Look for two Bound claims in listmonk-prod, a ready database replica and an accepting server. A bound volume is separate from a tested backup.

---

← [06 · Deploy Helm charts and workloads](06-deploy.md) &nbsp; | &nbsp; [All stages](README.md) &nbsp; | &nbsp; [08 · Trace a running Listmonk Pod](08-listmonk.md) →
