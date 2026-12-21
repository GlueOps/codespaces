#!/bin/bash
# gluekube-k9s against stub gluekube-ssh, k9s and kubectl on a private tmux server: the start, Ctrl-C, a failed
# login, a dropped tunnel and Ctrl-C while reconnecting, a busy port, a second cluster refused, re-attaching
# (k9s or the forward closed), session names, running inside tmux, closing the session, and bad flags.
# The stub "forward" is a python3 listener whose command line looks like gluekube-ssh's ssh. No cluster, no network.
set -e -u -o pipefail
TOOL=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../tools" && pwd)/gluekube-k9s.sh
T=$(mktemp -d)
export TMUX_TMPDIR=$T KUBECONFIG=$T/kube/config TMPDIR=$T/tmp LOG=$T/calls.log
unset TMUX TMUX_PANE GLUEKUBE_PORT GLUEKUBE_WAIT_TIMEOUT GLUEKUBE_SSH_ORG
trap 'tmux kill-server 2>/dev/null || true; rm -rf "$T"' EXIT
mkdir -p "$T/bin" "$T/kube" "$T/tmp"

# ---- stubs ----
# gluekube-ssh: logs its args. kubectl writes the kubeconfig, then both subcommands forward until Ctrl-C (exit 0) or
# $T/drop exists (exit 255, a dropped tunnel). $T/fail: login fails (exit 1). $T/connecting: port-forward exits 130,
# as gluekube-ssh does on Ctrl-C before it is forwarding.
cat > "$T/bin/gluekube-ssh" <<'G'
#!/bin/bash
echo "$*" >> "$LOG"
sub=$1; shift; port=6443 kc=~/.kube/config
while [ $# -gt 0 ]; do case "$1" in --kubeconfig) kc=$2; shift ;; --local-port) port=$2; shift ;; esac; shift; done
d=$(dirname "$LOG")
[ -e "$d/fail" ] && { echo "HTTP 401 Unauthorized"; exit 1; }
[ "$sub" = port-forward ] && [ -e "$d/connecting" ] && exit 130
[ "$sub" = kubectl ] && echo "apiVersion: v1" > "$kc"
python3 -c '
import os,socket,sys,signal,time
signal.signal(signal.SIGINT, lambda *a: sys.exit(0))
s=socket.socket(); s.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1); s.bind(("127.0.0.1",int(sys.argv[1]))); s.listen()
print("forwarding", sys.argv[1], flush=True)
while not os.path.exists(sys.argv[2]): time.sleep(0.2)
os.remove(sys.argv[2]); sys.exit(255)' "$port" "$d/drop" -L "$port:localhost:6443" &
c=$!; trap 'kill -INT $c; wait $c; exit 0' INT; wait $c
G
printf '#!/bin/sh\nexit 0\n' > "$T/bin/kubectl"
printf '#!/bin/sh\necho "k9s $*" >> "$LOG"; exec sleep 600\n' > "$T/bin/k9s"
chmod +x "$T/bin/"*
export PATH="$T/bin:$PATH"

# ---- helpers ----
CASES=0 FAILS=0
ok()   { CASES=$((CASES+1)); echo "  ok: $1"; }
bad()  { CASES=$((CASES+1)); FAILS=$((FAILS+1)); echo "  FAIL: $1"; }
check() { local what=$1; shift; if "$@"; then ok "$what"; else bad "$what"; fi; }
# waits up to 10s for a condition
until_() { local _; for _ in $(seq 50); do if eval "$1"; then return 0; fi; sleep 0.2; done; return 1; }
run()  { bash "$TOOL" "$@" </dev/null >"$T/out" 2>&1 || true; }   # attaching fails without a terminal
pane() { tmux capture-pane -p -t "$1" 2>/dev/null; }
listening() { (exec 3<>"/dev/tcp/127.0.0.1/$1") 2>/dev/null; }
fresh() { tmux kill-server 2>/dev/null || true; : > "$LOG"; rm -f "$T/drop" "$T/fail" "$T/connecting" "$KUBECONFIG"; sleep 0.3; }
P=$((20000 + RANDOM % 20000))   # stub ports P..P+20

echo "##### start, then Ctrl-C"
fresh; run -p np -c a.example.com --port "$P"
check "k9s starts once the forward is up" until_ "grep -q '^k9s --kubeconfig $KUBECONFIG' '$LOG'"
check "gluekube-ssh kubectl gets cluster, kubeconfig, profile and port" \
  grep -qx "kubectl a.example.com --kubeconfig $KUBECONFIG --profile np --local-port $P" "$LOG"
check "session gk-a-example-com is marked with its cluster" \
  test "$(tmux show-options -v -t '=gk-a-example-com:' @gluekube-k9s)" = a.example.com
check "detach-on-destroy is off" test "$(tmux show-options -v -t '=gk-a-example-com:' detach-on-destroy)" = off
check "the k9s window has focus" test "$(tmux display -p -t '=gk-a-example-com:' '#{window_name}')" = k9s
tmux send-keys -t '=gk-a-example-com:port-forward' C-c
check "Ctrl-C leaves the status on screen" until_ "pane '=gk-a-example-com:port-forward' | grep -q 'exited with status 0'"
check "Ctrl-C closes the forward" until_ "! listening $P"
tmux send-keys -t '=gk-a-example-com:port-forward' Enter
check "Enter closes the window and removes its state dir" until_ "[ -z \"\$(ls '$TMPDIR')\" ]"

echo "##### failed login"
fresh; touch "$T/fail"; run -p np -c a.example.com --port $((P+1))
check "the k9s window stops waiting at once" until_ "pane '=gk-a-example-com:k9s' | grep -q 'exited (status 1) before the forward was up'"
check "no retry after a failed login" test "$(grep -c . "$LOG")" = 1

