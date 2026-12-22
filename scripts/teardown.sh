#!/usr/bin/env bash
# Delete the cluster and the static IP so they stop costing money.
# Take a backup first: the database lives on a persistent disk in the cluster.
set -euo pipefail
cd "$(dirname "$0")/.."
set -a; source .env; set +a

read -rp "Delete cluster $CLUSTER_NAME and IP $STATIC_IP_NAME in $GCP_PROJECT? [y/N] " ok
[[ "$ok" == "y" ]] || exit 1
gcloud container clusters delete "$CLUSTER_NAME" --region "$GCP_REGION" --quiet
gcloud compute addresses delete "$STATIC_IP_NAME" --region "$GCP_REGION" --quiet
echo "Check for orphaned persistent disks: gcloud compute disks list"
