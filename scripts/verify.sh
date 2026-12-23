#!/usr/bin/env bash
# Smoke-test the running stack: pods, volumes, certificates, then DNS + HTTPS
# for every public host. Exits non-zero if any host is unreachable.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
set -a; source .env; set +a

IP=$(kubectl -n traefik get svc traefik -o jsonpath='{.status.loadBalancer.ingress[0].ip}')

for ns in listmonk-prod traefik portainer cert-manager; do
  echo "== Pods ($ns)"; kubectl get pods -n "$ns"
done
echo "== Volumes";      kubectl get pvc -A
echo "== Certificates"; kubectl get certificate -A
echo "== Load balancer IP: ${IP:-NONE}"

echo "== DNS (8.8.8.8) + HTTPS"
fail=0
for host in "$DOMAIN" "dbadmin.$DOMAIN" "portainer.$DOMAIN" "traefik.$DOMAIN" "mail.$DOMAIN"; do
  dns=$(dig +short A "$host" @8.8.8.8 | tail -1)
  path=/; [[ $host == traefik.* ]] && path=/dashboard/
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 15 "https://$host$path")
  if [[ $dns == "$IP" ]]; then d=ok; else d="WRONG(${dns:-none})"; fail=1; fi
  [[ $code =~ ^(200|301|302|307|401)$ ]] || fail=1   # 401 = basic auth working
  printf '  %-28s DNS %-20s HTTPS %s\n' "$host" "$d" "$code"
done

echo "== HTTP -> HTTPS"
curl -sI --max-time 10 "http://$DOMAIN" | grep -iE '^(HTTP|location)' || echo "  no answer"
echo "== listmonk health (in cluster)"
kubectl -n listmonk-prod exec deploy/listmonk -c listmonk -- wget -qO- localhost:9000/health; echo
exit $fail
