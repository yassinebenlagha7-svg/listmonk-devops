# 12 · Capture a test email in Mailpit

**Stage 12 of 16** · Isolated lab · [All stages](README.md)

Explain the SMTP and web ports with one captured subject.

> **How to explain it**
>
> Listmonk submits mail to port 1025. I inspect the test inbox through port 8025. A captured message proves the internal SMTP path.

## Trace two different connections

```mermaid
flowchart TD
  A["Listmonk Pod"] -->|SMTP 1025| B["Mailpit"]
  C["Browser"] -->|HTTPS| D["Traefik"]
  D -->|HTTP 8025| B
  B --> E[("Temporary inbox")]
```

Open [14-mailpit.yaml](../kubernetes/manifests/14-mailpit.yaml) and locate the two Service ports, `emptyDir` and the public inbox route.

```bash
kubectl -n listmonk-prod get svc mailpit
kubectl -n listmonk-prod get pods -l app=mailpit
```

## Rehearse privately

1. Check **Settings → SMTP** before screen sharing. The [deployment script](../scripts/deploy.sh) checks configured hostnames and may preserve an existing provider.
2. Use an isolated lab with only `mailpit` on `1025` enabled, no external relay, and SMTP authentication and TLS disabled for the local test receiver. If unsure, use the [local Compose lab](01-local.md) or show an unsent draft.
3. Use a test recipient `reader@example.test` and a unique subject such as `Club rehearsal 742`. Use the test action only. Leave the campaign unsent.
4. Open the corresponding inbox, [cloud](https://mail.yassinebl.tech) or [local](http://127.0.0.1:8025), and match the subject.

**If the inbox is empty**, confirm the environment, SMTP hostname and port. Inside Listmonk, `localhost` refers to Listmonk's own network namespace. Mailpit’s `emptyDir` survives a container restart in the same Pod and disappears when the Pod is removed.

## Checkpoint

Identify the matching test subject and both ports. External delivery remains untested.

---

← [11 · Inspect Kubernetes in Portainer](11-portainer.md) &nbsp; | &nbsp; [All stages](README.md) &nbsp; | &nbsp; [13 · Verify the repository and live system](13-verification.md) →
