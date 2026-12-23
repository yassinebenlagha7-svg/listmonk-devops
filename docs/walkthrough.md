# Listmonk on GKE · A guided demonstration

**Nine minutes · Ten stops · One club newsletter**

A club organiser saves a mailing list. Where does it go? Start with the application, trace the image from GitHub to a running Pod, and find the same list in PostgreSQL. Each stop includes what to open, a short explanation, a check and questions to try.

[Project home](../README.md) · [Five-minute version](../game-day/README.md) · [Setup workshop](../stages/README.md) · [If a check fails](#if-a-check-fails)

## Before sharing the screen

1. Use Bash in Ubuntu or WSL from the repository root. Check `kubectl config current-context` privately. Use the existing cluster. The build, deployment, credential rotation and teardown scripts change resources and stay closed during this tour.
2. Sign in privately. Use a demo-only workspace, prepare an empty private list named `Club demo 742` and an unsent draft, and hide notifications. Keep credentials, real recipients, logs and settings off screen.
3. Run [the cluster checks](../kubernetes/cheatsheet.md) beforehand. If the private `.env` is configured, `make verify` also checks DNS and HTTPS. Use the [Compose lab](../stages/01-local.md) if you need an offline presentation after pulling the images. Identify it as a local demonstration.

## Choose a stop

| Time | Topic | What to establish |
|---|---|---|
| 0:00 | [Project scope](#1-project-scope) | What did I build? |
| 0:40 | [Image build](#2-image-build) | How does the source become a container? |
| 1:35 | [GKE and Helm](#3-gke-and-helm) | Where does Kubernetes run it? |
| 2:30 | [PostgreSQL](#4-postgresql) | Where do the records and files live? |
| 3:25 | [Running Pods](#5-running-pods) | How does the Service find the right Pod? |
| 4:25 | [HTTPS routing](#6-https-routing) | How can five sites share one IP? |
| 5:35 | [Live database](#7-live-database) | Can I prove a saved list reached PostgreSQL? |
| 6:35 | [Test email](#8-test-email) | Where does a test message go? |
| 7:15 | [Operations](#9-operations) | What does Portainer add? |
| 8:00 | [CI and limits](#10-ci-and-limits) | What has been verified? |

## Follow the data

```mermaid
flowchart TD
    A["Browser • main site or dbadmin"] --> B["Cloud load balancer"]
    B --> C["Traefik • HTTPS"]
    C -->|main site| D["Listmonk Service • 9000"]
    C -->|dbadmin host| E["Adminer Service • 8080"]
    D --> F["Listmonk Pod"]
    E --> G["Adminer Pod"]
    F --> H["PostgreSQL Service • 5432"]
    G --> H
    H --> I["PostgreSQL Pod"]
    I --> J[("Records • 5 GiB")]
    F --> K[("Uploads • 2 GiB")]
    F -->|SMTP| L["Mailpit • 1025"]
```

The diagram follows two browser paths to the same database. A saved list is a database record. A media upload is a file. Sending a test creates a separate SMTP conversation.

## 1 Project scope

**0:00 · What did I build?**

[Source record](../docs/source-version.txt) · [Original release](https://github.com/knadh/listmonk/tree/v6.2.0) · [Project map](../README.md)

> I used Listmonk, an open-source newsletter application, for a university club demo. My work starts with its source code. I built the image, deployed it on Google Kubernetes Engine and connected it to a database, HTTPS routes and a test inbox. I’ll show where a club mailing list actually goes.

Start with the [Listmonk dashboard](https://yassinebl.tech/admin) if it is available. Show a demo list and an unsent campaign. A **list** groups recipients. A **campaign** is a message for a group. Switch to GitHub and point to the release and commit in the source record.

The upstream checkout lives in the ignored `source/listmonk` directory on the build machine. This repository contains the build instructions, Kubernetes resources, automation and checks.

```bash
git log -1 --oneline
cat docs/source-version.txt
```

**What to look for** — The first revision identifies the deployment repository on your laptop. The second identifies the application source, Listmonk v6.2.0 at `ef0a758`. They have different histories.

<details>
<summary>Practice questions · 2</summary>

**Why are there two repositories?**

The upstream project supplies the application. Keeping deployment files separate lets me change infrastructure without maintaining a fork of the application.

**What is the shortest explanation of the project?**

I packaged Listmonk from source and ran it on GKE. Traefik routes users to the app. PostgreSQL keeps the records and Mailpit can capture a test email.

</details>

## 2 Image build

**0:40 · How does the source become a container?**

[Node](../docker/Dockerfile#L11-L26) · [Go and stuffbin](../docker/Dockerfile#L29-L44) · [Alpine](../docker/Dockerfile#L47-L61) · [Build and push](../scripts/build-push.sh#L7-L19) · [Docker Hub tags](https://hub.docker.com/r/yassinebl7/listmonk/tags)

> The first stage builds the web interface. The second compiles the Go server and bundles the interface into it. I copy the finished program into Alpine. This keeps Node and the Go compiler out of the runtime image.

Follow `COPY --from=frontend` and `COPY --from=backend`. Node builds Vue and the email editor. `stuffbin` packages the assets, SQL and templates with the binary. The build script selects Linux AMD64, uses `source/listmonk` as the build context and publishes the configured tag plus `latest`.

Show the `v1` tag on Docker Hub. Then find the two matching image references in the deployment. The other components, including PostgreSQL and Adminer, use packaged images.

```bash
grep -n '^FROM' docker/Dockerfile
grep -n 'image:' kubernetes/manifests/06-listmonk.yaml
```

**What to look for** — `v6.2.0` is the upstream release. `yassinebl7/listmonk:v1` is the project image tag. The init container and server both request it.

<details>
<summary>Practice questions · 2</summary>

**Why is this a custom build if Alpine is an existing image?**

Alpine supplies the operating system. The Go build command compiles the application from source. The final stage copies that output.

**Does a matching tag prove the exact build?**

A tag can move. Compare the running image ID with the corresponding platform digest in the registry. Pin a digest and retain build provenance for stronger traceability.

</details>

```mermaid
flowchart LR
    A["v6.2.0 source"] --> B["Node builds UI"]
    A --> C["Go and stuffbin"]
    B --> C
    C --> D["Alpine runtime"]
    D --> E["Docker Hub • v1"]
```

## 3 GKE and Helm

**1:35 · Where does Kubernetes run it?**

[Cluster script](../scripts/create-cluster.sh#L7-L26) · [Helm and rollout order](../scripts/deploy.sh#L18-L41) · [Routing phase](../scripts/deploy.sh#L78-L87) · [Namespace](../kubernetes/manifests/00-namespace.yaml)

> GKE manages the Kubernetes control plane. Worker nodes are the machines that run Pods. I use Helm for shared tools and YAML for my application. The deployment script waits for PostgreSQL before starting Listmonk.

Use the existing cluster. The project targets `listmonk-cluster` in `europe-central2`. The creation script requests one `e2-medium` node per selected zone and reserves a regional address. Read the current node count from the terminal.

`scripts/deploy.sh` installs cert-manager, Traefik and Portainer in separate namespaces. It creates `listmonk-prod`, checks for credentials, applies the database and app resources, sets application defaults, then applies routing, certificates and Mailpit. Installing controllers first lets Kubernetes recognize custom resources such as `IngressRoute`.

```bash
kubectl config current-context
kubectl get nodes
helm list -A
kubectl -n listmonk-prod get deploy,pods
```

**What to look for** — Confirm the context first. Count `Ready` nodes, then compare desired and available replicas. A node can run many Pods. A namespace groups resources across the cluster.

<details>
<summary>Practice questions · 2</summary>

**What is the difference between Helm and kubectl?**

Helm manages a release from a chart and values. kubectl talks to the Kubernetes API to inspect or modify individual resources and apply manifests.

**Why can three nodes still have downtime?**

The database and Listmonk each request one replica. Spare nodes give the scheduler options, but replacement and disk attachment take time.

</details>

## 4 PostgreSQL

**2:30 · Where do the records and files live?**

[Database settings](../kubernetes/manifests/04-config.yaml) · [Database initialization](../kubernetes/manifests/05-postgres.yaml#L1-L26) · [Database Service](../kubernetes/manifests/05-postgres.yaml#L107-L119) · [Uploads mount](../kubernetes/manifests/06-listmonk.yaml#L103-L118) · [Secret creation](../scripts/create-secrets.sh)

> When I save a list, Listmonk connects to the internal PostgreSQL Service on port 5432. The database files live on one persistent disk. Uploaded media lives on a separate volume, so replacing the application Pod need not erase it.

In the ConfigMap, find `LISTMONK_db__host`. The name `postgres` resolves through cluster DNS in the same namespace. Its `ClusterIP` Service has no public database route. On an empty database volume, the PostgreSQL initialization SQL creates a role and database named `listmonk`. Listmonk creates its tables in the next step.

Trace `pg-root` to the database administrator, `pg-app` to the application account and `lm-admin` to initial Listmonk setup. Show the reference names in YAML. Keep all values and private configuration files off screen.

```bash
kubectl -n listmonk-prod get svc postgres
kubectl -n listmonk-prod get pvc
kubectl -n portainer get pvc
```

**What to look for** — Look for `postgres-data` (5 GiB) and `listmonk-uploads` (2 GiB) marked `Bound`. Portainer requests its own 1 GiB in a different namespace. Bound means a volume is assigned. It says nothing about backups.

<details>
<summary>Practice questions · 3</summary>

**What is the difference between a PV and a PVC?**

A PersistentVolume represents storage available to Kubernetes. A PersistentVolumeClaim requests storage. The Pod refers to the claim and mounts the assigned volume.

**Why separate a ConfigMap from a Secret?**

The ConfigMap contains ordinary settings such as host and port. Secret references supply credentials separately. Restrict access to those values and keep them out of Git.

**Why might a changed Secret fail to change a login?**

An existing database already stores its users. A first-boot script may never run again. Changing a Kubernetes Secret alone does not update an existing database or application account.

</details>

## 5 Running Pods

**3:25 · How does the Service find the right Pod?**

[Pod label and installer](../kubernetes/manifests/06-listmonk.yaml#L17-L45) · [Server and probes](../kubernetes/manifests/06-listmonk.yaml#L67-L101) · [Service selector](../kubernetes/manifests/06-listmonk.yaml#L121-L133)

> The Deployment describes the Pod I want. Its init container prepares the database before the server starts. The Service matches a label on ready Pods, so callers can use a stable name even when a Pod IP changes.

Point to `app: listmonk` twice, first in the Pod template and then in the Service selector. The Deployment manages a ReplicaSet, which maintains the requested number of Pods. The init container runs `--install --idempotent` followed by `--upgrade`. The server listens on port 9000. Its resource requests (100m CPU and 128 MiB memory) guide scheduling. The limits (500m and 512 MiB) cap usage. Here 100m is one tenth of a CPU.

Read the image actually requested by the Deployment. Compare the IP of a ready Pod with the addresses in the Service’s EndpointSlice. This connects the YAML to a running backend.

```bash
kubectl -n listmonk-prod get deploy listmonk -o wide
kubectl -n listmonk-prod get pods -l app=listmonk -o wide
kubectl -n listmonk-prod get endpointslices -l kubernetes.io/service-name=listmonk
kubectl -n listmonk-prod get pods -l app=listmonk -o jsonpath='{.items[*].status.containerStatuses[*].imageID}{"\n"}'
```

**What to look for** — Find `yassinebl7/listmonk:v1` under IMAGES, a ready Pod and a matching endpoint. The final command shows the image identity reported by the runtime.

<details>
<summary>Practice questions · 3</summary>

**Can a Pod be Running and still receive no traffic?**

Yes. Readiness can fail or the Service selector can miss its labels. Inspect the Ready condition and the EndpointSlice.

**Why are there two probes on /health?**

Readiness decides when a Pod can receive normal Service traffic. Repeated liveness failures cause the kubelet to restart the container.

**What does Recreate mean here?**

During a Deployment update the old Pod is stopped before its replacement starts. This reduces overlap when reusing storage and can interrupt service.

</details>

## 6 HTTPS routing

**4:25 · How can five sites share one IP?**

[Load balancer](../kubernetes/traefik/values.yaml) · [Two host rules](../kubernetes/manifests/12-ingress-public.yaml#L25-L61) · [Middleware](../kubernetes/manifests/09-security-middlewares.yaml) · [Issuer](../kubernetes/manifests/10-cluster-issuers.yaml) · [Certificates](../kubernetes/manifests/11-certificates.yaml) · [Dashboard](https://traefik.yassinebl.tech/dashboard/)

> DNS gives the browser an IP address. The load balancer passes the connection to Traefik. Traefik handles HTTPS and reads the hostname to select a backend. Watch what changes when I switch from the main site to dbadmin.

Compare the two DNS answers to the Traefik Service’s `EXTERNAL-IP`. The configured address is `34.116.181.11`. In Traefik, open **HTTP → Routers** and find `listmonk-public` and `adminer-public`. In GitHub follow each `Host` rule to its Service name and port.

For HTTPS, cert-manager uses a Let’s Encrypt issuer and an HTTP-01 challenge through Traefik. Match the Certificate’s `secretName` to the route’s `tls.secretName`. Ordinary HTTP requests redirect to HTTPS. The public TLS connection ends at Traefik. Listmonk uses its Root URL setting to build links inside messages. A working browser route alone cannot correct a wrong link in an email.

```bash
dig +short A yassinebl.tech
dig +short A dbadmin.yassinebl.tech
kubectl -n traefik get svc traefik
kubectl get ingressroutes.traefik.io -A
kubectl get certificates.cert-manager.io -A
curl -fsS -o /dev/null -w '%{http_code}\n' https://yassinebl.tech/health
```

**What to look for** — Look for the same IP, distinct host rules, Ready certificates and a successful public health response. The Traefik dashboard route uses `api@internal`. The [fallback host](../kubernetes/manifests/13-public-fallback-sslip.yaml) has its own certificate.

<details>
<summary>Practice questions · 3</summary>

**What is the difference between a load balancer and Traefik?**

The cloud load balancer provides the external entry point. Traefik implements the HTTP rules, TLS termination and middleware behind it.

**Why might kubectl get ingress miss these routes?**

The public routes use the Traefik IngressRoute custom resource. Query ingressroutes.traefik.io to list them.

**Is every connection encrypted?**

HTTPS protects the public request to Traefik. The checked-in database configuration sets ssl_mode to disable. Internal encryption would be a separate improvement.

</details>

| Host | Target | What to show |
|---|---|---|
| [yassinebl.tech](https://yassinebl.tech/admin) | `listmonk:9000` | Demo list and unsent draft |
| [dbadmin.yassinebl.tech](https://dbadmin.yassinebl.tech) | `adminer:8080` | Database schema or a count |
| [portainer.yassinebl.tech](https://portainer.yassinebl.tech) | `portainer:9000` | Deployment and replicas |
| [traefik.yassinebl.tech](https://traefik.yassinebl.tech/dashboard/) | `api@internal` | HTTP routers |
| [mail.yassinebl.tech](https://mail.yassinebl.tech) | `mailpit:8025` | Captured test subject |

## 7 Live database

**5:35 · Can I prove a saved list reached PostgreSQL?**

[Listmonk](https://yassinebl.tech/admin) · [Adminer](https://dbadmin.yassinebl.tech) · [Adminer manifest](../kubernetes/manifests/07-adminer.yaml) · [Upstream SQL schema](https://github.com/knadh/listmonk/blob/v6.2.0/schema.sql)

> I’ll show the same piece of data from two sides. Listmonk is where the club manages its lists. Adminer lets me query the database behind it. I only need a count, so the audience never sees subscriber addresses.

Before the demo, prepare a **private**, empty list named `Club demo 742` in a demo workspace. Use a unique name if that one exists. Sign into Adminer privately using PostgreSQL, server `postgres`, database `listmonk` and the application role. Open **SQL command**.

Show the list in Listmonk, then run the query below. For a live before-and-after in an isolated lab, run the query first, create just the private list and repeat the query. Leave campaigns unsent. For an existing environment use the prepared list and a read-only query.

```sql
SELECT COUNT(*) AS matching_lists
FROM lists
WHERE name = 'Club demo 742';
```

**What to look for** — Expect one match for a unique prepared list, or a change from zero to one in the lab. If the name differs, update the filter. If there is no prepared list, show `SELECT COUNT(*) FROM lists;` and explain its narrower meaning.

<details>
<summary>Practice questions · 2</summary>

**Why do I see two login screens?**

Traefik checks basic authentication before forwarding the request to Adminer. Adminer then asks PostgreSQL to authenticate a database user.

**Does this prove data survives a restart?**

It shows that both interfaces use the same data. To test persistence separately, stop and restart the local lab with its named volumes and repeat the query. That result applies to the lab.

</details>

## 8 Test email

**6:35 · Where does a test message go?**

[Mailpit ports and storage](../kubernetes/manifests/14-mailpit.yaml#L34-L90) · [SMTP defaults](../scripts/deploy.sh#L52-L75) · [Test inbox](https://mail.yassinebl.tech) · [Local lab](../stages/01-local.md)

> Listmonk submits a message to Mailpit over SMTP. I can then inspect that same message in a browser. These are two different connections to one tool.

**Before screen sharing**, check the enabled SMTP settings privately. Only proceed with a test if the sole enabled server is `mailpit:1025` in an isolated demo with no external relay. The deploy script checks hostnames and can preserve an existing provider. If unsure, show the draft and Service ports only.

Use an already captured demo message, or use **Send test** in an isolated lab with `reader@example.test` and a unique subject such as `Club rehearsal 742`. Match the subject in Mailpit. Never launch the campaign.

```bash
kubectl -n listmonk-prod get svc mailpit
```

**What to look for** — SMTP uses `1025` inside the cluster. The web inbox uses `8025` behind Traefik. Seeing the message demonstrates capture inside the lab. External delivery remains untested.

<details>
<summary>Practice questions · 2</summary>

**What happens if the Mailpit Pod is replaced?**

The inbox uses emptyDir. It survives a container restart inside the same Pod and is lost when the Pod is removed.

**Why use mailpit instead of localhost?**

Inside the Listmonk Pod, localhost refers to that Pod. The Service name mailpit resolves to the separate mail receiver.

</details>

## 9 Operations

**7:15 · What does Portainer add?**

[Portainer](https://portainer.yassinebl.tech) · [Chart values](../kubernetes/portainer/values.yaml) · [Public route](../kubernetes/manifests/12-ingress-public.yaml#L83-L100) · [Cluster checks](../scripts/verify.sh)

> Here is the same Listmonk Deployment we saw in the terminal. I can compare its namespace, image and replica count in Portainer. Traefik shows where requests go. Portainer shows what Kubernetes is running.

In Portainer, open the Kubernetes environment, select `listmonk-prod` and find **Applications → listmonk** or its workload details. Compare the running and desired replicas with the terminal. View only. Avoid opening environment values or Secrets.

Portainer itself runs in `portainer`. Its Service is internal and Traefik routes the public host to port 9000. It uses its own login and persistent storage. An additional basic-auth layer could conflict with its API authorization header.

```bash
kubectl -n portainer get deploy,svc,pvc
kubectl -n listmonk-prod get deploy listmonk -o wide
```

**What to look for** — The two namespaces serve different roles. The managed application is in `listmonk-prod` even though the management interface runs in `portainer`.

<details>
<summary>Practice questions · 2</summary>

**Why can Listmonk and Portainer both use port 9000?**

They are different Services with their own network addresses. Traefik selects the correct Service using the requested hostname.

**What does make verify check?**

It lists Pods, claims and certificates, compares DNS with the external IP and checks HTTP responses. Inspect the displayed health and readiness results separately. An authentication prompt can count as reachable.

</details>

## 10 CI and limits

**8:00 · What has been verified?**

[GitHub Actions](https://github.com/yassinebenlagha7-svg/listmonk-devops/actions/workflows/lint.yml) · [Workflow](../.github/workflows/lint.yml) · [Check script](../scripts/lint.sh) · [Eight tests](../tests/test_stack.py) · [Local setup](../docker-compose.yml)

> GitHub Actions checks scripts, YAML and relationships between resources. I can show the live checks separately. The biggest availability risk is one PostgreSQL replica. I would start by testing restores of the database and uploads, then add database failover.

Open a run for the exact commit being discussed. ShellCheck checks shell scripts, yamllint checks YAML formatting and kubeconform checks resource schemas. The Python tests compare related files. For example, a Service selector can be valid YAML while matching the wrong Pod.

Run the offline suite in a full checkout with Python 3, PyYAML and Make. The workflow runs on pushes and pull requests. Image publishing and cluster deployment are separate manual steps in this repository.

```bash
make test
```

**What to look for** — Look for eight tests and `OK`. State which live checks succeeded today and which ones remain unverified. End by returning to the club example and naming the storage and route behind it.

<details>
<summary>Practice questions · 3</summary>

**Is this fully automated CI/CD?**

CI runs automatically. The scripts automate build, push and deployment when invoked manually. This workflow does not automatically release a commit to GKE.

**Can I just scale the app to three replicas?**

First address shared uploads, migration coordination and application behavior with multiple instances. A single database still needs its own recovery strategy.

**What would you change for production?**

Test restores, add database failover, use immutable image references, restrict administrative access, monitor availability and review internal TLS. Choose a real mail provider only for authorized delivery.

</details>

## If a check fails

| Symptom | Show or inspect privately | What this tells you |
|---|---|---|
| Wrong cluster or no credentials | `kubectl config current-context` | Stop live commands until the intended context is available. Use the files or prepared local lab. |
| No DNS answer | Compare `dig +short A yassinebl.tech` with the external IP | A missing or stale record can prevent a request from reaching Traefik. |
| Certificate warning | `kubectl get challenges -A` and `kubectl get certificate -A` | Check DNS, HTTP-01 validation and the TLS Secret name. Leave the warning in place. |
| 401 from Adminer, Mailpit or Traefik | Authenticate before screen sharing | A basic-auth challenge can be expected. It does not establish that the backend is healthy. |
| 404 or 503 | Compare the host rule, Service port, EndpointSlice and Pod readiness | Check route matching for 404 and ready backends for 503. |
| Stuck in Init | [Private diagnostics](../kubernetes/cheatsheet.md#diagnose-a-startup-problem-privately) | Inspect the installer and database readiness before changing anything. |
| Missing test message | Verify the enabled SMTP destination privately | Skip sending if any external provider is enabled. |

**If public access fails but kubectl still works**, keep this running in one WSL terminal.

```bash
kubectl -n listmonk-prod port-forward svc/listmonk 19000:9000
```

In another terminal run `curl -fsS http://127.0.0.1:19000/health` and open [the forwarded admin page](http://127.0.0.1:19000/admin). Stop the forward with Ctrl+C. This goes through the Kubernetes API to a selected Pod. It bypasses public DNS, the cloud load balancer, Traefik and public TLS. It only demonstrates application access through that path.

## Reproduce the deployment later

| Order | Guide | Checkpoint |
|---|---|---|
| 1 | [Rehearse with Docker Compose](../stages/01-local.md) | Listmonk, PostgreSQL, Adminer and Mailpit on the laptop |
| 2 | [Build and publish](../stages/02-image.md) | Compare the source commit, build and tag the image, then update both YAML image references |
| 3 | [Provision GKE and DNS](../kubernetes/stages/01-cluster.md) | Confirm billing, project, region, reserved IP and five DNS records |
| 4 | [Run the deployment](../kubernetes/stages/02-workloads.md) | Check the namespace, Secrets, rollouts, Services and persistent claims |
| 5 | [Verify public access](../kubernetes/stages/03-routing.md) | Check DNS, routes, certificates and the authentication gates |
| 6 | [Review operations](../README.md#operations) | Back up the database and uploads independently. Test restoration before cleanup. |

**Closing line** — “We followed a real request from a hostname to a Pod and identified where the club’s data lives. My next priority is to make recovery measurable by restoring both the database and uploads in a separate environment.”
