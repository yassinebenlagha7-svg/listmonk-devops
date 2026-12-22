#!/usr/bin/env bash
# Create/update Kubernetes Secrets from .env (secrets never live in git).
set -euo pipefail
cd "$(dirname "$0")/.."
set -a; source .env; set +a

apply() { kubectl apply -f -; }

kubectl -n listmonk create secret generic postgres-credentials \
  --from-literal=POSTGRES_USER="$POSTGRES_USER" \
  --from-literal=POSTGRES_PASSWORD="$POSTGRES_PASSWORD" \
  --from-literal=POSTGRES_DB="$POSTGRES_DB" \
  --dry-run=client -o yaml | apply

kubectl -n listmonk create secret generic listmonk-secrets \
  --from-literal=LISTMONK_db__user="$POSTGRES_USER" \
  --from-literal=LISTMONK_db__password="$POSTGRES_PASSWORD" \
  --from-literal=LISTMONK_db__database="$POSTGRES_DB" \
  --from-literal=LISTMONK_ADMIN_USER="$LISTMONK_ADMIN_USER" \
  --from-literal=LISTMONK_ADMIN_PASSWORD="$LISTMONK_ADMIN_PASSWORD" \
  --dry-run=client -o yaml | apply

HTPASSWD="${TRAEFIK_DASHBOARD_USER}:$(openssl passwd -apr1 "$TRAEFIK_DASHBOARD_PASSWORD")"
kubectl -n traefik create secret generic traefik-dashboard-auth \
  --from-literal=users="$HTPASSWD" \
  --dry-run=client -o yaml | apply
