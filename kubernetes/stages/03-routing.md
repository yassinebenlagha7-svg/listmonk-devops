# Trace HTTPS from a browser

[09 · Traefik and TLS](../../stages/09-traefik-tls.md) · [10 · Adminer](../../stages/10-adminer.md) · [15 · Troubleshooting](../../stages/15-troubleshooting.md)

For `https://dbadmin.yassinebl.tech`, DNS supplies the same address as the main site. Traefik reads the requested hostname and selects the Adminer route. Its middleware limits requests and requires basic authentication. Adminer then asks for a separate PostgreSQL login.

```bash
kubectl -n traefik get svc traefik
kubectl get ingressroutes.traefik.io -A
kubectl get certificates.cert-manager.io -A
kubectl -n listmonk-prod get ingressroute adminer-public -o yaml
```

Compare the route's `tls.secretName` with the [Certificate](../manifests/11-certificates.yaml). cert-manager handles the HTTP-01 challenge through Traefik. The route redirects normal HTTP traffic to HTTPS while the solver handles the challenge path.

| Observation | Next check |
|---|---|
| No DNS answer | Confirm the A record at the registrar. |
| Default certificate | Check the host and the Certificate's Ready condition, then `kubectl get challenges -A`. |
| 401 at Adminer or Mailpit | The basic-auth gate is responding. Use private credentials outside the presentation. |
| 503 | Check the Service port and ready endpoints, then the pod probes. |

**Experiment** — use the [port-forward commands](../cheatsheet.md) to isolate the application from the public route. If local health works while the public page fails, check DNS, TLS and Traefik before changing the application.
