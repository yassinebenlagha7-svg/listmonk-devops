# 02 · Build Listmonk from source

**Stage 2 of 16** · Local build · [All stages](README.md)

Match the upstream commit and inspect the runtime image.

> **How to explain it**
>
> I use the original application source and my own build instructions. Node builds the UI, Go compiles the server and Alpine runs the finished program.

## Verify the checkout

If `source/listmonk` already exists, skip the clone line and inspect `git -C source/listmonk status --short` before building.

The [source record](../docs/source-version.txt) pins upstream Listmonk. This repository stores the deployment and its [custom Dockerfile](../docker/Dockerfile). The upstream checkout stays under the ignored `source/` directory.

```bash
git clone --branch v6.2.0 --depth 1 https://github.com/knadh/listmonk.git source/listmonk
git -C source/listmonk rev-parse HEAD
awk '/^Commit:/ {print $2}' docs/source-version.txt
```

Compare the last two lines before building. If they differ, stop and check the release. If the directory exists, check its current revision and local changes first.

## Follow the three stages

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


| Find in the [Dockerfile](../docker/Dockerfile) | What crosses the stage boundary |
|---|---|
| `FROM node:22-alpine AS frontend` | Vue admin UI and email editor assets |
| `FROM golang:1.26-alpine AS backend` | `go build` compiles the server. `stuffbin` embeds assets and SQL. |
| `FROM alpine:3` | The binary, configuration template and entrypoint go into the runtime image. |

The final argument to `docker build` selects the source directory. The `-f` option selects the Dockerfile from this repository. The build does not require credentials from the project root.

**If the build fails**, check that Docker is running and `source/listmonk/go.mod` exists. The local Compose lab can reuse existing database volumes. Its first initialization may already have happened.

## Checkpoint

The two source hashes agree, the local image has an ID, and the lab starts with `listmonk:lab`.

---

← [01 · Run the local lab](01-local.md) &nbsp; | &nbsp; [All stages](README.md) &nbsp; | &nbsp; [03 · Publish to Docker Hub](03-docker-hub.md) →
