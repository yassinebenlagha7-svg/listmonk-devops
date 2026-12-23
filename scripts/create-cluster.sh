#!/usr/bin/env bash
# Provision the GKE cluster and reserve the static IP for Traefik's LoadBalancer.
# Same shape as the running cluster: regional (3 zones), 1 x e2-medium per zone.
set -euo pipefail
cd "$(dirname "$0")/.."
set -a; source .env; set +a

gcloud config set project "$GCP_PROJECT"
gcloud services enable container.googleapis.com compute.googleapis.com

if ! gcloud container clusters describe "$CLUSTER_NAME" --region "$GCP_REGION" >/dev/null 2>&1; then
  gcloud container clusters create "$CLUSTER_NAME" \
    --region "$GCP_REGION" \
    --num-nodes 1 \
    --machine-type e2-medium \
    --disk-type pd-balanced --disk-size 30 \
    --release-channel regular \
    --addons GcePersistentDiskCsiDriver
fi
gcloud container clusters get-credentials "$CLUSTER_NAME" --region "$GCP_REGION"

# Regional static IP. kubernetes/traefik/values.yaml pins it as loadBalancerIP,
# and every DNS A record points to it.
if ! gcloud compute addresses describe "$STATIC_IP_NAME" --region "$GCP_REGION" >/dev/null 2>&1; then
  gcloud compute addresses create "$STATIC_IP_NAME" --region "$GCP_REGION"
fi
IP=$(gcloud compute addresses describe "$STATIC_IP_NAME" --region "$GCP_REGION" --format='value(address)')

cat <<EOF

Cluster ready. Static IP: $IP

1. Make sure service.spec.loadBalancerIP in kubernetes/traefik/values.yaml is $IP.
2. Create these DNS records at your registrar (all five are required; leave the host name empty for @):
     A   @           $IP
     A   dbadmin     $IP
     A   portainer   $IP
     A   traefik     $IP
     A   mail        $IP
3. Run scripts/deploy.sh
EOF
