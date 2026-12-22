#!/bin/bash
# Runs the gluekube-k9s checks: bash syntax, shellcheck (when installed) and the stubbed harness
# (stub gluekube-ssh, k9s and kubectl on a private tmux server). No cluster, no network.
set -e -u -o pipefail
cd "$(dirname "$0")/.."
for c in tmux python3; do command -v "$c" >/dev/null || { echo "hack/test-gluekube-k9s.sh: $c is required" >&2; exit 1; }; done
echo "== bash -n"; bash -n .devcontainer/tools/gluekube-k9s.sh .devcontainer/tests/gluekube-k9s/*.sh hack/test-gluekube-k9s.sh
if command -v shellcheck >/dev/null; then
    echo "== shellcheck $(shellcheck --version | awk '/^version:/{print $2}')"
    shellcheck -S warning .devcontainer/tools/gluekube-k9s.sh .devcontainer/tests/gluekube-k9s/*.sh hack/test-gluekube-k9s.sh
else
    echo "== shellcheck: not installed, skipped"
fi
echo "== gluekube-k9s"; bash .devcontainer/tests/gluekube-k9s/gluekube-k9s.sh | grep -E '^#####|FAIL|assertions' | awk '{print} /^  FAIL/{bad=1} END{exit bad}'
echo "ALL PASS"
