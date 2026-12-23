# 15 · Diagnose a failed demonstration

**Stage 15 of 16** · Private diagnostics · [All stages](README.md)

Find which layer failed and demonstrate a working fallback.

> **How to explain it**
>
> I check DNS, TLS, the router, the Service and the Pod in order. A local connection can help isolate the public entry point.

## Start with the symptom

| Symptom | First check | What to inspect |
|---|---|---|
| Wrong cluster | `kubectl config current-context` | Project, region and cluster name |
| DNS gives no answer | `dig +short A yassinebl.tech` | A record and reserved address |
| Certificate warning | `kubectl get challenges -A` | Issuer, DNS and HTTP-01 solver status |
| 401 on Adminer or Mailpit | Host's authentication middleware | Expected basic-auth gate before the backend |
| 404 on a public URL | `kubectl get ingressroutes.traefik.io -A` | Host, path and entry point |
| 503 | [EndpointSlice check](08-listmonk.md) | Ready Pods, labels and Service port |
| ImagePullBackOff | Pod events | Registry name, tag, architecture and pull access |
| Pending claim | `kubectl -n listmonk-prod get pvc` | StorageClass and scheduling events |
| Stuck in Init | Installer logs below | Database readiness and schema setup |

## Investigate off screen

```bash
kubectl -n listmonk-prod get events --sort-by=.metadata.creationTimestamp
kubectl -n listmonk-prod logs deploy/listmonk -c listmonk-install --tail=30
kubectl -n listmonk-prod logs deploy/listmonk -c listmonk --tail=30
```

## Reach the application when public routing is unavailable

In terminal A, keep this temporary connection running on loopback.

```bash
kubectl -n listmonk-prod port-forward svc/listmonk 19000:9000
```

In terminal B, check the application.

```bash
curl -fsS http://127.0.0.1:19000/health
```

Open [the forwarded admin page](http://127.0.0.1:19000/admin). This reaches a selected cluster Pod through the Kubernetes API and bypasses public DNS, the external load balancer, Traefik and its TLS handling. Stop terminal A with Ctrl+C. If the cluster is unreachable, show the prepared local lab or the repository instead.

## Checkpoint

Explain which path succeeded and which component still needs investigation. Avoid restarting or deleting resources to make a demonstration work.

---

← [14 · Present the project live](14-live-demo.md) &nbsp; | &nbsp; [All stages](README.md) &nbsp; | &nbsp; [16 · Plan recovery and cleanup](16-recovery.md) →
