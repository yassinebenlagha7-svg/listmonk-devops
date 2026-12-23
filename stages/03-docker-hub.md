# 03 · Publish to Docker Hub

**Stage 3 of 16** · Registry write · [All stages](README.md)

Connect a published tag to both Kubernetes containers.

> **How to explain it**
>
> GitHub holds the deployment recipe. Docker Hub stores the built image. Kubernetes uses its image reference when it starts a Pod.

## Prepare a release

From the repository root, create the local settings file only if it is missing.

```bash
cp -n .env.example .env
git check-ignore .env .env.lab .secrets/credentials.env
```

Edit `.env` privately. Set `DOCKERHUB_USER` to an account you control and `IMAGE_TAG` to a new tag. Review [the publishing script](../scripts/build-push.sh) first. It rebuilds for Linux AMD64 from the checkout in stage 02 and publishes **both the selected tag and latest**. Use a repository the GKE nodes can pull from. The supplied deployment assumes no private registry credentials.

## Publish once for a new release

```bash
docker login
scripts/build-push.sh
```

Record the digest printed for the selected tag. In the project example, find `v1` on [Docker Hub](https://hub.docker.com/r/yassinebl7/listmonk/tags). `v6.2.0` identifies the upstream release. `v1` identifies the project's container build.

## Match both references

Edit [06-listmonk.yaml](../kubernetes/manifests/06-listmonk.yaml) so the installer and main container use the same new image. The `.env` file does not rewrite YAML.

```bash
grep -n 'image:' kubernetes/manifests/06-listmonk.yaml
make test
```

**If the two lines disagree**, fix both before deploying. A matching tag establishes the requested version. Pinning the digest gives an immutable reference.

## Checkpoint

The target registry shows the selected tag and both image fields agree. For an existing demo, just show the tag and the two YAML lines.

---

← [02 · Build Listmonk from source](02-image.md) &nbsp; | &nbsp; [All stages](README.md) &nbsp; | &nbsp; [04 · Create or inspect GKE](04-gke.md) →
