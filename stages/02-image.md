# 2 · Build the application

The [source record](../docs/source-version.txt) pins upstream Listmonk. This repository stores the deployment and its [custom Dockerfile](../docker/Dockerfile). The upstream checkout stays under the ignored `source/` directory.

```bash
git clone --branch v6.2.0 --depth 1 https://github.com/knadh/listmonk.git source/listmonk
git -C source/listmonk rev-parse HEAD
awk '/^Commit:/ {print $2}' docs/source-version.txt
```

Compare the last two lines before building. If they differ, stop and check the release. If the directory exists, check its current revision and local changes first.

```mermaid
flowchart LR
  A["Vue UI and email builder"] --> B["Node builds assets"]
  B --> C["Go and stuffbin"]
  D["Go source and SQL"] --> C
  C --> E["Alpine runtime"]
```

```bash
docker build -f docker/Dockerfile -t listmonk:lab source/listmonk
docker image inspect listmonk:lab --format '{{.Id}}'
LAB_IMAGE=listmonk:lab make lab
```

**Publishing for GKE** requires a Docker Hub login. Copy `.env.example` to `.env` if needed and set `DOCKERHUB_USER` and `IMAGE_TAG`. Use a distinct version tag so the change is visible during rollout. `docker login` followed by `scripts/build-push.sh` publishes both that tag and `latest` for Linux AMD64.

Update **both** image entries in [06-listmonk.yaml](../kubernetes/manifests/06-listmonk.yaml). The init container migrates the schema before the main container serves traffic. Run `make test` to detect mismatched image names. `.env` by itself does not rewrite these entries.
