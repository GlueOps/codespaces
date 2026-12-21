#!/usr/bin/env bash
# gluekube-k9s - open a tmux session with:
#   window "port-forward" : gluekube-ssh kubectl <cluster> (fresh kubeconfig + localhost:<port>
#                           forward); reconnects with `gluekube-ssh port-forward` if the tunnel drops
#   window "k9s"          : k9s, started only once the forward is up (focused)
#
# Meant for a codespace dedicated to one cluster: the kubeconfig ($KUBECONFIG, else
# ~/.kube/config) is replaced by the cluster's admin.conf.
#
# Run with --help for usage.
set -euo pipefail

PORT="${GLUEKUBE_PORT:-6443}"
WAIT_TIMEOUT="${GLUEKUBE_WAIT_TIMEOUT:-300}"
# KUBECONFIG may be a colon-separated list; gluekube-ssh writes a single file.
KUBECONFIG_FILE="${KUBECONFIG:-$HOME/.kube/config}"
KUBECONFIG_FILE="${KUBECONFIG_FILE%%:*}"
# Portable `readlink -f` (older macOS has none).
SELF="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)/$(basename "${BASH_SOURCE[0]}")"
RECONNECT_TRIES=10   # consecutive reconnect attempts before giving up
STABLE_SECS=60       # a forward that stayed up this long resets the attempt counter

die() { echo "error: $*" >&2; exit 1; }
port_open() { (exec 3<>"/dev/tcp/127.0.0.1/$PORT") 2>/dev/null; }

# ---------------------------------------------------------------------------
# Internal: runs inside the "port-forward" window
#   $1 = marker file, created just before the session; its mtime tells a fresh
#        kubeconfig from a stale one. This window owns it and removes it on exit.
# ---------------------------------------------------------------------------
run_port_forward() {
  MARKER="$1"   # global: the EXIT trap runs after this function has returned
  local rc=0 fails=0 start connected=""
  local common=(--profile "$GLUEKUBE_PROFILE" --local-port "$PORT")
  [[ -n "${GLUEKUBE_ORG:-}" ]] && common+=(--org "$GLUEKUBE_ORG")

  # Ctrl-C must stop gluekube-ssh but not this wrapper, so the status stays on screen.
  # A no-op handler (not `trap '' INT`, which gluekube-ssh would inherit as "ignored").
  trap ':' INT
  # Leave SIGHUP at its default: when the window/session is killed this bash must die
  # at once (a trap would wait for gluekube-ssh to exit first, i.e. never); the kernel
  # then hangs up the whole foreground group, gluekube-ssh and its ssh included.
  # gluekube-ssh runs ssh -L <port>:localhost:...; if that ssh outlived it (window
  # killed), stop it so it doesn't hold the port. Only once our own forward was up
  # (fresh kubeconfig): the port was free at start, so a forward on it is then ours.
  trap 'if [[ "$KUBECONFIG_FILE" -nt "$MARKER" ]]; then
          pkill -u "$(id -u)" -f -- "-L ?${PORT}:localhost:" 2>/dev/null || true
        fi
        rm -f "$MARKER" "$MARKER.rc"' EXIT

  # First run fetches the kubeconfig; reconnects only re-open the forward.
  local cmd=(gluekube-ssh kubectl "$GLUEKUBE_CLUSTER" --kubeconfig "$KUBECONFIG_FILE" "${common[@]}")
  while :; do
    echo "+ ${cmd[*]}"
    start=$SECONDS rc=0
    "${cmd[@]}" || rc=$?
    (( rc == 0 )) && break                         # Ctrl-C: gluekube-ssh ends normally (0)
    # Window/session killed: don't reconnect into a pane nobody can see.
    tmux display-message -p -t "${TMUX_PANE:-}" '' >/dev/null 2>&1 || exit "$rc"
    [[ -z "$connected" && "$KUBECONFIG_FILE" -nt "$MARKER" ]] && connected=1
    [[ -n "$connected" ]] || break                 # never got a kubeconfig: login/lookup failed
    (( SECONDS - start >= STABLE_SECS )) && fails=0
    (( ++fails <= RECONNECT_TRIES )) || break
    echo; echo "Forward ended (status $rc). Reconnecting in 5s (attempt $fails/$RECONNECT_TRIES, Ctrl-C to stop)..."
    sleep 5 || break
    tmux display-message -p -t "${TMUX_PANE:-}" '' >/dev/null 2>&1 || exit "$rc"
    cmd=(gluekube-ssh port-forward "$GLUEKUBE_CLUSTER" "${common[@]}")
  done

  echo "$rc" > "$MARKER.rc"                        # tells a still-waiting k9s window to stop
  echo; echo "gluekube-ssh exited with status $rc. Press Enter to close this window."
  read -r || true
}

