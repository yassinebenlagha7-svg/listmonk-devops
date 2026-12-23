#!/usr/bin/env bash
# First-time creation of every Secret the stack needs, with random passwords.
# Run once on a fresh cluster (scripts/deploy.sh calls it when the Secrets are
# missing). On a running stack use scripts/rotate-credentials.sh instead: it
# also changes the passwords inside PostgreSQL and listmonk.
#
#   listmonk-prod/pg-root             PostgreSQL superuser "postgres"
#   listmonk-prod/pg-app              PostgreSQL app user "listmonk"
#   listmonk-prod/lm-admin            listmonk super-admin "examadmin" (used at install)
#   listmonk-prod/adminer-basic-auth  basic auth "dbadmin" in front of Adminer
#   listmonk-prod/mailpit-basic-auth  basic auth "mail" in front of the Mailpit inbox
#   traefik/traefik-dashboard-auth    basic auth "admin" for the Traefik dashboard
#
# Values are written ONLY to .secrets/credentials.env (mode 600, git-ignored).
# Needs python3 with the bcrypt module (apt install python3-bcrypt).
set -euo pipefail
cd "$(dirname "$0")/.."
set -a; source .env; set +a

OUT=.secrets/credentials.env
if kubectl -n listmonk-prod get secret pg-app >/dev/null 2>&1; then
  echo "Secrets already exist in listmonk-prod; use scripts/rotate-credentials.sh to change them." >&2
  exit 1
fi
umask 077; mkdir -p .secrets

gen() { openssl rand -base64 48 | tr -dc 'A-Za-z0-9' | head -c 28; }
bhash() { python3 -c 'import bcrypt,sys; print(bcrypt.hashpw(sys.stdin.read().encode(), bcrypt.gensalt(10)).decode())'; }
secret() { # ns name key value
  kubectl -n "$1" create secret generic "$2" --from-literal="$3=$4" --dry-run=client -o yaml | kubectl apply -f - >/dev/null
}

for ns in listmonk-prod traefik; do
  kubectl create namespace "$ns" --dry-run=client -o yaml | kubectl apply -f - >/dev/null
done

PG_ROOT=$(gen); PG_APP=$(gen); LM_ADMIN=$(gen); TRAEFIK_PW=$(gen); ADMINER_PW=$(gen); MAILPIT_PW=$(gen)

secret listmonk-prod pg-root            password "$PG_ROOT"
secret listmonk-prod pg-app             password "$PG_APP"
secret listmonk-prod lm-admin           password "$LM_ADMIN"
secret listmonk-prod adminer-basic-auth users    "dbadmin:$(printf '%s' "$ADMINER_PW" | bhash)"
secret listmonk-prod mailpit-basic-auth users    "mail:$(printf '%s' "$MAILPIT_PW" | bhash)"
secret traefik       traefik-dashboard-auth users "admin:$(printf '%s' "$TRAEFIK_PW" | bhash)"

cat > "$OUT" <<EOF
# Generated $(date -Is) by scripts/create-secrets.sh. Keep private.
LISTMONK_URL=https://${DOMAIN}/admin
LISTMONK_ADMIN_USER=examadmin
LISTMONK_ADMIN_PASSWORD=$LM_ADMIN

TRAEFIK_DASHBOARD_URL=https://traefik.${DOMAIN}/dashboard/
TRAEFIK_DASHBOARD_USER=admin
TRAEFIK_DASHBOARD_PASSWORD=$TRAEFIK_PW

ADMINER_URL=https://dbadmin.${DOMAIN}
ADMINER_BASIC_AUTH_USER=dbadmin
ADMINER_BASIC_AUTH_PASSWORD=$ADMINER_PW
# Adminer DB login: server=postgres, user=listmonk, db=listmonk
POSTGRES_APP_USER=listmonk
POSTGRES_APP_PASSWORD=$PG_APP
POSTGRES_SUPERUSER=postgres
POSTGRES_SUPERUSER_PASSWORD=$PG_ROOT

MAILPIT_URL=https://mail.${DOMAIN}
MAILPIT_BASIC_AUTH_USER=mail
MAILPIT_BASIC_AUTH_PASSWORD=$MAILPIT_PW
EOF
chmod 600 "$OUT"
echo "Secrets created. Credentials are in $OUT (not printed)."
