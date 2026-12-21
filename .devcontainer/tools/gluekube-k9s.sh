#!/usr/bin/env bash
# gluekube-k9s - open a tmux session with:
#   window "port-forward" : gluekube-ssh kubectl <cluster> (fresh kubeconfig + localhost:<port>
#                           forward); reconnects with `gluekube-ssh port-forward` if the tunnel drops
#   window "k9s"          : k9s, started only once the forward is up (focused)
#
# One cluster per codespace: the kubeconfig ($KUBECONFIG, else ~/.kube/config) is replaced
# by the cluster's, so a session for a second cluster is refused.
#
# Run with --help for usage.
set -euo pipefail

PORT="${GLUEKUBE_PORT:-6443}"
WAIT_TIMEOUT="${GLUEKUBE_WAIT_TIMEOUT:-300}"
# KUBECONFIG may be a colon-separated list; gluekube-ssh writes a single file.
KUBECONFIG_FILE="${KUBECONFIG:-$HOME/.kube/config}"
KUBECONFIG_FILE="${KUBECONFIG_FILE%%:*}"
SELF="$(readlink -f "${BASH_SOURCE[0]}")"
RECONNECT_TRIES=10   # consecutive reconnect attempts before giving up
STABLE_SECS=60       # a forward that stayed up this long resets the attempt counter

die() { echo "error: $*" >&2; exit 1; }
port_open() { (exec 3<>"/dev/tcp/127.0.0.1/$PORT") 2>/dev/null; }

# ---------------------------------------------------------------------------
# Internal: runs inside the "port-forward" window
#   $1 = state dir (mktemp -d): "start" is touched before the session, so a kubeconfig
#        newer than it is fresh; "rc" is written when gluekube-ssh gives up. Removed on exit.
# ---------------------------------------------------------------------------
run_port_forward() {
  STATE="$1"   # global: the EXIT trap runs after this function has returned
  local rc=0 fails=0 start connected=""
  local common=(--profile "$GLUEKUBE_PROFILE" --local-port "$PORT")
  [[ -n "${GLUEKUBE_ORG:-}" ]] && common+=(--org "$GLUEKUBE_ORG")

  # Ctrl-C must stop gluekube-ssh but not this wrapper, so the status stays on screen.
  # A no-op handler, not `trap '' INT`, which gluekube-ssh would inherit as "ignored".
  # SIGHUP stays at its default: a killed window must end this bash at once, and the
  # kernel then hangs up gluekube-ssh and its ssh, which share this process group.
  trap ':' INT
  # Ignoring HUP while cleaning up: on a hangup a second one can end the cleanup halfway.
  trap 'trap "" HUP; rm -f "$STATE/start" "$STATE/rc"; rmdir "$STATE" 2>/dev/null || true' EXIT

  # First run fetches the kubeconfig; reconnects only re-open the forward.
  local cmd=(gluekube-ssh kubectl "$GLUEKUBE_CLUSTER" --kubeconfig "$KUBECONFIG_FILE" "${common[@]}")
  while :; do
    echo "+ ${cmd[*]}"
    start=$SECONDS rc=0
    "${cmd[@]}" || rc=$?
    (( rc == 0 || rc == 130 )) && break            # Ctrl-C (0 once forwarding, 130 while connecting)
    [[ -z "$connected" && "$KUBECONFIG_FILE" -nt "$STATE/start" ]] && connected=1
    [[ -n "$connected" ]] || break                 # never got a kubeconfig: login/lookup failed
    (( SECONDS - start >= STABLE_SECS )) && fails=0
    (( ++fails <= RECONNECT_TRIES )) || break
    echo; echo "Forward ended (status $rc). Reconnecting in 5s (attempt $fails/$RECONNECT_TRIES, Ctrl-C to stop)..."
    sleep 5 || break
    cmd=(gluekube-ssh port-forward "$GLUEKUBE_CLUSTER" "${common[@]}")
  done

  echo "$rc" > "$STATE/rc"                         # tells a still-waiting k9s window to stop
  # Tells a re-run that this session has no forward any more, though the window is still open.
  tmux set-option -t "${TMUX_PANE:-}" @gluekube-k9s-ended 1 2>/dev/null || true
  echo; echo "gluekube-ssh exited with status $rc. Press Enter to close this window."
  read -r || true
}

