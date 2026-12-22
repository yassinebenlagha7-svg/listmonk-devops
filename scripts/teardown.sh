#!/usr/bin/env bash
# Delete the cluster and static IP so they stop costing money.
set -euo pipefail
cd "$(dirname "$0")/.."
set -a; source .env; set +a

read -rp "Delete cluster $CLUSTER_NAME and IP traefik-ip in $GCP_PROJECT? [y/N] " ok
[[ "$ok" == "y" ]] || exit 1
gcloud container clusters delete "$CLUSTER_NAME" --zone "$GCP_ZONE" --quiet
gcloud compute addresses delete traefik-ip --region "$GCP_REGION" --quiet
echo "Note: orphaned persistent disks (if any): gcloud compute disks list"
