# 14 · Present the project live

**Stage 14 of 16** · Read-only demo · [All stages](README.md)

Deliver a five-minute walkthrough or expand it to nine minutes.

> **How to explain it**
>
> I packaged an open-source newsletter platform and deployed it on GKE. I’ll follow the build into Kubernetes, then show where the application stores a club mailing list.

## Before screen sharing

Run [stage 13](13-verification.md) privately. Sign in to each page, prepare the list from [stage 10](10-adminer.md), and keep a safe captured message available if possible. Hide notifications and close private files. Keep a WSL terminal open at the repository root.

## Five-minute route

| Time | Open | What to say or demonstrate |
|---|---|---|
| 0:00 | [Source](../docs/source-version.txt) and [Dockerfile](../docker/Dockerfile) | Point out the upstream version, Node, Go and Alpine. |
| 0:40 | [Docker Hub](https://hub.docker.com/r/yassinebl7/listmonk/tags) and [Deployment](../kubernetes/manifests/06-listmonk.yaml) | Match the tag to the installer and server images. |
| 1:15 | WSL commands below | Count ready nodes. Identify the image and the two application claims. |
| 2:00 | [Traefik](09-traefik-tls.md) | Compare the two host rules behind one IP and explain TLS. |
| 2:45 | [Listmonk and Adminer](10-adminer.md) | Show the same private list in the app and the SQL count. |
| 3:35 | [Portainer](11-portainer.md) | Match the namespace, workload and replicas. |
| 4:05 | [Mailpit](12-mailpit.md) | Show a prepared subject or explain the two ports with the manifest. |
| 4:35 | [CI](13-verification.md) | Explain the tests, one-replica downtime risk and recovery plan. |

```bash
kubectl get nodes
kubectl -n listmonk-prod get deploy listmonk -o wide
kubectl -n listmonk-prod get pods,svc,pvc
kubectl -n traefik get svc traefik
kubectl get certificate -A
```

## If the professor asks for more

Use the [nine-minute tutorial and 24 questions](../docs/walkthrough.md) for file-by-file explanations. If a site fails, go to [stage 15](15-troubleshooting.md). Use the [local lab](01-local.md) only as a clearly identified fallback.

**Closing line** — “A saved list lives in PostgreSQL, uploads have their own disk, and Traefik routes browser requests. I would test restoration of both data stores and add database failover next.”

## Checkpoint

Cover the source, image, runtime, route, data and one limitation without changing the live deployment.

---

← [13 · Verify the repository and live system](13-verification.md) &nbsp; | &nbsp; [All stages](README.md) &nbsp; | &nbsp; [15 · Diagnose a failed demonstration](15-troubleshooting.md) →