# ---------------------------------------------------------------------------
# Internal: runs inside the "k9s" window - waits for the forward, then k9s
#   $1 = the port-forward window's state dir, or "-" to skip waiting (window re-created)
# ---------------------------------------------------------------------------
run_k9s() {
  local state="$1" waited=0 out="" ok=""
  if [[ "$state" != - ]]; then
    echo "Waiting for gluekube-ssh: fresh kubeconfig + localhost:$PORT (timeout ${WAIT_TIMEOUT}s)..."
    echo "If gluekube-ssh asks a question, answer it in the 'port-forward' window."
    until [[ -s "$KUBECONFIG_FILE" && "$KUBECONFIG_FILE" -nt "$state/start" ]] && port_open; do
      if [[ -e "$state/rc" ]]; then
        echo; echo "gluekube-ssh exited (status $(cat "$state/rc" 2>/dev/null)) before the forward was up."
        echo "See the 'port-forward' window. Press Enter to close this window."
        read -r || true; exit 1
      fi
      if (( waited >= WAIT_TIMEOUT )); then
        echo; echo "Timed out. Check the 'port-forward' window."
        echo "Press Enter to keep waiting, Ctrl-C to quit."
        read -r || exit 1; waited=0; continue
      fi
      sleep 1; waited=$((waited + 1))
      printf '\r  %ss' "$waited"
    done
    echo
  fi

  # The port can accept before the API answers through the tunnel; check it.
  echo "Checking the API server..."
  for _ in {1..20}; do
    out="$(kubectl --kubeconfig "$KUBECONFIG_FILE" --request-timeout=3s get --raw /readyz 2>&1)" && { ok=1; break; }
    sleep 1
  done
  if [[ -z "$ok" ]]; then
    echo "The API server is not answering through the forward:"
    echo "  $out"
    echo "Press Enter to start k9s anyway, Ctrl-C to quit."
    read -r || exit 1
  fi
  exec k9s --kubeconfig "$KUBECONFIG_FILE"
}

case "${1:-}" in
  __port_forward) run_port_forward "$2"; exit ;;
  __k9s)          run_k9s "$2"; exit ;;
esac

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
usage() {
  cat <<USAGE
Usage: $(basename "$0") --profile <name> --cluster <fqdn> [options]

Opens a tmux session with a 'gluekube-ssh kubectl' port-forward window and a
k9s window (focused) that starts once the forward is up. The kubeconfig
(\$KUBECONFIG, else ~/.kube/config) is replaced with the cluster's, so only one
cluster at a time: a session for another cluster is refused.

Required:
  -p, --profile <name>    saved gluekube-ssh profile, e.g. nonprod
  -c, --cluster <fqdn>    cluster FQDN, e.g. nonprod.foobar.onglueops.com

Options:
  -o, --org <name>        limit cluster lookup to this org
      --port <n>          local port of the forward      [now: $PORT; env GLUEKUBE_PORT]
      --timeout <secs>    seconds to wait for the forward [now: $WAIT_TIMEOUT; env GLUEKUBE_WAIT_TIMEOUT]
  -s, --session <name>    tmux session name               [default: gk-<cluster>, dots as dashes]
  -h, --help              show this help

Running it again for the same cluster attaches to its session (with the flags it
was started with), re-creating whichever window was closed.
USAGE
}

GLUEKUBE_PROFILE="" GLUEKUBE_CLUSTER="" GLUEKUBE_ORG="" SESSION=""
need_val() { [[ $# -ge 2 && -n "$2" && "$2" != -* ]] || die "$1 requires a value"; }
while [[ $# -gt 0 ]]; do
  case "$1" in
    -p|--profile) need_val "$@"; GLUEKUBE_PROFILE="$2"; shift 2 ;;
    -c|--cluster) need_val "$@"; GLUEKUBE_CLUSTER="$2"; shift 2 ;;
    -o|--org)     need_val "$@"; GLUEKUBE_ORG="$2";     shift 2 ;;
    --port)       need_val "$@"; PORT="$2";             shift 2 ;;
    --timeout)    need_val "$@"; WAIT_TIMEOUT="$2";     shift 2 ;;
    -s|--session) need_val "$@"; SESSION="$2";          shift 2 ;;
    -h|--help)    usage; exit 0 ;;
    *)            usage >&2; die "unknown argument: $1" ;;
  esac
done

