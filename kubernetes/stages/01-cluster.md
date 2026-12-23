# Prepare GKE and DNS

[04 · GKE](../../stages/04-gke.md) · [05 · DNS](../../stages/05-dns.md) · [06 · Deploy](../../stages/06-deploy.md)

For an existing cluster start with `kubectl config current-context` and `kubectl get nodes`. For a fresh project, configure a billing-enabled Google Cloud project, gcloud, the GKE authentication plugin, kubectl, Helm, OpenSSL, Python 3 with bcrypt, curl and dig.

```bash
cp -n .env.example .env
# Edit .env before continuing. Check project, region, cluster, domain and image.
gcloud auth list
scripts/create-cluster.sh
kubectl config current-context
kubectl get nodes -o wide
```

The script changes your active gcloud project and kubectl context. It can create billable regional nodes and reserve an IP. Record the IP it prints. Add A records for the apex, `dbadmin`, `portainer`, `traefik` and `mail` with that same IP.

**Before deploying** find every value tied to the original environment.

```bash
git grep -nE 'yassinebl\.tech|34[.-]116[.-]181[.-]11|yassinebl7/listmonk' -- kubernetes/
```

Update the IP in the [Traefik values](../traefik/values.yaml), the hostnames in manifests 11, 12 and 14, the dashed IP in 13 and both images in 06. Check that `DOMAIN` in `.env` matches. The fallback format is `listmonk.A-B-C-D.sslip.io` for address `A.B.C.D`.

**Checkpoint** — each hostname should resolve to the reserved IP. Use `dig +short A your-domain.example` with the real hostname. Continue to [workloads](02-workloads.md).
