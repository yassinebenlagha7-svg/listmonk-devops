# 04 · Create or inspect GKE

**Stage 4 of 16** · Billable setup · [All stages](README.md)

Identify the cluster, worker nodes and regional address.

> **How to explain it**
>
> GKE manages the control plane. A node is a machine that runs Pods. One node can host several applications.

## Existing cluster

Start with the following read-only checks. The project example uses `listmonk-cluster` in `europe-central2`. Confirm the project, region and cluster in your context before relying on the output.

```bash
kubectl config current-context
kubectl get nodes -o wide
gcloud config get-value project
```

Count the nodes marked `Ready`. The [cluster script](../scripts/create-cluster.sh) asks for one `e2-medium` per selected zone in a regional cluster. The current total depends on the actual node pools and zones.

## New environment only

Use a billing-enabled Google Cloud project with permission to create the cluster and reserve a regional address. In `.env` set `GCP_PROJECT`, `GCP_REGION`, `CLUSTER_NAME`, `STATIC_IP_NAME` and `DOMAIN`. Confirm the active Google account privately. Use your own domain.

```bash
gcloud auth list
scripts/create-cluster.sh
kubectl config current-context
kubectl get nodes
```

The script sets the active project, enables APIs, creates missing resources, obtains cluster credentials and prints the IP. Record that IP for stage 05. Nodes, disks and networking may incur ongoing charges.

**If kubectl has no credentials**, verify the GKE authentication plugin and refresh the context for your chosen project. For the repository example, after confirming the active project, the command is `gcloud container clusters get-credentials listmonk-cluster --region europe-central2`.

## Checkpoint

The context matches the project and region, the expected workers report Ready, and you know the reserved IP.

---

← [03 · Publish to Docker Hub](03-docker-hub.md) &nbsp; | &nbsp; [All stages](README.md) &nbsp; | &nbsp; [05 · Connect DNS to the load balancer](05-dns.md) →
