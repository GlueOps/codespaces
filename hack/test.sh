#!/bin/bash
# Convenience wrapper: runs every app's checks. Each app has its own runner and its own CI workflow
# with per-app path triggers - use these directly when working on one app:
#   hack/test-app-chart-preflight.sh (app-chart-preflight)
#   hack/test-gluekube-k9s.sh        (gluekube-k9s)
#   hack/test-codespace-vm.sh    (developer-setup.sh's VM scripts and units; needs docker and the
#                                 network, so here it only runs with CODESPACE_VM_TEST_DOCKER=1)
# Not run here: hack/test-slim-image.sh (the slim image; needs docker and a full image to copy from).
set -e -u -o pipefail
cd "$(dirname "$0")"
bash -n test.sh
echo "#### app-chart-preflight ####"
./test-app-chart-preflight.sh
echo "#### gluekube-k9s ####"
./test-gluekube-k9s.sh
echo "#### codespace VM ####"
if [ "${CODESPACE_VM_TEST_DOCKER:-0}" = 1 ]; then
    ./test-codespace-vm.sh
else
    echo "skipped (set CODESPACE_VM_TEST_DOCKER=1 to run; needs docker)"
fi
