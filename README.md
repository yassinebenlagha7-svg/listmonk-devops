# Listmonk on Google Kubernetes Engine

[![CI](https://github.com/yassinebenlagha7-svg/listmonk-devops/actions/workflows/lint.yml/badge.svg?branch=main)](https://github.com/yassinebenlagha7-svg/listmonk-devops/actions/workflows/lint.yml)
[![Listmonk v6.2.0](https://img.shields.io/badge/Listmonk-v6.2.0-2355aa)](docs/source-version.txt)
[![Kubernetes](https://img.shields.io/badge/Kubernetes-GKE-326CE5)](kubernetes/README.md)

A university club saves a mailing list, drafts a newsletter and checks a test email. Follow that example from the [Listmonk source](https://github.com/knadh/listmonk) to a custom Docker image, a running GKE workload and persistent PostgreSQL storage.

**[Open all 16 stages →](stages/README.md)** · **[Start the live demo →](stages/14-live-demo.md)** · [Detailed walkthrough](docs/walkthrough.md)

| Time available | Open | What you will see |
|---|---|---|
| 2 minutes | [Build](docs/walkthrough.md#2-image-build) · [Running Pods](docs/walkthrough.md#5-running-pods) · [Live database](docs/walkthrough.md#7-live-database) | Connect the source code, image tag and saved record. |
| 5 minutes | [Live demo](game-day/README.md) | Show the existing cluster, routes and test inbox. |
| 9 minutes | [Complete walkthrough](docs/walkthrough.md) | Follow ten steps with source links, terminal checks and practice questions. |
| Full setup | [16-stage workshop](stages/README.md) · [Kubernetes guide](kubernetes/README.md) | Rehearse locally, build from source and deploy to GKE. |

[Read-only commands](kubernetes/cheatsheet.md) · [If a check fails](docs/walkthrough.md#if-a-check-fails) · [Local rehearsal](stages/01-local.md)

## Workshop by topic

[01 Local lab](stages/01-local.md) · [02 Build](stages/02-image.md) · [03 Docker Hub](stages/03-docker-hub.md) · [04 GKE](stages/04-gke.md) · [05 DNS](stages/05-dns.md) · [06 Deploy](stages/06-deploy.md)

[07 PostgreSQL](stages/07-postgresql.md) · [08 Listmonk](stages/08-listmonk.md) · [09 Traefik and TLS](stages/09-traefik-tls.md) · [10 Adminer](stages/10-adminer.md) · [11 Portainer](stages/11-portainer.md) · [12 Mailpit](stages/12-mailpit.md)

[13 Verification](stages/13-verification.md) · [14 Live demo](stages/14-live-demo.md) · [15 Troubleshooting](stages/15-troubleshooting.md) · [16 Recovery](stages/16-recovery.md)

## Architecture

```mermaid
flowchart TD
  A["Browser"] --> B["Google Cloud load balancer"]
  B --> T["Traefik · ports 80 and 443"]
  C["cert-manager"] -.->|TLS certificates| T
  T -->|apex| L["Listmonk · 9000"]
  T -->|dbadmin| D["Adminer · 8080"]
  T -->|portainer| P["Portainer CE"]
  T -->|traefik| R["Dashboard"]
  T -->|mail| M["Mailpit inbox · 8025"]
  L -->|SMTP · 1025| M
  D --> DB[("PostgreSQL · 5432")]
  L --> DB
  DB --> V[("Database · 5 GiB")]
  L --> U[("Uploads · 2 GiB")]
```

## Choose a starting point

| Goal | Start here | Expected result |
|---|---|---|
| Inspect the deployment offline | `make test` with Python 3 and PyYAML | [Eight tests](tests/test_stack.py) check the relationship between manifests and local settings. |
| Run without GKE | `make lab` with Docker Compose v2, Python 3 and Make | Open [Listmonk locally](http://127.0.0.1:9000/admin). Follow the [SMTP setup](stages/01-local.md). |
| Build a custom image | [Docker walkthrough](stages/02-image.md) | The same build runs schema migrations and the application. |
| Deploy from scratch | [Prepare GKE](stages/04-gke.md) | Configure your own cluster, IP, image and domain before deploying. |
| Present an existing cluster | [Five-minute demo](game-day/README.md) | Show routing, storage and captured mail without redeploying. |

## Configured endpoints

These addresses describe the checked-in configuration. Use `make verify` with the appropriate cluster context and private `.env` to check availability.

| URL | Service | Protection |
|---|---|---|
| `https://yassinebl.tech/admin` | listmonk | listmonk login |
| `https://listmonk.34-116-181-11.sslip.io/admin` | listmonk (fallback URL, works without our own DNS) | listmonk login |
| `https://dbadmin.yassinebl.tech` | Adminer → PostgreSQL | basic auth + DB login + rate limit |
| `https://portainer.yassinebl.tech` | Portainer CE | Portainer login + rate limit |
| `https://traefik.yassinebl.tech/dashboard/` | Traefik dashboard | basic auth + rate limit |
| `https://mail.yassinebl.tech` | Mailpit inbox for messages routed to its SMTP server | basic auth + rate limit |

## Stack details

* **Cluster**: regional GKE Standard in `europe-central2`, one e2-medium per selected zone at creation (check the current count with `kubectl get nodes`), release channel Regular.
* **listmonk**: image `yassinebl7/listmonk:v1` (`docker/Dockerfile`). An init container runs `--install --idempotent` and then `--upgrade`. Config comes from env vars (ConfigMap `listmonk-config` plus Secrets). Readiness and liveness probes use `/health`. Media uploads are stored on the PVC `listmonk-uploads`.
* **PostgreSQL 17**: a single-replica Deployment on PVC `postgres-data`. On first boot an init script creates the `listmonk` role and database from Secret `pg-app`.
* **Traefik** (Helm `traefik/traefik` 43.3.1): it serves routes defined by its CRDs and standard Ingress. Its LoadBalancer pins the reserved IP.
* **Portainer CE** (Helm `portainer/portainer` 245.6.0): its Service is ClusterIP, and it is reachable only through Traefik.
* **cert-manager** (Helm `jetstack/cert-manager` v1.22.0, CRDs included).
* **Secrets** are generated outside Git by `scripts/create-secrets.sh` on first deploy, or by `scripts/rotate-credentials.sh` on a running stack, and written to `.secrets/credentials.env`.

## Continuous integration

`.github/workflows/lint.yml` runs on every push and pull request: `shellcheck` on `scripts/`, `yamllint` on `kubernetes/`, and `kubeconform` (strict, with CRD schemas for Traefik and cert-manager) on `kubernetes/manifests/`. The final step runs the offline Python tests with PyYAML. Run the same checks locally with `make lint`.

## Repository layout

```
Makefile                             local lab, tests and verification
docker-compose.yml                   loopback-only development stack
stages/                              16 lessons from the local lab to recovery
kubernetes/stages/                   focused Kubernetes reference guides
docs/walkthrough.md                  guided demonstration and practice questions
game-day/                            five-minute live demo
tests/                               offline manifest checks
docker/Dockerfile                    multi-stage: node (UI) -> go + stuffbin -> alpine
kubernetes/manifests/                everything in ns listmonk-prod + routing/TLS, applied in order
  00-namespace.yaml
  04-config.yaml                     listmonk ConfigMap
  05-postgres.yaml                   PVC, init SQL, Deployment, Service
  06-listmonk.yaml                   uploads PVC, Deployment (init: install + upgrade), Service
  07-adminer.yaml
  08-ingress-local.yaml              *.localhost routes for port-forward access
  09-security-middlewares.yaml       https redirect, security headers, basic auth, rate limit
  10-cluster-issuers.yaml            Let's Encrypt prod + staging
  11-certificates.yaml               one Certificate per public host
  12-ingress-public.yaml             public IngressRoutes
  13-public-fallback-sslip.yaml      listmonk on <ip>.sslip.io (public DNS service, own certificate)
  14-mailpit.yaml                    SMTP sink + web inbox, its certificate and route
kubernetes/traefik/values.yaml       Helm values (LoadBalancer, pinned IP)
kubernetes/portainer/values.yaml     Helm values
scripts/                             create-cluster, build-push, create-secrets, deploy,
                                     verify, rotate-credentials, teardown, lint
.github/workflows/lint.yml           CI: shellcheck, yamllint, kubeconform
source/listmonk/                     upstream source (git-ignored, see docs/source-version.txt)
```

The configured addresses and image references appear in multiple manifests. Follow the [configuration checklist](kubernetes/stages/01-cluster.md) when changing the domain, IP or Docker Hub account.

## Deploying from scratch

Prerequisites include Make, PyYAML, OpenSSL, curl, the GKE auth plugin, `gcloud`, `kubectl`, `helm`, `dig`, Docker, `python3-bcrypt`, a Docker Hub account and a domain.

```bash
cp -n .env.example .env                 # project, region, domain, Docker Hub user
git clone https://github.com/knadh/listmonk.git source/listmonk && git -C source/listmonk checkout v6.2.0

docker login
scripts/build-push.sh                # build from source -> push <user>/listmonk:<tag>
scripts/create-cluster.sh            # GKE cluster + reserved static IP; prints the DNS records
# Pause here. Set the five DNS records, IP, hosts and both image references.
# Follow kubernetes/stages/01-cluster.md before continuing.
kubectl config current-context
make test
scripts/deploy.sh                    # Helm charts + manifests, secrets, root URL
scripts/verify.sh                    # pods, PVCs, certificates, DNS, HTTPS
```

After deploying:
* **Portainer**: open `https://portainer.<domain>` **within 5 minutes** to create the admin user. If you miss the window, run `kubectl -n portainer rollout restart deploy/portainer`.
* **listmonk**: log in as `examadmin` (the password is in `.secrets/credentials.env`). `deploy.sh` sets *Settings → General → Root URL* to `https://<domain>`. Check the enabled servers in *Settings → SMTP* privately before testing email.
* **Mailpit**: `deploy.sh` points listmonk's SMTP at `mailpit:1025` and sets the sender to `noreply@<domain>`, when the script’s hostname and sender checks match. With Mailpit as the only enabled server, messages appear at `https://mail.<domain>`. The script checks hostnames, so verify the effective SMTP settings after deployment.
* **Adminer**: pass the basic-auth prompt first, then log in with server `postgres`, user `listmonk` and database `listmonk`.

Local access without DNS: run `kubectl -n traefik port-forward deploy/traefik 8080:8080`, then open `http://listmonk.localhost:8080`, `http://dbadmin.localhost:8080`, `http://portainer.localhost:8080` and `http://traefik.localhost:8080/dashboard/`.

## Operations

| Task | Command |
|---|---|
| Health check | `scripts/verify.sh` |
| Rotate generated credentials after backup | `scripts/rotate-credentials.sh --force` |
| Back up the database | `mkdir -p backups && kubectl -n listmonk-prod exec deploy/postgres -- pg_dump -U postgres -Fc listmonk > "backups/listmonk-$(date +%Y%m%d-%H%M%S).dump"` |
| Certificate status | `kubectl get certificate -A` |
| A certificate is stuck after a DNS fix | Inspect `kubectl get challenge -A` and the affected Certificate events |

`backups/`, `.secrets/` and `.env` are git-ignored.

## Root URL and the sslip.io fallback

listmonk builds every public link (emails, unsubscribe, subscription forms) from *Settings → General → Root URL*. `scripts/deploy.sh` sets it to `https://<DOMAIN>` by default. The fallback host `listmonk.<ip>.sslip.io` keeps working without any DNS of our own, which is useful on a fresh cluster before the registrar records exist. To build public links from it instead, run `ROOT_URL=https://listmonk.34-116-181-11.sslip.io scripts/deploy.sh`.

## Troubleshooting

* **A site doesn't load and the certificate is "TRAEFIK DEFAULT CERT"**: the host's Certificate isn't Ready. That is almost always DNS. Check that `dig +short <host> @8.8.8.8` returns the load balancer IP, then check `kubectl describe challenge -A`.
* **The apex record looks right in the registrar panel but `dig +short <domain>` is empty**: in most registrar panels (get.tech included), the apex record needs an *empty* host name, shown as `@` once saved. A host name such as `root` creates the subdomain `root.<domain>` instead.
* **The listmonk pod is not Ready**: check `kubectl -n listmonk-prod logs deploy/listmonk -c listmonk-install` (schema or migrations) and then `-c listmonk`.

## Cost and cleanup

The cluster, disks, load balancer and reserved address can incur charges. Before cleanup, back up PostgreSQL and uploads separately and confirm the project, region and cluster. The teardown script deletes the cluster and reserved address after confirmation. Review remaining disks and DNS records separately.

```bash
scripts/teardown.sh
```