# ---------------------------------------------------------------------------
# Internal: runs inside the "k9s" window - waits for the forward, then k9s
#   $1 = marker file, or "-" to skip waiting (window re-created on re-attach)
# ---------------------------------------------------------------------------
run_k9s() {
  local marker="$1" waited=0 out="" ok=""
  if [[ "$marker" != - ]]; then
    echo "Waiting for gluekube-ssh: fresh kubeconfig + localhost:$PORT (timeout ${WAIT_TIMEOUT}s)..."
    echo "If gluekube-ssh asks a question, answer it in the 'port-forward' window."
    until [[ -s "$KUBECONFIG_FILE" && "$KUBECONFIG_FILE" -nt "$marker" ]] && port_open; do
      if [[ -e "$marker.rc" ]]; then
        echo; echo "gluekube-ssh exited (status $(cat "$marker.rc" 2>/dev/null)) before the forward was up."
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
  if command -v kubectl >/dev/null; then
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
install_tmux() {
  command -v tmux >/dev/null && return
  echo "tmux not found, installing..."
  local sudo=""
  [[ $EUID -ne 0 ]] && command -v sudo >/dev/null && sudo="sudo"
  if   command -v apt-get >/dev/null; then $sudo apt-get update -y && $sudo apt-get install -y tmux
  elif command -v dnf     >/dev/null; then $sudo dnf install -y tmux
  elif command -v yum     >/dev/null; then $sudo yum install -y tmux
  elif command -v apk     >/dev/null; then $sudo apk add --no-cache tmux
  elif command -v pacman  >/dev/null; then $sudo pacman -Sy --noconfirm tmux
  elif command -v brew    >/dev/null; then brew install tmux
  else die "no supported package manager found; install tmux manually"
  fi
}

check_tmux_version() {
  # Window commands are passed as several arguments, which needs tmux >= 3.0.
  local v; v="$(tmux -V)"
  if [[ "$v" =~ ([0-9]+)\.([0-9]+) ]]; then
    (( BASH_REMATCH[1] >= 3 )) || die "tmux >= 3.0 required (found: $v)"
  fi
}

usage() {
  cat <<USAGE
Usage: $(basename "$0") --profile <name> --cluster <fqdn> [options]

Opens a tmux session with a 'gluekube-ssh kubectl' port-forward window and a
k9s window (focused) that starts once the forward is up. The kubeconfig
(\$KUBECONFIG, else ~/.kube/config) is replaced with the cluster's.

Required:
  -p, --profile <name>    saved gluekube-ssh profile, e.g. nonprod
  -c, --cluster <fqdn>    cluster FQDN, e.g. nonprod.foobar.onglueops.com

Options:
  -o, --org <name>        limit cluster lookup to this org     [default: \$GLUEKUBE_SSH_ORG]
      --port <n>          local port of the forward            [default: 6443]
      --timeout <secs>    seconds to wait for the forward      [default: 300]
  -s, --session <name>    tmux session name                    [default: gk-<cluster>]
  -h, --help              show this help
USAGE
}

GLUEKUBE_PROFILE="" GLUEKUBE_CLUSTER="" GLUEKUBE_ORG="${GLUEKUBE_SSH_ORG:-}" SESSION=""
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
[[ "$PORT" =~ ^[0-9]+$ ]]         || die "--port must be a number"
[[ "$WAIT_TIMEOUT" =~ ^[0-9]+$ ]] || die "--timeout must be a number of seconds"
PORT=$((10#$PORT)) WAIT_TIMEOUT=$((10#$WAIT_TIMEOUT))   # "08" would otherwise be read as octal
(( PORT >= 1 && PORT <= 65535 ))  || die "--port must be between 1 and 65535"
command -v gluekube-ssh >/dev/null || die "gluekube-ssh not found in PATH"
command -v k9s >/dev/null          || die "k9s not found in PATH"
install_tmux
check_tmux_version

# tmux turns '.' and ':' in session names into '_', which breaks targeting it later.
SESSION="${SESSION:-gk-$GLUEKUBE_CLUSTER}"
SESSION="${SESSION//[.:]/-}"

# Settings for the windows. Passed explicitly: a running tmux server would otherwise
# hand new windows its own (old) environment instead of this shell's.
env_kv=("GLUEKUBE_PROFILE=$GLUEKUBE_PROFILE" "GLUEKUBE_CLUSTER=$GLUEKUBE_CLUSTER"
        "GLUEKUBE_ORG=$GLUEKUBE_ORG" "GLUEKUBE_PORT=$PORT"
        "GLUEKUBE_WAIT_TIMEOUT=$WAIT_TIMEOUT" "KUBECONFIG=$KUBECONFIG_FILE")
for v in SSH_AUTH_SOCK HTTP_PROXY HTTPS_PROXY NO_PROXY http_proxy https_proxy no_proxy \
         XDG_CONFIG_HOME XDG_STATE_HOME; do
  if [[ -n "${!v:-}" ]]; then env_kv+=("$v=${!v}"); fi
done
# Run through this bash, so the script needs no +x and no other bash is picked up.
launch=(env "${env_kv[@]}" "$BASH" "$SELF")

attach() {
  if [[ -n "${TMUX:-}" ]]; then tmux switch-client -t "=$SESSION"
  else tmux attach-session -t "=$SESSION"; fi
}

# Re-use an existing session for this cluster instead of opening a second forward.
if tmux has-session -t "=$SESSION" 2>/dev/null; then
  echo "Session '$SESSION' already exists, attaching (it keeps the flags it was started with)."
  if ! tmux list-windows -t "=$SESSION:" -F '#{window_name}' | grep -qx k9s; then
    tmux new-window -t "=$SESSION:" -n k9s "${launch[@]}" __k9s -   # k9s was quit: bring it back
  fi
  tmux select-window -t "=$SESSION:k9s"
  attach; exit
fi

if port_open; then
  die "127.0.0.1:$PORT is already in use (another forward? see 'gluekube-ssh port-forward list'
       or 'ss -ltnp \"sport = :$PORT\"'). Stop it, or pick another port with --port."
fi

marker="$(mktemp "${TMPDIR:-/tmp}/gluekube-k9s.XXXXXX")"
if ! tmux new-session -d -s "$SESSION" -n port-forward "${launch[@]}" __port_forward "$marker"; then
  rm -f "$marker"; die "could not create tmux session '$SESSION'"
fi
tmux new-window -t "=$SESSION:" -n k9s "${launch[@]}" __k9s "$marker"
tmux select-window -t "=$SESSION:k9s"
attach
