#!/usr/bin/env bash
# Rotate every credential of the stack and (re)create the basic-auth Secrets.
#
#   - PostgreSQL superuser "postgres"        -> Secret listmonk-prod/pg-root
#   - PostgreSQL app user "listmonk"         -> Secret listmonk-prod/pg-app (+ Listmonk restart)
#   - Listmonk admin user "examadmin"        -> users table (bcrypt) + Secret listmonk-prod/lm-admin
#   - Traefik dashboard basic auth "admin"   -> Secret traefik/traefik-dashboard-auth
#   - Adminer basic auth "dbadmin"           -> Secret listmonk-prod/adminer-basic-auth
#   - Mailpit basic auth "mail"              -> Secret listmonk-prod/mailpit-basic-auth
#
# New values are written ONLY to .secrets/credentials.env (mode 600, git-ignored).
# Nothing is printed. Data is preserved: passwords are changed with ALTER ROLE /
# UPDATE, no pod that owns a volume is recreated.
#
# Usage: scripts/rotate-credentials.sh [--force]
set -euo pipefail
cd "$(dirname "$0")/.."

OUT=.secrets/credentials.env
if [[ -e $OUT && ${1:-} != --force ]]; then
  echo "$OUT already exists; pass --force to rotate again." >&2; exit 1
fi
umask 077; mkdir -p .secrets

gen() { openssl rand -base64 48 | tr -dc 'A-Za-z0-9' | head -c 28; }
bhash() { python3 -c 'import bcrypt,sys; print(bcrypt.hashpw(sys.stdin.read().encode(), bcrypt.gensalt(10)).decode())'; }
psql_admin() { kubectl -n listmonk-prod exec -i deploy/postgres -- psql -U postgres -v ON_ERROR_STOP=1 -q "$@"; }
secret() { # ns name key value
  kubectl -n "$1" create secret generic "$2" --from-literal="$3=$4" --dry-run=client -o yaml | kubectl apply -f - >/dev/null
}

PG_ROOT=$(gen); PG_APP=$(gen); LM_ADMIN=$(gen); TRAEFIK_PW=$(gen); ADMINER_PW=$(gen); MAILPIT_PW=$(gen)

echo "==> PostgreSQL roles"
printf "ALTER ROLE postgres PASSWORD '%s';\nALTER ROLE listmonk PASSWORD '%s';\n" "$PG_ROOT" "$PG_APP" | psql_admin -d postgres
secret listmonk-prod pg-root password "$PG_ROOT"
secret listmonk-prod pg-app  password "$PG_APP"

echo "==> Listmonk admin user"
LM_HASH=$(printf '%s' "$LM_ADMIN" | bhash)
printf "UPDATE users SET password = '%s', password_login = true WHERE username = 'examadmin';\n" "$LM_HASH" | psql_admin -d listmonk
secret listmonk-prod lm-admin password "$LM_ADMIN"

echo "==> Restart Listmonk with the new DB password"
kubectl -n listmonk-prod rollout restart deployment/listmonk >/dev/null
kubectl -n listmonk-prod rollout status deployment/listmonk --timeout=5m

echo "==> Basic-auth Secrets"
secret traefik       traefik-dashboard-auth users "admin:$(printf '%s' "$TRAEFIK_PW" | bhash)"
secret listmonk-prod adminer-basic-auth     users "dbadmin:$(printf '%s' "$ADMINER_PW" | bhash)"
secret listmonk-prod mailpit-basic-auth     users "mail:$(printf '%s' "$MAILPIT_PW" | bhash)"

cat > "$OUT" <<EOF
# Generated $(date -Is) by scripts/rotate-credentials.sh. Keep private.
LISTMONK_URL=https://yassinebl.tech/admin
LISTMONK_ADMIN_USER=examadmin
LISTMONK_ADMIN_PASSWORD=$LM_ADMIN

TRAEFIK_DASHBOARD_URL=https://traefik.yassinebl.tech/dashboard/
TRAEFIK_DASHBOARD_USER=admin
TRAEFIK_DASHBOARD_PASSWORD=$TRAEFIK_PW

ADMINER_URL=https://dbadmin.yassinebl.tech
ADMINER_BASIC_AUTH_USER=dbadmin
ADMINER_BASIC_AUTH_PASSWORD=$ADMINER_PW
# Adminer DB login: server=postgres, user=listmonk, db=listmonk
POSTGRES_APP_USER=listmonk
POSTGRES_APP_PASSWORD=$PG_APP
POSTGRES_SUPERUSER=postgres
POSTGRES_SUPERUSER_PASSWORD=$PG_ROOT

MAILPIT_URL=https://mail.yassinebl.tech
MAILPIT_BASIC_AUTH_USER=mail
MAILPIT_BASIC_AUTH_PASSWORD=$MAILPIT_PW
EOF
chmod 600 "$OUT"
echo "Done. New credentials are in $OUT (not printed)."
