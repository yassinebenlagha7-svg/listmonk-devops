# listmonk on Kubernetes (GKE + Traefik)

A production-like deployment of [listmonk](https://github.com/knadh/listmonk) (v6.2.0), a self-hosted newsletter and mailing-list manager, on Google Kubernetes Engine.

| URL | Service |
|---|---|
| `https://<domain>` | listmonk (custom image built from source) |
| `https://dbadmin.<domain>` | Adminer → PostgreSQL |
| `https://portainer.<domain>` | Portainer CE (cluster monitoring) |
| `https://traefik.<domain>/dashboard/` | Traefik dashboard (basic auth) |

## Architecture

```
            DNS  A @, portainer, dbadmin, traefik  ->  static IP
                                │
                 GCP L4 LoadBalancer (Service type=LoadBalancer)
                                │
     ┌──────────────── Traefik v3 (ns: traefik) ────────────────┐
     │ :80 -> 301 https   :443 TLS (Let's Encrypt HTTP-01, PVC) │
     └───┬──────────────┬──────────────────┬───────────────┬────┘
         │ Host(domain) │ Host(dbadmin.)   │ Host(portainer.) │ Host(traefik.)
         ▼              ▼                  ▼               ▼
   listmonk svc     adminer svc     portainer svc    api@internal
   (ns listmonk)    (ns listmonk)   (ns portainer)   + basicAuth middleware
         │              │
         └──────┬───────┘
                ▼
     postgres (StatefulSet, headless svc, 10Gi PD)
```

* **listmonk**: a Deployment using `docker.io/<user>/listmonk:v1`. An init container waits for Postgres, then runs `--install --idempotent` and `--upgrade`. Config comes from env vars (ConfigMap plus Secret). Uploads are stored on a PVC, and `/health` backs the probes.
* **PostgreSQL 17**: a StatefulSet with a `volumeClaimTemplate` on `standard-rwo` (GCE PD CSI).
* **Traefik**: official Helm chart, pinned to 43.3.0. It is the default IngressClass, serves standard `Ingress` resources and its own CRDs, uses a reserved static IP, and stores ACME certificates on a PVC.
* **Portainer CE**: official Helm chart, pinned to 245.5.0. Its Service is ClusterIP and it is exposed only via Traefik.
* **Secrets** never live in git. `scripts/create-secrets.sh` builds them from `.env`.

## Repository layout

```
docker/Dockerfile            multi-stage build: node (frontend) -> go + stuffbin -> alpine
kubernetes/namespaces.yaml
kubernetes/postgres/         StatefulSet + headless Service
kubernetes/listmonk/         Deployment, ConfigMap, PVC, Service
kubernetes/adminer/          Deployment + Service
kubernetes/traefik/          Helm values + basic-auth Middleware
kubernetes/portainer/        Helm values
kubernetes/ingress/          Ingress rules for all hostnames
scripts/                     create-cluster, build-push, create-secrets, deploy, verify, teardown
source/listmonk/             upstream source (git-ignored, see docs/source-version.txt)
```

## Deploying

Prerequisites: `gcloud`, `kubectl`, `helm`, Docker (with WSL integration enabled if you use WSL), a Docker Hub account and a domain.

```bash
cp .env.example .env              # fill in project, domain, Docker Hub user, passwords
git clone https://github.com/knadh/listmonk.git source/listmonk && git -C source/listmonk checkout v6.2.0

docker login
scripts/build-push.sh             # docker build from source -> push <user>/listmonk:v1
scripts/create-cluster.sh         # GKE cluster + static IP; prints the DNS records to add
#   -> add the A records at the registrar, wait for DNS to propagate
scripts/deploy.sh                 # Traefik, Postgres, listmonk, Adminer, Portainer, Ingress
scripts/verify.sh                 # pods, PVCs, DNS, HTTPS checks
```

After deploying:
* **Portainer**: open `https://portainer.<domain>` **within 5 minutes** to create the admin user. If you miss the window, run `kubectl -n portainer rollout restart deploy/portainer`.
* **listmonk**: log in with `LISTMONK_ADMIN_USER`, then set *Settings → General → Root URL* to `https://<domain>`.
* **Adminer**: choose the PostgreSQL system. The server is `postgres.listmonk.svc.cluster.local` and the credentials are those in `.env`.

## Cost and cleanup

The cluster is 2 × e2-medium (zonal) with a few small PDs, which costs roughly $2/day. Delete it when you're done:

```bash
scripts/teardown.sh
```
