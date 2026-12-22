#!/usr/bin/env bash
# Deploy (or update) the whole stack on the current kubectl context:
#   Helm: cert-manager, Traefik, Portainer
#   then kubernetes/manifests/ in dependency order.
# Safe to re-run: every step is an upgrade/apply.
set -euo pipefail
cd "$(dirname "$0")/.."
set -a; source .env; set +a
M=kubernetes/manifests
NS=listmonk-prod

echo "==> Helm repos"
helm repo add jetstack  https://charts.jetstack.io          >/dev/null 2>&1 || true
helm repo add traefik   https://traefik.github.io/charts    >/dev/null 2>&1 || true
helm repo add portainer https://portainer.github.io/k8s/    >/dev/null 2>&1 || true
helm repo update >/dev/null

echo "==> cert-manager"
helm upgrade --install cert-manager jetstack/cert-manager --version v1.22.0 \
  -n cert-manager --create-namespace --set crds.enabled=true --wait

echo "==> Traefik"
helm upgrade --install traefik traefik/traefik --version 43.3.1 \
  -n traefik --create-namespace -f kubernetes/traefik/values.yaml --wait

echo "==> Portainer"
helm upgrade --install portainer portainer/portainer --version 245.6.0 \
  -n portainer --create-namespace -f kubernetes/portainer/values.yaml --wait

echo "==> Namespace + Secrets"
kubectl apply -f "$M/00-namespace.yaml"
kubectl -n "$NS" get secret pg-app >/dev/null 2>&1 || scripts/create-secrets.sh

echo "==> PostgreSQL"
kubectl apply -f "$M/04-config.yaml" -f "$M/05-postgres.yaml"
kubectl -n "$NS" rollout status deploy/postgres --timeout=5m

echo "==> listmonk + Adminer + Mailpit"
kubectl apply -f "$M/06-listmonk.yaml" -f "$M/07-adminer.yaml"
kubectl -n "$NS" rollout status deploy/listmonk --timeout=10m
kubectl -n "$NS" rollout status deploy/adminer --timeout=5m

# ROOT_URL overrides the public base URL, e.g. while the domain has no DNS yet:
#   ROOT_URL=https://listmonk.34-116-181-11.sslip.io scripts/deploy.sh
ROOT_URL=${ROOT_URL:-https://${DOMAIN}}
echo "==> listmonk root URL -> ${ROOT_URL}"
changed=$(kubectl -n "$NS" exec -i deploy/postgres -- psql -U postgres -d listmonk -v ON_ERROR_STOP=1 -At -c \
  "WITH u AS (UPDATE settings SET value = to_jsonb('${ROOT_URL}'::text), updated_at = now()
              WHERE key = 'app.root_url' AND value <> to_jsonb('${ROOT_URL}'::text) RETURNING 1)
   SELECT count(*) FROM u;")

# Outgoing mail goes to Mailpit (14-mailpit.yaml) as long as listmonk still has
# its stock SMTP placeholders. A real SMTP server set in the UI is left alone.
echo "==> listmonk SMTP -> Mailpit (only while SMTP is unconfigured)"
smtp_changed=$(kubectl -n "$NS" exec -i deploy/postgres -- psql -U postgres -d listmonk -v ON_ERROR_STOP=1 -At <<SQL
WITH s AS (
  UPDATE settings
     SET value = jsonb_build_array((value->0) || '{"enabled": true, "host": "mailpit", "port": 1025,
                 "auth_protocol": "none", "username": "", "password": "", "tls_type": "none",
                 "tls_skip_verify": false, "hello_hostname": ""}'::jsonb),
         updated_at = now()
   WHERE key = 'smtp'
     AND NOT EXISTS (SELECT 1 FROM jsonb_array_elements(value) e
                      WHERE e->>'host' NOT IN ('smtp.yoursite.com', 'smtp.gmail.com'))
  RETURNING 1),
f AS (
  UPDATE settings SET value = to_jsonb('listmonk <noreply@${DOMAIN}>'::text), updated_at = now()
   WHERE key = 'app.from_email' AND value::text LIKE '%yoursite.com%'
  RETURNING 1)
SELECT (SELECT count(*) FROM s) + (SELECT count(*) FROM f);
SQL
)
if [[ $changed == 1 || $smtp_changed != 0 ]]; then
  kubectl -n "$NS" rollout restart deploy/listmonk >/dev/null
  kubectl -n "$NS" rollout status deploy/listmonk --timeout=5m
fi

echo "==> Routing + TLS"
kubectl apply \
  -f "$M/08-ingress-local.yaml" \
  -f "$M/09-security-middlewares.yaml" \
  -f "$M/10-cluster-issuers.yaml" \
  -f "$M/11-certificates.yaml" \
  -f "$M/12-ingress-public.yaml" \
  -f "$M/13-public-fallback-sslip.yaml" \
  -f "$M/14-mailpit.yaml"
kubectl -n "$NS" rollout status deploy/mailpit --timeout=5m

IP=$(kubectl -n traefik get svc traefik -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
cat <<EOF

Done. Load balancer IP: $IP  (every DNS A record must point here)
  https://${DOMAIN}/admin
  https://dbadmin.${DOMAIN}
  https://portainer.${DOMAIN}   (create the admin user within 5 minutes of first start!)
  https://traefik.${DOMAIN}/dashboard/
  https://mail.${DOMAIN}          (Mailpit inbox: every email listmonk sends)
Credentials: .secrets/credentials.env
Certificates are issued once DNS resolves; check with scripts/verify.sh.
EOF
