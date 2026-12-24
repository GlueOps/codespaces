#!/bin/bash
# Runs the VM-side checks for developer-setup.sh: the scripts and systemd units it embeds as heredocs
# (codespace-ensure, codespace-tunnel, codespace-ttyd, dev, and their units). Needs docker:
# everything runs inside a throwaway debian:13 container, the OS the VMs run, so the real systemd, cloud-init and
# sudo are used.
#   1. each embedded file is present and non-empty; bash -n and shellcheck on the scripts
#   2. systemd-analyze verify with cloud-init installed: no ordering cycle (the old launch-dev unit
#      must still produce one, proving the check works)
#   3. the host-metrics pin: install.sh downloads (so this needs the network) and matches its sha256, and its
#      `fetch` installs the binaries and the host-metrics command but sets nothing up
#   4. behaviour tests (tests/vm/cases.sh) with docker/systemctl/journalctl/curl/gum/tmux/ssh stubbed
set -e -u -o pipefail
cd "$(dirname "$0")/.."

if [ "${1:-}" != --inside ]; then
    command -v docker > /dev/null || { echo "hack/test-codespace-vm.sh: docker is required" >&2; exit 1; }
    exec docker run --rm --hostname testvm -v "$PWD":/repo:ro -w /repo \
        debian:13@sha256:2dc419c6d7fe3dad0a2f9fd469c34cc90b0f9ba642d8fde837fe3d7d34a0e7f1 \
        bash hack/test-codespace-vm.sh --inside
fi

echo "== install test dependencies"
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq > /dev/null
apt-get install -y -qq --no-install-recommends systemd cloud-init sudo jq bsdutils util-linux openssh-client shellcheck \
    curl ca-certificates tar > /dev/null