echo "##### dropped tunnel, then Ctrl-C while reconnecting"
fresh; run -p np -c a.example.com --port $((P+2))
until_ "grep -q '^k9s' '$LOG'" || true
touch "$T/drop"
check "a dropped tunnel reconnects with port-forward" until_ "grep -qx 'port-forward a.example.com --profile np --local-port $((P+2))' '$LOG'"
check "k9s keeps running (started once)" test "$(grep -c '^k9s' "$LOG")" = 1
until_ "listening $((P+2))" || true
touch "$T/connecting" "$T/drop"
check "exit 130 while connecting ends the loop" until_ "pane '=gk-a-example-com:port-forward' | grep -q 'exited with status 130'"
check "no reconnect after 130" test "$(grep -c '^port-forward' "$LOG")" = 2

echo "##### busy port"
fresh; python3 -c 'import socket,sys,time; s=socket.socket(); s.bind(("127.0.0.1",int(sys.argv[1]))); s.listen(); time.sleep(30)' $((P+3)) & busy=$!
until_ "listening $((P+3))" || true
run -p np -c a.example.com --port $((P+3))
check "refused with an ss hint" grep -q "127.0.0.1:$((P+3)) is already in use (see: ss -ltnp" "$T/out"
check "no session created" bash -c "! tmux has-session -t '=gk-a-example-com' 2>/dev/null"
kill "$busy"; wait "$busy" 2>/dev/null || true

echo "##### a second cluster is refused"
fresh; run -p np -c a.example.com --port $((P+4)); until_ "grep -q '^k9s' '$LOG'" || true
run -p np -c b.example.com --port $((P+5))
check "refused, naming the open session" grep -q "session 'gk-a-example-com' is already open for a.example.com" "$T/out"
check "no session for b" bash -c "! tmux has-session -t '=gk-b-example-com' 2>/dev/null"

echo "##### re-attach"
run -p np -c a.example.com -s other.name --port $((P+4))
check "the same cluster under another -s re-uses its session" bash -c "! tmux has-session -t '=other-name' 2>/dev/null"
tmux kill-window -t '=gk-a-example-com:k9s'; : > "$LOG"
run -p np -c a.example.com --port $((P+4))
check "k9s is brought back after it was quit" until_ "grep -q '^k9s' '$LOG'"
check "the forward is left as it is" bash -c "! grep -q '^kubectl' '$LOG'"
tmux kill-window -t '=gk-a-example-com:port-forward'; until_ "! listening $((P+4))" || true; : > "$LOG"
run -p np -c a.example.com --port $((P+4))
check "a closed forward starts the session again" until_ "grep -q '^kubectl a.example.com' '$LOG' && grep -q '^k9s' '$LOG'"
until_ "listening $((P+4))" || true
tmux send-keys -t '=gk-a-example-com:port-forward' C-c
until_ "pane '=gk-a-example-com:port-forward' | grep -q 'Press Enter'" || true; : > "$LOG"
run -p np -c a.example.com --port $((P+4))
check "a forward stopped with Ctrl-C (window still open) starts the session again" \
  until_ "grep -q '^kubectl a.example.com' '$LOG' && listening $((P+4))"
fresh; tmux new-session -d -s work 'sleep 600'
run -p np -c a.example.com -s work --port $((P+9))
check "-s naming someone else's session is refused" grep -q "session 'work' exists and isn't a gluekube-k9s session" "$T/out"
check "and that session is left alone" test "$(tmux list-windows -t '=work:' -F '#{pane_current_command}')" = sleep

echo "##### session names and running inside tmux"
fresh; run -p np -c a.example.com -s 'my.se:ss' --port $((P+6))
check "'.' and ':' become '-'" until_ "tmux list-windows -t '=my-se-ss:' -F '#{window_name}' | grep -qx k9s"
fresh; tmux new-session -d -s outer -n gk-c-example-com 'sleep 600'
TMUX="$(tmux display -p -t outer '#{socket_path},#{pid},0')" run -p np -c c.example.com --port $((P+7))
check "a window named like the session doesn't capture it" \
  until_ "[ \"\$(tmux list-windows -t '=gk-c-example-com:' -F '#{window_name}' | tr '\n' ' ')\" = 'port-forward k9s ' ]"

echo "##### closing the session"
fresh; run -p np -c a.example.com --port $((P+8)); until_ "listening $((P+8))" || true
tmux kill-session -t '=gk-a-example-com'
check "kill-session closes the forward" until_ "! listening $((P+8))"
if until_ "[ -z \"\$(ls '$TMPDIR')\" ]"; then ok "and leaves no state dir"; else bad "and leaves no state dir"; ls -la "$TMPDIR"/* >&2; fi

echo "##### flags"
fresh
bash "$TOOL" -p np -c a.example.com --port abc >"$T/out" 2>&1 || true; check "--port abc refused" grep -q 'must be a number' "$T/out"
bash "$TOOL" -p np -c a.example.com --timeout 0 >"$T/out" 2>&1 || true; check "--timeout 0 refused" grep -q 'more than 0' "$T/out"
bash "$TOOL" -c a.example.com >"$T/out" 2>&1 || true; check "--profile required" grep -q 'profile is required' "$T/out"
GLUEKUBE_PORT=7000 bash "$TOOL" --help >"$T/out" 2>&1; check "--help shows the port in effect" grep -q 'now: 7000' "$T/out"

echo; echo "$(basename "$0"): $CASES assertions, FAILS=$FAILS"; [ "$FAILS" -eq 0 ]
