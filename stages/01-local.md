# 01 · Run the local lab

**Stage 1 of 16** · Local lab · [All stages](README.md)

Open the app and capture a local message.

> **How to explain it**
>
> Compose runs four services on my laptop. It lets me practise the application workflow before using any cloud resources.

## Start the four containers

Install Docker with Compose v2, GNU Make and Python 3. From the repository root run

```bash
make lab
make status
curl -fsS http://127.0.0.1:9000/health
```

Allow time for the initial image downloads and schema setup. If the image is unavailable, [build it locally](02-image.md) and use `LAB_IMAGE=listmonk:lab make lab`.

| Open on your laptop | What to do |
|---|---|
| [Listmonk](http://127.0.0.1:9000/admin) | Use `labadmin` and the generated `LAB_ADMIN_PASSWORD` from the private `.env.lab` file. |
| [Adminer](http://127.0.0.1:18080) | Choose PostgreSQL, server `postgres`, user and database `listmonk`, and `LAB_DB_PASSWORD`. |
| [Mailpit](http://127.0.0.1:8025) | Look here for the captured message. |

## Capture a local test

In Listmonk settings, set the root URL to `http://127.0.0.1:9000` and the sender to `demo@example.test`. Configure one enabled SMTP server with host `mailpit`, port `1025`, authentication and TLS both set to **None**. Disable any other SMTP entries, save and send a test to `reader@example.test`. Check the subject in Mailpit.

**Why does the URL change?** The browser connects to a published port on your laptop. Inside Compose, Listmonk resolves `mailpit` by service name. Inside the Listmonk container, `localhost` would point back to Listmonk itself.

## Try a restart

Run `make stop` and then `make lab`. PostgreSQL and uploads use named volumes so your settings remain. The Mailpit inbox is temporary. Keep `.env.lab` private and retain it while you use those volumes. Replacing the file will not reset an existing database password.

The local database uses a single role for convenience. GKE separates the database administrator and application roles and adds Traefik, cert-manager and Portainer.

Inspect [docker-compose.yml](../docker-compose.yml) and the [Makefile](../Makefile). The database has no published host port. The three web interfaces bind to `127.0.0.1` on the laptop. If port 9000 is occupied, stop any earlier port-forward in its own terminal before retrying.

## Checkpoint

The health request succeeds, the test subject appears in Mailpit and the Listmonk settings survive a local stop and start.

---

[Project home](../README.md) &nbsp; | &nbsp; [All stages](README.md) &nbsp; | &nbsp; [02 · Build Listmonk from source](02-image.md) →
