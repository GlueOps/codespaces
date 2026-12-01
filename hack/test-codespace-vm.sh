#!/bin/bash
# Runs the VM-side checks for developer-setup.sh: the scripts and systemd units it embeds as heredocs
# (codespace-ensure, codespace-tunnel, codespace-ttyd, cde-metrics, dev, and their units). Needs docker:
# everything runs inside a throwaway debian:13 container, the OS the VMs run, so the real systemd, cloud-init and
# sudo are used.
#   1. each embedded file is present and non-empty; bash -n and shellcheck on the scripts
#   2. systemd-analyze verify with cloud-init installed: no ordering cycle (the old launch-dev unit
#      must still produce one, proving the check works)
#   3. VM metrics for real: the packaged node_exporter with the drop-in's flags, and the pinned otelcol
#      (downloaded, so this needs the network) pushing to a local stand-in for the endpoint
#   4. behaviour tests (tests/vm/cases.sh) with docker/systemctl/journalctl/curl/gum/tmux/ssh/otelcol stubbed
set -e -u -o pipefail
cd "$(dirname "$0")/.."

if [ "${1:-}" != --inside ]; then
    command -v docker > /dev/null || { echo "hack/test-codespace-vm.sh: docker is required" >&2; exit 1; }
    exec docker run --rm --hostname testvm --tmpfs /srv/not-a-disk -v "$PWD":/repo:ro -w /repo \
        debian:13@sha256:2dc419c6d7fe3dad0a2f9fd469c34cc90b0f9ba642d8fde837fe3d7d34a0e7f1 \
        bash hack/test-codespace-vm.sh --inside
fi

echo "== install test dependencies"
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq > /dev/null
apt-get install -y -qq --no-install-recommends systemd cloud-init sudo jq bsdutils util-linux openssh-client shellcheck \
    curl ca-certificates python3 prometheus-node-exporter > /dev/null

