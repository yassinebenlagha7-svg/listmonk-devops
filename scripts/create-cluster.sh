#!/usr/bin/env bash
# Provision the GKE cluster and a static IP for the Traefik load balancer.
set -euo pipefail
cd "$(dirname "$0")/.."
set -a; source .env; set +a

gcloud config set project "$GCP_PROJECT"
gcloud services enable container.googleapis.com compute.googleapis.com

# Zonal Standard cluster: 2 x e2-medium, one zonal cluster's management fee is covered by the free tier.
if ! gcloud container clusters describe "$CLUSTER_NAME" --zone "$GCP_ZONE" >/dev/null 2>&1; then
  gcloud container clusters create "$CLUSTER_NAME" \
    --zone "$GCP_ZONE" \
    --num-nodes 2 \
    --machine-type e2-medium \
    --disk-type pd-standard --disk-size 30 \
    --release-channel regular \
    --addons GcePersistentDiskCsiDriver
fi
gcloud container clusters get-credentials "$CLUSTER_NAME" --zone "$GCP_ZONE"

# Regional static IP for Traefik's LoadBalancer Service -> DNS A records point here.
if ! gcloud compute addresses describe traefik-ip --region "$GCP_REGION" >/dev/null 2>&1; then
  gcloud compute addresses create traefik-ip --region "$GCP_REGION"
fi
IP=$(gcloud compute addresses describe traefik-ip --region "$GCP_REGION" --format='value(address)')

cat <<EOF

Cluster ready. Static IP: $IP

Create these DNS records at your registrar:
  A   @           $IP
  A   portainer   $IP
  A   dbadmin     $IP
  A   traefik     $IP
(or a single wildcard:  A  *  $IP  plus  A  @  $IP)
EOF
