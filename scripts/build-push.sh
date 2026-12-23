#!/usr/bin/env bash
# Build listmonk from source with our multi-stage Dockerfile and push it to Docker Hub.
set -euo pipefail
cd "$(dirname "$0")/.."
set -a; source .env; set +a

IMAGE="docker.io/${DOCKERHUB_USER}/listmonk:${IMAGE_TAG}"
VERSION=$(grep '^Version:' docs/source-version.txt | awk '{print $2}')

docker build \
  --platform linux/amd64 \
  --build-arg LISTMONK_VERSION="$VERSION" \
  -f docker/Dockerfile \
  -t "$IMAGE" \
  -t "docker.io/${DOCKERHUB_USER}/listmonk:latest" \
  source/listmonk

docker push "$IMAGE"
docker push "docker.io/${DOCKERHUB_USER}/listmonk:latest"
echo "Pushed $IMAGE"
