#!/bin/bash
# Builds the slim image from a full codespaces image and smoke-tests it. It stays tagged locally; the release workflow
# pushes it. Needs docker, and pulls the full image (~2.7 GB) if it isn't there.
# Usage: hack/test-slim-image.sh <full image> <slim image to tag>
set -e -u -o pipefail
cd "$(dirname "$0")/.."
full=${1:?usage: hack/test-slim-image.sh <full image> <slim image to tag>}
slim=${2:?usage: hack/test-slim-image.sh <full image> <slim image to tag>}

echo "== build $slim from $full"
docker build --build-arg CODESPACES_IMAGE="$full" -t "$slim" - < .devcontainer/Dockerfile.slim

echo "== smoke test"
# Started the way captain-upgrade starts it
docker run --rm --init --entrypoint bash -e HOME=/home/vscode "$slim" -euxo pipefail -c '
    captain-utils --version
    gluekube-ssh --version
    helm version --short
    kubectl version --client
    yq --version
    ssh -V
    test -s /etc/ssl/certs/ca-certificates.crt
    repos=$(helm repo list)
    grep -q "^argo[[:space:]]" <<<"$repos"
    grep -q "^glueops-platform[[:space:]]" <<<"$repos"
'
echo "ALL PASS"
