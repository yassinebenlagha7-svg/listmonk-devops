# Five-minute live demo

[All stages](../stages/README.md) · [Demo with terminal commands](../stages/14-live-demo.md) · [Recovery during the demo](../stages/15-troubleshooting.md)

Before sharing the screen, sign in privately, open a demo-only workspace and hide real subscriber data. Check that the only enabled SMTP server is Mailpit on port 1025 before sending anything. If the project uses an external mail provider, skip sending and use the [local lab](../stages/01-local.md) for that part.

| Time | Show | Explain |
|---|---|---|
| 0:00 | [Dockerfile](../docker/Dockerfile) and [source version](../docs/source-version.txt) | Node builds the UI. Go compiles Listmonk. The runtime image contains the assembled app. |
| 0:45 | [Cluster commands](../kubernetes/cheatsheet.md) | Match the deployed image to Docker Hub. Show ready pods and the two bound claims. |
| 1:45 | Traefik and certificates | Five hostnames share one public address. Traefik selects a Service by hostname. |
| 2:30 | Listmonk and Mailpit | Send a test with a unique subject to `reader@example.test`. Find the same subject in Mailpit. This verifies SMTP capture. |
| 3:30 | Adminer | Show the schema or use the aggregate query below. The database stays inside the cluster. |
| 4:15 | Portainer | Locate the same deployment and replica count shown in the terminal. Explain what survives a pod replacement. |

```sql
SELECT count(*) AS subscriber_count FROM subscribers;
```

## Three questions to rehearse

**Why can the site go down even with three nodes?** The application and database each have one replica. A replacement takes time, especially when reattaching a volume.

**What survives pod replacement?** PostgreSQL and uploads use persistent claims. Mailpit uses temporary storage. A new Mailpit pod starts with an empty inbox.

**How would you isolate a failure?** Check the public hostname, certificate and route, then Service endpoints, pod readiness and database access. If DNS fails, demonstrate the [local port-forward](../kubernetes/cheatsheet.md) and explain which part it bypasses.