# delimiter -> installed path, as developer-setup.sh writes them
files=(
    CODESPACE_MODULES_EOF:/etc/modules-load.d/glueops-codespaces.conf
    CODESPACE_SYSCTL_EOF:/etc/sysctl.d/99-glueops-codespaces.conf
    CODESPACE_COMMON_EOF:/usr/local/lib/codespace/common.sh
    CODESPACE_ENSURE_EOF:/usr/local/bin/codespace-ensure
    CODESPACE_TUNNEL_EOF:/usr/local/bin/codespace-tunnel
    CODESPACE_TTYD_EOF:/usr/local/bin/codespace-ttyd
    CODESPACE_DEV_EOF:/usr/local/bin/dev
    CODESPACE_ENSURE_UNIT_EOF:/etc/systemd/system/codespace-ensure.service
    CODESPACE_ENSURE_TIMER_EOF:/etc/systemd/system/codespace-ensure.timer
    CODESPACE_TUNNEL_UNIT_EOF:/etc/systemd/system/codespace-tunnel@.service
    CODESPACE_TTYD_UNIT_EOF:/etc/systemd/system/codespace-ttyd@.service
)
echo "== extract embedded files"
mkdir -p /usr/local/lib/codespace
for f in "${files[@]}"; do
    delim=${f%%:*} path=${f#*:}
    awk -v d="$delim" 'index($0, "<<'"'"'" d "'"'"'") {f=1; next} f && $0 == d {exit} f' developer-setup.sh > "$path"
    [ -s "$path" ] || { echo "  FAIL: $delim heredoc missing or empty in developer-setup.sh" >&2; exit 1; }
    echo "  $delim -> $path ($(wc -l < "$path") lines)"
done
chmod 755 /usr/local/bin/codespace-ensure /usr/local/bin/codespace-tunnel /usr/local/bin/codespace-ttyd /usr/local/bin/dev

scripts=(/usr/local/lib/codespace/common.sh /usr/local/bin/codespace-ensure /usr/local/bin/codespace-tunnel /usr/local/bin/codespace-ttyd
    /usr/local/bin/dev)
echo "== bash -n"
for f in developer-setup.sh "${scripts[@]}" tests/vm/cases.sh tests/vm/stubs/* hack/test-codespace-vm.sh hack/vm-recovery-test.sh; do bash -n "$f"; done
echo "== shellcheck $(shellcheck --version | awk '/^version:/{print $2}')"
shellcheck -S warning -s bash "${scripts[@]}" tests/vm/cases.sh tests/vm/stubs/* hack/test-codespace-vm.sh hack/vm-recovery-test.sh

groupadd -f docker
useradd -m -u 1337 -G docker -s /bin/bash vscode
echo "vscode ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/vscode
mkdir -p /run/lock /workspaces

echo "== systemd-analyze verify"
# In a container cloud-init's generator never runs, so nothing pulls in cloud-init.target; on a VM
# it does. Link it in by hand or the units hung off it are never checked. verify exits 0 even when
# it finds a cycle, so the output is what's checked.
ln -sf /lib/systemd/system/cloud-init.target /etc/systemd/system/multi-user.target.wants/cloud-init.target
# developer-setup.sh's own enable command (it spans lines), without sudo.
enable_cmd=$(sed -n '/^sudo systemctl enable codespace-ensure/,/[^\\]$/p' developer-setup.sh)
bash -c "${enable_cmd#sudo }" 2> /dev/null
verify() { systemd-analyze verify --man=no default.target 2>&1 || true; }
out="$(verify)"
if grep -qi 'ordering cycle' <<< "$out"; then
    echo "  FAIL: ordering cycle:"; echo "$out" | sed 's/^/    /'; exit 1
fi
echo "  ok   no ordering cycle"
# Negative control: the launch-dev.service that shipped before these units.
printf '[Unit]\nAfter=network-online.target docker.service cloud-final.service\nWants=network-online.target cloud-final.service\n[Service]\nType=oneshot\nExecStart=/bin/true\n[Install]\nWantedBy=multi-user.target\n' \
    > /etc/systemd/system/launch-dev.service
systemctl enable launch-dev.service 2> /dev/null
if grep -qi 'ordering cycle' <<< "$(verify)"; then echo "  ok   old launch-dev.service still detected as a cycle"; else
    echo "  FAIL: the cycle check no longer detects the old launch-dev.service cycle" >&2; exit 1; fi
systemctl disable launch-dev.service 2> /dev/null; rm /etc/systemd/system/launch-dev.service

# The image build fills the volumes ahead of time; if its mounts drift from codespace-ensure's, the fill
# lands in volumes nobody uses and first starts are slow again.
echo "== volume prefill matches codespace-ensure"
vols='-v codespace-home:/home/vscode -v codespace-nix:/nix'
if grep -qF -- "--entrypoint true $vols" developer-setup.sh && grep -qF -- "$vols \\" /usr/local/bin/codespace-ensure; then
    echo "  ok   same volumes and mount points"
else echo "  FAIL: the build-time volume fill and codespace-ensure use different volumes" >&2; exit 1; fi

echo "== units enabled at setup"
for u in codespace-tunnel@editor codespace-tunnel@shell codespace-tunnel@vm codespace-ensure; do
    [ -e "/etc/systemd/system/cloud-init.target.wants/$u.service" ] || { echo "  FAIL: $u isn't wanted by cloud-init.target" >&2; exit 1; }
done
[ -e /etc/systemd/system/timers.target.wants/codespace-ensure.timer ] || { echo "  FAIL: codespace-ensure.timer isn't enabled" >&2; exit 1; }
echo "  ok   every tunnel and codespace-ensure enabled"
# Only the two shells get a ttyd: enabling the bare template would hang one off every tunnel.
wants=(/etc/systemd/system/codespace-tunnel@*.service.wants/codespace-ttyd@*)
if [ "${#wants[@]}" = 2 ] && [ -e /etc/systemd/system/codespace-tunnel@shell.service.wants/codespace-ttyd@shell.service ] \
    && [ -e /etc/systemd/system/codespace-tunnel@vm.service.wants/codespace-ttyd@vm.service ]; then echo "  ok   ttyd wanted by the shell and vm tunnels only"; else
    echo "  FAIL: ttyd wants: ${wants[*]}" >&2; exit 1; fi

echo "== host-metrics: the pin, and fetch"
HOST_METRICS_VERSION="" HOST_METRICS_SHA256="" HOST_METRICS_URL=""
eval "$(grep -E '^HOST_METRICS_(VERSION|SHA256|URL)=' developer-setup.sh)"
[ -n "$HOST_METRICS_VERSION" ] && [ -n "$HOST_METRICS_SHA256" ] && [ -n "$HOST_METRICS_URL" ] \
    || { echo "  FAIL: HOST_METRICS_VERSION, _SHA256 or _URL missing from developer-setup.sh" >&2; exit 1; }
# Only the placeholder skips, so a real pin is always checked.
if [ "$HOST_METRICS_SHA256" = 0000000000000000000000000000000000000000000000000000000000000000 ]; then
    echo "  SKIP host-metrics $HOST_METRICS_VERSION: HOST_METRICS_SHA256 is still the all-zeros placeholder (set it at release)"
else
    hm_tmp="$(mktemp -d -p /tmp)"
    curl -fsSL --retry 5 --retry-all-errors --connect-timeout 10 "$HOST_METRICS_URL" -o "$hm_tmp/install.sh"
    echo "$HOST_METRICS_SHA256  $hm_tmp/install.sh" | sha256sum -c --quiet
    echo "  ok   host-metrics $HOST_METRICS_VERSION's install.sh downloads and matches its sha256"
    bash "$hm_tmp/install.sh" fetch < /dev/null > "$hm_tmp/fetch.log" 2>&1 || { echo "  FAIL: fetch:"; sed 's/^/    /' "$hm_tmp/fetch.log"; exit 1; }
    for f in /usr/local/bin/host-metrics /usr/local/lib/host-metrics/node_exporter /usr/local/lib/host-metrics/otelcol; do
        [ -x "$f" ] || { echo "  FAIL: fetch didn't install $f" >&2; exit 1; }
    done
    echo "  ok   fetch installs the host-metrics command and both binaries"
    if compgen -G '/etc/systemd/system/host-metrics-*' > /dev/null || [ -e /etc/glueops/host-metrics.env ]; then
        echo "  FAIL: fetch wrote units or settings" >&2; exit 1; fi
    echo "  ok   and no units or settings"
    rm -rf "$hm_tmp"
fi

echo "== behaviour"
install -m 755 tests/vm/stubs/* /usr/local/bin/
bash tests/vm/cases.sh
echo "ALL PASS"
