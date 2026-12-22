#!/usr/bin/env bash
# Deploy the whole stack: Traefik, Postgres, listmonk, Adminer, Portainer, Ingress rules.
set -euo pipefail
cd "$(dirname "$0")/.."
set -a; source .env; set +a

IMAGE="docker.io/${DOCKERHUB_USER}/listmonk:${IMAGE_TAG}"
STATIC_IP=$(gcloud compute addresses describe traefik-ip --region "$GCP_REGION" --format='value(address)')

render() {  # fill placeholders in a manifest
  sed -e "s|__DOMAIN__|${DOMAIN}|g" \
      -e "s|__IMAGE__|${IMAGE}|g" \
      -e "s|__STATIC_IP__|${STATIC_IP}|g" \
      -e "s|__ACME_EMAIL__|${ACME_EMAIL}|g" "$1"
}

echo "==> Namespaces + secrets"
kubectl apply -f kubernetes/namespaces.yaml
scripts/create-secrets.sh

echo "==> Helm repos"
helm repo add traefik https://traefik.github.io/charts >/dev/null 2>&1 || true
helm repo add portainer https://portainer.github.io/k8s/ >/dev/null 2>&1 || true
helm repo update >/dev/null

echo "==> Traefik"
mkdir -p .rendered   # snap helm can't read /dev/fd, so render to a real (git-ignored) file
render kubernetes/traefik/values.yaml > .rendered/traefik-values.yaml
helm upgrade --install traefik traefik/traefik --version 43.3.0 -n traefik \
  -f .rendered/traefik-values.yaml --wait
kubectl apply -f kubernetes/traefik/dashboard-auth.yaml

echo "==> PostgreSQL"
kubectl apply -f kubernetes/postgres/postgres.yaml
kubectl -n listmonk rollout status statefulset/postgres --timeout=5m

echo "==> listmonk + Adminer"
render kubernetes/listmonk/listmonk.yaml | kubectl apply -f -
kubectl apply -f kubernetes/adminer/adminer.yaml

echo "==> Portainer"
helm upgrade --install portainer portainer/portainer --version 245.5.0 -n portainer \
  -f kubernetes/portainer/values.yaml --wait

echo "==> Ingress rules"
render kubernetes/ingress/ingress.yaml | kubectl apply -f -

kubectl -n listmonk rollout status deployment/listmonk --timeout=10m
kubectl -n listmonk rollout status deployment/adminer --timeout=5m

cat <<EOF

Done. Load balancer IP: $STATIC_IP
  https://${DOMAIN}
  https://dbadmin.${DOMAIN}     (server: postgres.listmonk.svc.cluster.local)
  https://portainer.${DOMAIN}   (create the admin user within 5 minutes of first start!)
  https://traefik.${DOMAIN}/dashboard/
EOF
