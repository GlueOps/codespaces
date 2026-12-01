#!/bin/bash
# Recovery checks against a real codespace VM, for the release gate (README "QA / Testing"). Run it
# against a throwaway nonprod VM: it kills things, restarts docker and tailscaled, and reboots.
#   hack/vm-recovery-test.sh root@<vm>        (extra ssh options via SSH_OPTS, e.g. "-i key")
# Health is `dev status` on the VM, so it covers both the browser-editor and the code-tunnel mode.
set -u -o pipefail
target="${1:?usage: hack/vm-recovery-test.sh <ssh-target>}"
read -r -a ssh_opts <<< "${SSH_OPTS:-}"
# No ssh host-key checking: the reboot test compares the VM's host keys itself, and a changed key would otherwise
# make every later ssh fail and the run hang until its time limit.
on() { ssh -o BatchMode=yes -o ConnectTimeout=10 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR "${ssh_opts[@]}" "$target" "$1"; }
fails=0
started() { on "docker container inspect -f '{{.State.StartedAt}}' codespace"; }
# A fault that didn't happen would pass as "healthy after 0s"; each check then confirms its fault happened.
changed() { # <label> <before> <after>
    if [ "$2" != "$3" ]; then return 0; fi
    echo "  FAIL $1: the fault didn't take effect"; fails=$((fails + 1)); return 1
}

wait_healthy() { # <label> <seconds>
    local start=$SECONDS
    while [ $((SECONDS - start)) -lt "$2" ]; do
        if on 'dev status' > /dev/null 2>&1; then echo "  ok   $1: healthy after $((SECONDS - start))s"; return 0; fi
        sleep 3
    done
    echo "  FAIL $1: not healthy after $2s"; on 'dev status' | sed 's/^/       /'
    fails=$((fails + 1))
}

mode=$(on "docker container inspect -f '{{json .Config.Cmd}}' codespace" | grep -q serve-web && echo web || echo tunnel)
echo "== $target (mode: $mode)"
wait_healthy "baseline" 60

before=$(started)
on 'docker exec codespace pkill -9 -x code-tunnel'
wait_healthy "editor main process killed" 60
changed "editor main process killed" "$before" "$(started)"

# Docker gives up on a container whose start fails; the per-minute codespace-ensure has to bring it back.
before=$(started)
on 'docker update --restart=no codespace > /dev/null && docker kill codespace > /dev/null'
wait_healthy "container down with no restart policy" 150
changed "container down with no restart policy" "$before" "$(started)"
on 'docker update --restart=unless-stopped codespace > /dev/null'

# Each sish tunnel on its own: killing one must bring it back without touching the others or the shells.
nrestarts() { on "systemctl show -p NRestarts --value codespace-tunnel@$1"; }
others() { # <id>: every other tunnel's restart count and both ttyds' PIDs
    on "for t in editor shell vm; do [ \$t = $1 ] || systemctl show -p NRestarts --value codespace-tunnel@\$t; done
        systemctl show -p MainPID --value codespace-ttyd@shell codespace-ttyd@vm"
}
# One unit per is-active: with several, it succeeds when any one of them is active.
shells_up() { # <label>
    on 'test -s /etc/glueops/shell_token' || return 0
    local id label
    for id in shell vm; do
        label="codespace shell"; [ "$id" = vm ] && label="VM shell"
        if on "systemctl is-active --quiet codespace-tunnel@$id && systemctl is-active --quiet codespace-ttyd@$id"; then
            echo "  ok   $label up $1"
        else echo "  FAIL $label not up $1 (dev status)"; fails=$((fails + 1)); fi
    done
}
shells_up "at the start"
for t in editor shell vm; do
    on "systemctl is-active --quiet codespace-tunnel@$t" || continue
    before=$(nrestarts "$t"); before_others=$(others "$t")
    on "systemctl kill -s KILL --kill-whom=main codespace-tunnel@$t"
    back=0
    for _ in $(seq 1 15); do
        sleep 3
        [ "$(nrestarts "$t")" != "$before" ] && on "systemctl is-active --quiet codespace-tunnel@$t" && { back=1; break; }
    done
    if [ "$back" = 1 ]; then
        echo "  ok   $t tunnel reconnected"
    else echo "  FAIL $t tunnel not back after its ssh was killed"; fails=$((fails + 1)); fi
    if [ "$before_others" = "$(others "$t")" ]; then
        echo "  ok   the other tunnels and the shells untouched"
    else echo "  FAIL killing the $t tunnel restarted another tunnel or a shell"; fails=$((fails + 1)); fi
done