# delimiter -> installed path, as developer-setup.sh writes them
files=(
    CODESPACE_COMMON_EOF:/usr/local/lib/codespace/common.sh
    CODESPACE_ENSURE_EOF:/usr/local/bin/codespace-ensure
    CODESPACE_TUNNEL_EOF:/usr/local/bin/codespace-tunnel
    CODESPACE_TTYD_EOF:/usr/local/bin/codespace-ttyd
    CODESPACE_METRICS_EOF:/usr/local/bin/cde-metrics
    CODESPACE_METRICS_CONFIG_EOF:/usr/local/lib/codespace/metrics.yaml
    CODESPACE_DEV_EOF:/usr/local/bin/dev
    CODESPACE_ENSURE_UNIT_EOF:/etc/systemd/system/codespace-ensure.service
    CODESPACE_ENSURE_TIMER_EOF:/etc/systemd/system/codespace-ensure.timer
    CODESPACE_TUNNEL_UNIT_EOF:/etc/systemd/system/codespace-tunnel@.service
    CODESPACE_TTYD_UNIT_EOF:/etc/systemd/system/codespace-ttyd@.service
    CODESPACE_METRICS_UNIT_EOF:/etc/systemd/system/cde-metrics.service
    CODESPACE_NODE_EXPORTER_DROPIN_EOF:/etc/systemd/system/prometheus-node-exporter.service.d/cde.conf
)
echo "== extract embedded files"
mkdir -p /usr/local/lib/codespace /etc/systemd/system/prometheus-node-exporter.service.d
for f in "${files[@]}"; do
    delim=${f%%:*} path=${f#*:}
    awk -v d="$delim" 'index($0, "<<'"'"'" d "'"'"'") {f=1; next} f && $0 == d {exit} f' developer-setup.sh > "$path"
    [ -s "$path" ] || { echo "  FAIL: $delim heredoc missing or empty in developer-setup.sh" >&2; exit 1; }
    echo "  $delim -> $path ($(wc -l < "$path") lines)"
done
chmod 755 /usr/local/bin/codespace-ensure /usr/local/bin/codespace-tunnel /usr/local/bin/codespace-ttyd /usr/local/bin/cde-metrics /usr/local/bin/dev

scripts=(/usr/local/lib/codespace/common.sh /usr/local/bin/codespace-ensure /usr/local/bin/codespace-tunnel /usr/local/bin/codespace-ttyd
    /usr/local/bin/cde-metrics /usr/local/bin/dev)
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
for u in codespace-tunnel@editor codespace-tunnel@shell codespace-tunnel@vm codespace-ensure cde-metrics; do
    [ -e "/etc/systemd/system/cloud-init.target.wants/$u.service" ] || { echo "  FAIL: $u isn't wanted by cloud-init.target" >&2; exit 1; }
done
[ -e /etc/systemd/system/timers.target.wants/codespace-ensure.timer ] || { echo "  FAIL: codespace-ensure.timer isn't enabled" >&2; exit 1; }
echo "  ok   every tunnel and codespace-ensure enabled"
# Only the two shells get a ttyd: enabling the bare template would hang one off every tunnel.
wants=(/etc/systemd/system/codespace-tunnel@*.service.wants/codespace-ttyd@*)
if [ "${#wants[@]}" = 2 ] && [ -e /etc/systemd/system/codespace-tunnel@shell.service.wants/codespace-ttyd@shell.service ] \
    && [ -e /etc/systemd/system/codespace-tunnel@vm.service.wants/codespace-ttyd@vm.service ]; then echo "  ok   ttyd wanted by the shell and vm tunnels only"; else
    echo "  FAIL: ttyd wants: ${wants[*]}" >&2; exit 1; fi

# The parts stubs can't check: a flag this node_exporter doesn't know, a bad pin, or a config otelcol rejects
# would otherwise first show at an image build or on a VM.
echo "== VM metrics: node_exporter with the drop-in's flags"
# The drop-in's ExecStart as systemd reads it: continuation lines joined, $$ a literal $, quotes as in a shell.
exec_start="$(sed -n '/^ExecStart=\/usr/,/[^\\]$/p' /etc/systemd/system/prometheus-node-exporter.service.d/cde.conf | sed 's/^ExecStart=//; s/\\$//; s/\$\$/\\$/g' | tr '\n' ' ')"
ne_cmd=()
eval "ne_cmd=($exec_start)"
"${ne_cmd[@]}" > /tmp/node-exporter.log 2>&1 &
ne_pid=$!
for _ in $(seq 1 20); do curl -fs -o /tmp/node-metrics http://127.0.0.1:9100/metrics && break; sleep 0.5; done
[ -s /tmp/node-metrics ] || { echo "  FAIL: node_exporter didn't answer on 127.0.0.1:9100:"; sed 's/^/    /' /tmp/node-exporter.log; exit 1; }
echo "  ok   answers on 127.0.0.1:9100 with $(grep -vc '^#' /tmp/node-metrics) series"
for m in node_cpu_seconds_total node_memory_MemAvailable_bytes node_filesystem_avail_bytes node_vmstat_oom_kill node_pressure_memory_waiting_seconds_total \
    node_netstat_Tcp_RetransSegs node_netstat_Tcp_EstabResets node_netstat_TcpExt_TCPMemoryPressures node_sockstat_TCP_inuse \
    node_timex_sync_status 'node_scrape_collector_success{collector="conntrack"}'; do
    grep -q "^$m" /tmp/node-metrics || { echo "  FAIL: no $m" >&2; exit 1; }
done
echo "  ok   cpu, memory, filesystem, OOM kills, pressure, TCP, sockets and clock sync are there"
if grep -qE '^node_(network_(address|info)|dmi|netclass)' /tmp/node-metrics; then echo "  FAIL: MAC addresses or DMI serials exposed" >&2; exit 1; fi
# The tmpfs at /srv/not-a-disk (docker run above) and the loopback interface give the filters something to leave out.
if grep -E '^node_filesystem_.*fstype=' /tmp/node-metrics | grep -qvE 'fstype="(ext[234]|xfs|btrfs|vfat)"' || grep -qE '^node_network_.*device="lo"' /tmp/node-metrics; then
    echo "  FAIL: a filesystem that isn't a local disk, or the loopback interface, is exposed" >&2; exit 1; fi
echo "  ok   only local-disk filesystems, no loopback interface"
if grep -q 'address=127.0.0.1:9100' /tmp/node-exporter.log; then echo "  ok   listens on 127.0.0.1 only"; else
    echo "  FAIL: not listening on 127.0.0.1:9100 only" >&2; exit 1; fi

echo "== VM metrics: the pinned otelcol pushes to a stand-in endpoint"
OTELCOL_VERSION="" OTELCOL_SHA256="" OTELCOL_URL=""
eval "$(grep -E '^OTELCOL_(VERSION|SHA256|URL)=' developer-setup.sh)"
curl -fsSL --retry 5 --retry-all-errors --connect-timeout 10 "$OTELCOL_URL" -o /tmp/otelcol.tar.gz
echo "$OTELCOL_SHA256  /tmp/otelcol.tar.gz" | sha256sum -c --quiet
tar -xzf /tmp/otelcol.tar.gz -C /tmp --no-same-owner otelcol
echo "  ok   otelcol $OTELCOL_VERSION downloads and matches its sha256"
python3 tests/vm/otlp-sink.py 14318 > /tmp/sink.log 2>&1 &
sink_pid=$!
# The shipped config, with a short interval so the test doesn't wait a minute for the first scrape.
sed 's/scrape_interval: 60s/scrape_interval: 2s/' /usr/local/lib/codespace/metrics.yaml > /tmp/metrics-test.yaml
# Not this container's hostname: node_uname_info carries that anyway, so it would prove nothing.
export CODESPACE_METRICS_URL=http://127.0.0.1:14318/v1/metrics CODESPACE_METRICS_TENANT=test-tenant CODESPACE_METRICS_INSTANCE=instance-label-check CODESPACE_METRICS_IMAGE=image-label-check CODESPACE_METRICS_REGION=region-label-check
/tmp/otelcol validate --config /usr/local/lib/codespace/metrics.yaml < /dev/null || { echo "  FAIL: otelcol rejects metrics.yaml" >&2; exit 1; }
echo "  ok   otelcol accepts metrics.yaml"
timeout 20 /tmp/otelcol --config /tmp/metrics-test.yaml < /dev/null > /tmp/otelcol.log 2>&1 || true
kill "$sink_pid" "$ne_pid" 2> /dev/null || true
unset CODESPACE_METRICS_URL CODESPACE_METRICS_TENANT CODESPACE_METRICS_INSTANCE CODESPACE_METRICS_IMAGE CODESPACE_METRICS_REGION
push="$(head -n1 /tmp/sink.log)"
for want in "POST /v1/metrics" "tenant=test-tenant" "encoding=gzip" "job=yes" "instance=yes" "image_tag=yes" "region=yes" "cpu=yes" "target_attrs=no" "disk_ids=no" "collector_pressure=no"; do
    grep -qF -- "$want" <<< "$push" || { echo "  FAIL: push isn't $want: ${push:-nothing arrived}" >&2; sed 's/^/    /' /tmp/otelcol.log; exit 1; }
done
echo "  ok   $push"
if [ -s /tmp/otelcol.log ]; then echo "  FAIL: otelcol logged at warn or above:"; sed 's/^/    /' /tmp/otelcol.log; exit 1; fi
echo "  ok   nothing logged at warn or above"
rm -f /tmp/otelcol /tmp/otelcol.tar.gz

echo "== behaviour"
install -m 755 tests/vm/stubs/* /usr/local/bin/
bash tests/vm/cases.sh
echo "ALL PASS"
