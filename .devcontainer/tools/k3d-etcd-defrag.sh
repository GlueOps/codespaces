#!/usr/bin/env bash
# k3d-etcd-defrag - defragment a k3d cluster's embedded etcd. Run with --help for usage.
set -euo pipefail

# The k3s image has no etcdctl, so it runs from etcd's own image.
ETCD_IMAGE=k8s.repo.gpkg.io/etcd:3.6.6-0@sha256:60a30b5d81b2217555e2cfb9537f655b7ba97220b99c39ee2e162a7127225890
DB=/var/lib/rancher/k3s/server/db/etcd
TLS=/var/lib/rancher/k3s/server/tls/etcd

usage() {
  cat <<USAGE
Usage: $(basename "$0") [cluster]

Defragments the embedded etcd of a single-server k3d cluster [default: captain]
and shows its size before and after. The API stops answering while it runs.
USAGE
}
die() { echo "error: $*" >&2; exit 1; }

case "${1:-}" in
  -h|--help) usage; exit 0 ;;
  -*)        usage >&2; die "unknown argument: $1" ;;
esac
(( $# <= 1 )) || { usage >&2; die "expected one cluster name"; }

cluster="${1:-captain}"
server="k3d-$cluster-server-0"
[[ "$(docker inspect -f '{{.State.Running}}' "$server" 2>/dev/null)" == true ]] ||
  die "$server isn't running (see: k3d cluster list)"
docker exec "$server" test -d "$DB" ||
  die "cluster '$cluster' uses SQLite, not etcd; recreate it with the current GlueOps/k3d config"

etcdctl() {
  docker run --rm --network "container:$server" --volumes-from "$server:ro" --entrypoint etcdctl "$ETCD_IMAGE" \
    --endpoints=https://127.0.0.1:2379 --command-timeout=60s \
    --cacert="$TLS/server-ca.crt" --cert="$TLS/client.crt" --key="$TLS/client.key" "$@"
}
etcdctl endpoint status -w table
etcdctl defrag
etcdctl endpoint status -w table