# A disconnected docker exec leaves its shell in the container: open codespace shells the way ttyd does
# (on a pty, as vscode), make the pty disappear (a closed page, or ttyd dying), and nothing may be left.
if on 'systemctl is-active --quiet codespace-ttyd@shell'; then
    # shellcheck disable=SC2016 # expanded on the VM
    left=$(on 'count() { docker exec codespace sh -c "grep -lz CODESPACE_SHELL_ID= /proc/[0-9]*/environ 2> /dev/null | wc -l"; }
        for _ in 1 2 3 4 5; do
            su vscode -c "script -qfc \"codespace-ttyd --connect\" /dev/null" < /dev/null > /dev/null 2>&1 & sleep 3
            pkill -KILL -f "^script -qfc codespace-ttyd --connect"; sleep 2
        done; count')
    if [ "$left" = 0 ]; then echo "  ok   codespace shells leave nothing in the container when hung up"; else
        echo "  FAIL $left processes left in the container by hung-up codespace shells"; fails=$((fails + 1)); fi
fi
wait_healthy "tunnels killed" 45

on 'systemctl restart tailscaled'
if on 'sleep 3; docker exec codespace test -S /var/run/tailscale/tailscaled.sock'; then
    echo "  ok   tailscale socket visible in the container after a tailscaled restart"
else echo "  FAIL tailscale socket missing in the container after a tailscaled restart"; fails=$((fails + 1)); fi

before=$(started)
on 'systemctl restart docker'
wait_healthy "docker restarted" 60
if [ "$before" = "$(started)" ]; then
    echo "  ok   container kept running through the docker restart (live-restore)"
else echo "  FAIL container was restarted by the docker restart"; fails=$((fails + 1)); fi

# shellcheck disable=SC2016 # expanded on the VM
# The patterns: each token, and the base64 of vscode:<shell token> that ttyd prints. ttyd's own
# command line holds the shell token by design (it has no credential-file option); -o json includes
# the _CMDLINE journald stores with each line. An empty pattern would match everything, so only tokens
# that exist are added.
leaks=$(on 'P=$(mktemp); n=0; c=$(cat /etc/glueops/cde_token 2> /dev/null); t=$(cat /etc/glueops/shell_token 2> /dev/null)
    { [ -n "$c" ] && printf "%s\n" "$c"; [ -n "$t" ] && { printf "%s\n" "$t"; printf "vscode:%s" "$t" | base64 -w0; echo; }; } > $P
    if [ -s $P ]; then
        docker inspect codespace | grep -qFf $P && n=$((n+1))
        docker logs codespace 2>&1 | grep -qFf $P && n=$((n+1))
        journalctl -b -o json --no-pager | grep -qFf $P && n=$((n+1))
        for p in /proc/[0-9]*; do [ "$p" = /proc/$$ ] && continue; [ "$(cat $p/comm 2> /dev/null)" = ttyd ] && continue
            grep -qaFf $P $p/cmdline 2> /dev/null && ! grep -qa grep $p/cmdline && n=$((n+1)); done
    fi
    rm -f $P; echo $n')
if [ "$leaks" = 0 ]; then echo "  ok   tokens not in docker inspect, docker logs, the journal or any command line but ttyd's"; else
    echo "  FAIL a token found in $leaks places"; fails=$((fails + 1)); fi

boot=$(on 'cat /proc/sys/kernel/random/boot_id')
hostkeys=$(on 'cat /etc/ssh/ssh_host_*_key.pub | sort')
on 'systemctl reboot' 2> /dev/null
sleep 20
until on true 2> /dev/null && [ "$(on 'cat /proc/sys/kernel/random/boot_id')" != "$boot" ]; do
    [ $SECONDS -gt 3600 ] && break
    sleep 5
done
wait_healthy "reboot" 300
changed "reboot" "$boot" "$(on 'cat /proc/sys/kernel/random/boot_id')"
if [ "$hostkeys" = "$(on 'cat /etc/ssh/ssh_host_*_key.pub | sort')" ]; then
    echo "  ok   SSH host keys unchanged by the reboot"
else
    echo "  FAIL SSH host keys changed on reboot (cloud-init treated the VM as new)"; fails=$((fails + 1))
fi
shells_up "after the reboot"

# VM metrics are information only in `dev status`, so nothing above notices them. After the reboot, so it also
# covers both units starting by themselves.
metrics_ok() { # <label> <command run on the VM>
    if on "$2" 2> /dev/null; then echo "  ok   $1"; else echo "  FAIL $1"; fails=$((fails + 1)); fi
}
metrics_ok "the image has host-metrics" 'test -x /usr/local/bin/host-metrics'
# The Slack bot's cloud-init ran `host-metrics install`: from here on missing metrics are a failure.
if on 'test -f /etc/glueops/host-metrics.env'; then
    metrics_ok "host-metrics-node-exporter is running" 'systemctl is-active --quiet host-metrics-node-exporter'
    metrics_ok "host-metrics-otelcol is running" 'systemctl is-active --quiet host-metrics-otelcol'
    metrics_ok "node_exporter answers on 127.0.0.1:9109" 'curl -fs -o /dev/null http://127.0.0.1:9109/metrics'
    metrics_ok "port 9109 is on 127.0.0.1 only" "! ss -ltn | grep ':9109 ' | grep -qv '127.0.0.1:9109'"
else
    echo "  skip VM metrics: no /etc/glueops/host-metrics.env (the Slack bot didn't set them up on this VM)"
fi

[ "$fails" = 0 ] && echo "ALL PASS" || { echo "$fails FAILED"; exit 1; }
