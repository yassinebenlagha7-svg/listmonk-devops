#!/usr/bin/env bash
# Smoke-test the deployment: pods, PVCs, ingress, DNS, HTTPS on every hostname.
set -uo pipefail
cd "$(dirname "$0")/.."
set -a; source .env; set +a

echo "== Pods";      kubectl get pods -A -l 'app in (listmonk,postgres,adminer)' -o wide
kubectl get pods -n traefik; kubectl get pods -n portainer
echo "== PVCs";      kubectl get pvc -A
echo "== Ingress";   kubectl get ingress -A; kubectl get ingressroute -n traefik
echo "== LB";        kubectl get svc traefik -n traefik
echo "== Image";     kubectl -n listmonk get deploy listmonk -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'

echo "== DNS + HTTPS"
fail=0
for host in "$DOMAIN" "portainer.$DOMAIN" "dbadmin.$DOMAIN" "traefik.$DOMAIN"; do
  ip=$(getent hosts "$host" | awk '{print $1}')
  path=/; [[ $host == traefik.* ]] && path=/dashboard/
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 15 "https://$host$path")
  printf '  %-28s %-16s HTTPS %s\n' "$host" "${ip:-NO-DNS}" "$code"
  [[ $code =~ ^(200|301|302|307|401)$ ]] || fail=1     # 401 = dashboard auth working
done
echo "== HTTP->HTTPS redirect"
curl -sI "http://$DOMAIN" | grep -iE '^(HTTP|location)'
echo "== listmonk health"; curl -s "https://$DOMAIN/health"; echo
exit $fail
