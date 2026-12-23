# 09 · Trace Traefik and HTTPS

**Stage 9 of 16** · Read-only checks · [All stages](README.md)

Follow an HTTPS request from the shared IP to the correct application.

> **How to explain it**
>
> Traefik terminates HTTPS and reads the requested hostname. cert-manager obtains the certificates. The host rule determines which backend handles the request.

## Trace one request

```mermaid
flowchart TD
  A["Browser"] --> B["External load balancer"]
  B --> C["Traefik"]
  D["cert-manager"] -.->|TLS Secret| C
  C -->|apex| E["Listmonk · 9000"]
  C -->|dbadmin| F["Adminer · 8080"]
  C -->|portainer| G["Portainer · 9000"]
  C -->|mail| H["Mailpit · 8025"]
  C -->|traefik| I["Internal dashboard"]
```

In [the Traefik dashboard](https://traefik.yassinebl.tech/dashboard/), open **HTTP → Routers**. Compare `listmonk-public` with `adminer-public`. Both use `websecure`. Their host rules, middleware and destinations differ.

| File | What to find |
|---|---|
| [08 · Local routes](../kubernetes/manifests/08-ingress-local.yaml) | Local host rules on a separate entry point |
| [09 · Middleware](../kubernetes/manifests/09-security-middlewares.yaml) | HTTPS redirect, security headers, basic authentication and rate limits |
| [10 · Issuers](../kubernetes/manifests/10-cluster-issuers.yaml) | Let's Encrypt staging and production with HTTP-01 validation |
| [11 · Certificates](../kubernetes/manifests/11-certificates.yaml) | DNS names and the Secret for each host |
| [12 · Public routes](../kubernetes/manifests/12-ingress-public.yaml) | Host, middleware, backend and matching TLS Secret |
| [13 · Fallback](../kubernetes/manifests/13-public-fallback-sslip.yaml) | Separate sslip.io route and certificate |
| [14 · Mailpit](../kubernetes/manifests/14-mailpit.yaml) | Inbox route and certificate alongside the workload |

## Verify the route

```bash
kubectl -n traefik get svc traefik
kubectl get ingressroutes.traefik.io -A
kubectl get certificates.cert-manager.io -A
kubectl -n listmonk-prod get ingressroute adminer-public -o yaml
curl -sSI http://yassinebl.tech
curl -fsS https://yassinebl.tech/health
```

Use your own domain for a new installation. Compare the external IP with stage 05. Look for an HTTPS redirect and a successful health request. Check the host's certificate if the browser warns about TLS. The public routes use a Traefik custom resource, so `kubectl get ingress` alone can miss them.

## Checkpoint

The host resolves to the intended external IP, its certificate is Ready, and the selected Service matches the router rule.

---

← [08 · Trace a running Listmonk Pod](08-listmonk.md) &nbsp; | &nbsp; [All stages](README.md) &nbsp; | &nbsp; [10 · Prove a saved list reached PostgreSQL](10-adminer.md) →
