# 08 · Trace a running Listmonk Pod

**Stage 8 of 16** · Read-only checks · [All stages](README.md)

Connect the image, installer, health checks and Service endpoint.

> **How to explain it**
>
> The Deployment manages the desired Pod count. The Service uses labels to find a ready backend even when a replacement Pod gets a different IP.

## Match three parts of the YAML

Open [06-listmonk.yaml](../kubernetes/manifests/06-listmonk.yaml). Find `app: listmonk` in the Pod template and the Service selector. Then follow port `9000` from the Service to the container.

1. `listmonk-install` runs `--install --idempotent` and then `--upgrade` using the chosen build. The main container waits until initialization succeeds.
2. The application reads its [ConfigMap](../kubernetes/manifests/04-config.yaml) and the `pg-app` Secret. Its media directory `/listmonk/uploads` mounts the 2 GiB claim.
3. Both probes use `/health`. A failed readiness check keeps a Pod out of normal traffic. Repeated liveness failures trigger a container restart.

## Find the actual endpoint

```bash
kubectl -n listmonk-prod get deploy listmonk -o wide
kubectl -n listmonk-prod get pods -l app=listmonk -o wide --show-labels
kubectl -n listmonk-prod get svc listmonk
kubectl -n listmonk-prod get endpointslices -l kubernetes.io/service-name=listmonk
kubectl -n listmonk-prod get pods -l app=listmonk -o jsonpath='{.items[*].status.containerStatuses[*].imageID}{"\n"}'
```

Compare the requested image under `IMAGES` with stage 03. Match the ready Pod IP to an EndpointSlice address. The last command shows the runtime image identity. Compare the corresponding platform digest when checking an exact build.

**If the Pod is Running but the site fails**, inspect readiness and selectors. If it is stuck in Init, inspect [installer diagnostics](15-troubleshooting.md) privately. Listmonk uses one replica with `Recreate`, so an update may interrupt requests.

## Checkpoint

The ready Pod matches the Service selector, the endpoint IP is present and the requested image is the expected release.

---

← [07 · Inspect PostgreSQL and storage](07-postgresql.md) &nbsp; | &nbsp; [All stages](README.md) &nbsp; | &nbsp; [09 · Trace Traefik and HTTPS](09-traefik-tls.md) →
