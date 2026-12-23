# Read-only command sheet

Check the context before presenting. These commands do not redeploy the stack.

```bash
kubectl config current-context
kubectl get nodes
kubectl -n listmonk-prod get deploy,svc,pvc
kubectl -n listmonk-prod get pods -o wide
kubectl -n listmonk-prod get deploy listmonk -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
kubectl -n traefik get svc traefik
kubectl get ingressroute -A
kubectl get certificate -A
```

## If public DNS is unavailable

In one terminal, run the first command and keep it open. In a second, check health.

```bash
kubectl -n listmonk-prod port-forward svc/listmonk 9000:9000
```

```bash
curl -fsS http://127.0.0.1:9000/health
```

Open [the application](http://127.0.0.1:9000/admin). Other optional forwards each need their own terminal.

```bash
kubectl -n listmonk-prod port-forward svc/adminer 18080:8080
kubectl -n listmonk-prod port-forward svc/mailpit 8025:8025
```

These local connections bypass the public Traefik middleware. Keep them on loopback. Press Ctrl+C in each terminal when done.

## Diagnose a startup problem privately

```bash
kubectl -n listmonk-prod get events --sort-by=.metadata.creationTimestamp
kubectl -n listmonk-prod logs deploy/listmonk -c listmonk-install --tail=30
kubectl -n listmonk-prod logs deploy/listmonk -c listmonk --tail=30
```

Review logs privately before screen sharing. Do not display Secret values, login files or subscriber data.
