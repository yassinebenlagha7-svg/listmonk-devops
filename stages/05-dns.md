# 05 · Connect DNS to the load balancer

**Stage 5 of 16** · DNS setup · [All stages](README.md)

Map five hostnames to one reserved IP.

> **How to explain it**
>
> DNS answers which address to contact. Traefik later chooses which service should receive the request.

## Put the same IP in five A records

Use the IP from stage 04. The checked-in example uses `34.116.181.11`. At your registrar, use the apex notation it requires, often `@` or a blank host.

| Record | Example hostname | Intended destination |
|---|---|---|
| Apex | `yassinebl.tech` | Listmonk |
| `dbadmin` | `dbadmin.yassinebl.tech` | Adminer |
| `portainer` | `portainer.yassinebl.tech` | Portainer |
| `traefik` | `traefik.yassinebl.tech` | Traefik dashboard |
| `mail` | `mail.yassinebl.tech` | Mailpit web inbox |

## Align configuration before deploying

```bash
git grep -nE 'yassinebl\.tech|34[.-]116[.-]181[.-]11|yassinebl7/listmonk' -- kubernetes/
```

1. Set `service.spec.loadBalancerIP` in [Traefik values](../kubernetes/traefik/values.yaml).
2. Match the domain in `.env`, [certificates](../kubernetes/manifests/11-certificates.yaml), [public routes](../kubernetes/manifests/12-ingress-public.yaml) and [Mailpit](../kubernetes/manifests/14-mailpit.yaml).
3. Change every dashed IP in [the sslip.io fallback](../kubernetes/manifests/13-public-fallback-sslip.yaml). It has a separate hostname and certificate.
4. Check both image references from stage 03. Review the changes with `git diff -- kubernetes/`.

## Verify the records

Replace the example domain for another installation.

```bash
domain=yassinebl.tech
for host in "$domain" "dbadmin.$domain" "portainer.$domain" "traefik.$domain" "mail.$domain"; do
  printf '%s ' "$host"
  dig +short A "$host"
done
```

A missing apex answer often means the registrar created the wrong host. Check the actual record and allow for caching. A reserved IP can resolve before the load balancer is serving requests.

## Checkpoint

All five DNS answers point to the reserved address. Stage 09 checks the live load balancer and HTTPS separately.

---

← [04 · Create or inspect GKE](04-gke.md) &nbsp; | &nbsp; [All stages](README.md) &nbsp; | &nbsp; [06 · Deploy Helm charts and workloads](06-deploy.md) →
