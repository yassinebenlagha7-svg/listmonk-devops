# 16 · Plan recovery and cleanup

**Stage 16 of 16** · After the demo · [All stages](README.md)

Protect records and uploads before retiring cloud resources.

> **How to explain it**
>
> Persistent volumes help when a Pod is replaced. Recovery from deletion or corruption needs independent backups and a tested restore.

## Back up both data stores

Do this privately in a controlled maintenance window. Check the context and pause application writes for a consistent database and file pair. The following Bash block creates local backups under the ignored `backups/` directory. Treat them as sensitive.

```bash
kubectl config current-context
```

Continue only after confirming the intended cluster. In Bash, the subshell stops on error and leaves the parent shell open.

```bash
(
  set -euo pipefail
  umask 077
  dest="backups/$(date +%Y%m%d-%H%M%S)"
  mkdir -p backups
  mkdir "$dest"
  kubectl -n listmonk-prod exec deploy/postgres -- pg_dump -U postgres -Fc listmonk > "$dest/listmonk.dump"
  kubectl -n listmonk-prod exec deploy/listmonk -c listmonk -- tar -C /listmonk/uploads -cf - . > "$dest/uploads.tar"
  test -s "$dest/listmonk.dump"
  kubectl -n listmonk-prod exec -i deploy/postgres -- pg_restore --list < "$dest/listmonk.dump" > /dev/null
  tar -tf "$dest/uploads.tar" > /dev/null
  printf 'Archive checks passed in %s\n' "$dest"
)
```

Copy the pair to protected storage outside the cluster and keep configuration and credentials separately. The application database dump excludes cluster-wide roles. The archives do not cover Portainer state or other volumes.

## Prove recovery separately

1. Use an isolated PostgreSQL 17 instance with the expected role and a fresh database. Keep outbound email disabled.
2. Restore the dump there with `pg_restore` and extract the matching upload archive to a **new** media directory with the correct ownership.
3. Start the matching application build in isolation. Compare a known list count, open a sample upload and record recovery time. Archive checks alone cannot prove restoration.

## Retire resources only when the lab is finished

Keep the deployment running through the assessment. For local Compose, `make stop` retains named volumes. For cloud retirement, first compare the active gcloud project with `GCP_PROJECT` in your private `.env`. [teardown.sh](../scripts/teardown.sh) uses the active gcloud project for its delete operations. Check the actual targets privately.

```bash
gcloud config get-value project
gcloud container clusters list
gcloud compute addresses list
gcloud compute disks list
```

Only after a verified restore and explicit retirement decision, review and run `scripts/teardown.sh` interactively. It prompts before deleting the cluster and reserved address. Review DNS records, disks, snapshots and remaining load balancers afterwards. Do not remove shared resources.

## Checkpoint

Keep a record of the restore test. After intentional cleanup, verify the cloud inventory and remaining costs.

---

← [15 · Diagnose a failed demonstration](15-troubleshooting.md) &nbsp; | &nbsp; [All stages](README.md) &nbsp; | &nbsp; [Return to the demo](14-live-demo.md)
