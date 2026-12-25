#!/usr/bin/env bash
# glueops-ai - install the GlueOps AI plugins (internal-glueops/ai-plugins) after asking.
set -euo pipefail

REPO=internal-glueops/ai-plugins

read -r -p "Install the GlueOps AI plugins from $REPO? [y/N] " answer || true
case "${answer,,}" in
  y|yes) ;;
  *) echo "Not installed."; exit 0 ;;
esac

# Fetched whole before running, so a failed or cut-off download runs nothing.
script="$(gh api "repos/$REPO/contents/bootstrap.sh" -H 'Accept: application/vnd.github.raw')" || {
  echo "error: can't fetch bootstrap.sh from $REPO (signed in? try 'yolo'; else ask an org owner for access)" >&2
  exit 1
}
bash <<<"$script"