[[ -n "$GLUEKUBE_PROFILE" ]] || { usage >&2; die "--profile is required"; }
[[ -n "$GLUEKUBE_CLUSTER" ]] || { usage >&2; die "--cluster is required"; }
# Numeric so /dev/tcp gets a port; base 10 so "08" isn't read as octal.
[[ "$PORT" =~ ^[0-9]+$ ]]         || die "--port must be a number"
[[ "$WAIT_TIMEOUT" =~ ^[0-9]+$ ]] || die "--timeout must be a number of seconds"
PORT=$((10#$PORT)) WAIT_TIMEOUT=$((10#$WAIT_TIMEOUT))
(( WAIT_TIMEOUT > 0 ))             || die "--timeout must be more than 0"
for c in gluekube-ssh k9s kubectl tmux; do command -v "$c" >/dev/null || die "$c not found in PATH"; done

# tmux turns '.' and ':' in session names into '_', which breaks targeting it later.
SESSION="${SESSION:-gk-$GLUEKUBE_CLUSTER}"
SESSION="${SESSION//[.:]/-}"

# Settings for the windows, passed explicitly: a tmux server that is already running
# would hand new windows its own (old) environment instead of this shell's.
env_kv=("GLUEKUBE_PROFILE=$GLUEKUBE_PROFILE" "GLUEKUBE_CLUSTER=$GLUEKUBE_CLUSTER"
        "GLUEKUBE_ORG=$GLUEKUBE_ORG" "GLUEKUBE_PORT=$PORT"
        "GLUEKUBE_WAIT_TIMEOUT=$WAIT_TIMEOUT" "KUBECONFIG=$KUBECONFIG_FILE")
for v in GLUEKUBE_SSH_ORG SSH_AUTH_SOCK; do
  if [[ -n "${!v:-}" ]]; then env_kv+=("$v=${!v}"); fi
done
# Through this bash, so the script needs no +x.
launch=(env "${env_kv[@]}" "$BASH" "$SELF")

attach() {
  if [[ -n "${TMUX:-}" ]]; then tmux switch-client -t "=$SESSION"
  else tmux attach-session -t "=$SESSION"; fi
}

# Sessions this tool made carry their cluster in @gluekube-k9s. They all share the kubeconfig,
# so the same cluster re-uses its session and another cluster is refused.
while IFS='|' read -r name cluster; do
  [[ -n "$cluster" ]] || continue
  if [[ "$cluster" != "$GLUEKUBE_CLUSTER" ]]; then
    die "tmux session '$name' is already open for $cluster, and both would use $KUBECONFIG_FILE.
       Close it first: tmux kill-session -t '$name'"
  fi
  SESSION="$name"
done < <(tmux list-sessions -F "#{session_name}|#{@gluekube-k9s}" 2>/dev/null || true)

if tmux has-session -t "=$SESSION" 2>/dev/null; then
  [[ "$(tmux show-options -qv -t "=$SESSION:" @gluekube-k9s)" == "$GLUEKUBE_CLUSTER" ]] ||
    die "tmux session '$SESSION' exists and isn't a gluekube-k9s session; pick another name with -s"
  windows="$(tmux list-windows -t "=$SESSION:" -F '#{window_name}')"
  if grep -qx port-forward <<<"$windows" && [[ -z "$(tmux show-options -qv -t "=$SESSION:" @gluekube-k9s-ended)" ]]; then
    echo "Session '$SESSION' already exists, attaching (it keeps the flags it was started with)."
    if ! grep -qx k9s <<<"$windows"; then
      tmux new-window -t "=$SESSION:" -n k9s "${launch[@]}" __k9s -   # k9s was quit: bring it back
    fi
    tmux select-window -t "=$SESSION:k9s"
    attach; exit
  fi
  # The forward was closed: start over, so k9s isn't left without a tunnel.
  echo "Session '$SESSION' has no forward any more; starting it again."
  tmux kill-session -t "=$SESSION"
fi

if port_open; then
  die "127.0.0.1:$PORT is already in use (see: ss -ltnp 'sport = :$PORT').
       Stop it, or pick another port with --port."
fi

state="$(mktemp -d "${TMPDIR:-/tmp}/gluekube-k9s.XXXXXX")"
touch "$state/start"
if ! tmux new-session -d -s "$SESSION" -n port-forward "${launch[@]}" __port_forward "$state"; then
  rm -f "$state/start"; rmdir "$state"; die "could not create tmux session '$SESSION'"
fi
tmux set-option -t "=$SESSION:" @gluekube-k9s "$GLUEKUBE_CLUSTER"
# Ending this session returns you to your previous one instead of leaving tmux.
tmux set-option -t "=$SESSION:" detach-on-destroy off
tmux new-window -t "=$SESSION:" -n k9s "${launch[@]}" __k9s "$state"
tmux select-window -t "=$SESSION:k9s"
attach
