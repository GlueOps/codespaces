# codespaces

## Description: 

This repo contains all the environmental tools/dependencies to deploy the entire glueops platform. Tools include but are not limited to: terraform, helm, kubectl, devbox/nix, etc. We primarily use this repository in all of our codespaces as well as github actions. Ref: https://github.com/GlueOps/glueops/blob/%F0%9F%9A%80%F0%9F%92%8E%F0%9F%99%8C%F0%9F%9A%80/.devcontainer/devcontainer.json#L5

## DevBox

Since we have devbox installed any packages/tools that aren't installed (e.g. python) can easily be fetched from https://www.nixhub.io/

Here is a quick getting started with devbox: https://jetify.com/docs/devbox/quickstart/#create-a-development-environment

```bash
devbox init
devbox add python@3.10
devbox shell
python --version
```

## The codespace VM: boot, recovery and `dev`

A codespace VM runs one container, `codespace`, and keeps it running by itself. Nobody has to log in after a reboot,
a crash or an out-of-memory kill.

- **The container** restarts itself (`--restart unless-stopped`). Its main process is the editor:
  `code serve-web` on `127.0.0.1:8000` when the Slack bot wrote a connection token, otherwise a VS Code tunnel
  (`code tunnel`) that you log in to with a GitHub device code.
- **`codespace-ensure`** (`codespace-ensure.service`, at boot and every minute from `codespace-ensure.timer`) starts
  the container if it's stopped, and creates it from the image tag in `/etc/glueops/codespace-tag` if it's missing.
  A container you stop with `docker stop` is started again within a minute.
- **`codespace-tunnel@<id>`** are the sish reverse tunnels, one ssh connection each, for the browser editor (`editor`)
  and the two browser shells below (`shell`, `vm`). They come from one unit template and one script, and reconnect the
  same way whenever they drop. Each runs only while its token is there (`cde_token` for the editor, `shell_token` for
  the shells) and the regional endpoint that cloud-init writes to `/etc/glueops/tunnel_endpoint`; `dev status` says
  which is missing. `codespace-ensure` starts them before it touches Docker, so the VM shell comes up even when the
  container doesn't.
- **`codespace-ttyd@shell`** and **`codespace-ttyd@vm`** serve the two browser shells on `127.0.0.1:7682` and `:7681`,
  each alongside its tunnel.
- Home (`/home/vscode`) and `/nix` are named volumes (`codespace-home`, `codespace-nix`), so a recreated container
  keeps your dotfiles, logins and devbox packages. The image build fills them, so a new codespace starts quickly;
  after `dev reset` the first start copies them again and takes a few minutes. `/workspaces/glueops` is on the VM's
  disk. None of this survives deleting the VM: commit and push.
- The OpenBao CLI (`bao`) is installed both on the VM and in the container.

When the editor process restarts (after an OOM kill, for example), the browser tab says it can't reconnect: reload the
page. Terminals and anything else running inside the container are gone after a restart.

Run `dev` (as any user) to check on it:

```
dev          repair if needed, show status, open the `dev` tmux session (window `logs`, window `shell`)
dev status   status only; exit 0 if healthy, 1 if not
dev logs     follow the codespace's logs (the `logs` window runs this; Ctrl-C there is harmless)
dev reset    delete the container AND its home and /nix volumes, then create it again
```

`dev status` shows the device code when a VS Code tunnel is waiting for its first login (it's also in
`docker logs codespace`). After that first login the tunnel reconnects by itself. Low-level logs:
`sudo journalctl -u 'codespace-*'`. The secrets in `/etc/glueops/codespace.env` are passed to
the container as environment variables, so they show in `docker inspect`, as before.

### Browser shells

Every codespace, with or without the browser editor, has two shells in the browser; `dev status` prints their URLs:

| | Where it runs | URL | Use it for |
|---|---|---|---|
| **Codespace shell** | inside the codespace container: your tools and logins, like the editor's terminal | `https://shell-<hostname>.<endpoint>` | everyday work without opening the editor |
| **VM shell** | on the VM itself, as `vscode` with sudo | `https://vm-<hostname>.<endpoint>` | when the container or editor is broken: `dev status`, `dev reset`, `docker logs codespace` |

Open them from the links in your Slack message: sign in with Google, and the link itself carries the shell password
(user `vscode`). If the browser asks for a password on your first click, cancel and click the link again. Both shells
use the same password, which is also in `/etc/glueops/shell_token`, readable from the VM shell.

- A shell ends when its page disconnects (closing the tab, a tunnel reconnect, the 12-hour Google sign-in expiring), and
  so does anything you started in it. Run `tmux` for anything that should keep running; each shell has its own tmux,
  and the codespace shell's ends when the container restarts. If the page keeps saying it's reconnecting, reload it to
  sign in again.
- When the container isn't running, the codespace shell says why, waits, and connects by itself once it's back.
- The shells need their sish tunnels, so they don't help when the tunnels themselves are down. Use SSH over Tailscale
  for that.
- To turn one off: `sudo systemctl disable --now codespace-tunnel@shell` (or `@vm`); that stops its ttyd too, and
  `codespace-ensure` leaves a disabled tunnel alone.

The VM's side of the contract with the Slack bot, which writes these files through cloud-init (`root`, mode 0644):

| File | Turns on | Format |
|---|---|---|
| `/etc/glueops/tunnel_endpoint` | every tunnel | the regional sish host, e.g. `<region>.tunnels.cde.glueopshosted.com` |
| `/etc/glueops/cde_token` | the browser editor (serve-web) and `codespace-tunnel@editor` | the editor's connection token, `?tkn=` in its URL |
| `/etc/glueops/shell_token` | both shells: `codespace-tunnel@{shell,vm}` and `codespace-ttyd@{shell,vm}` | 32-128 letters and digits; the shell password, user `vscode` |

The editor is at `https://<hostname>.<endpoint>`. The VM never prints the shell password; only the Slack bot's links
carry it (`https://vscode:<password>@shell-<hostname>.<endpoint>/`). In a tunnel's journal, "remote port forwarding failed" means sish refused its
name, e.g. because something else holds it.

### VM metrics

Once a minute the VM sends its own numbers to a metrics endpoint with
[GlueOps/host-metrics](https://github.com/GlueOps/host-metrics): CPU, memory, disk, filesystem, network, pressure and
OOM kills, TCP, socket and connection-tracking counters, and clock sync. They go as job `cde-vm`, under the VM's name,
with its region and the tag of the image it was created from (labels `region` and `image_tag`). With them go the
kernel and OS version and the names of its local disks, their mount points and its network interfaces. It sends
nothing from inside the container: no process names, command lines, container names or file contents.

- The image has host-metrics' pinned binaries and the `host-metrics` command (`developer-setup.sh` runs its
  `fetch`), but nothing set up: no endpoint, no units.
- The Slack bot's cloud-init sets it up as its last step, with the endpoint and tenant it holds:
  `host-metrics install --url ... --tenant ... --instance <vm> --job cde-vm --label region=... --label image_tag=...`.
  That writes `/etc/glueops/host-metrics.env` and starts `host-metrics-node-exporter` (on `127.0.0.1:9109`) and
  `host-metrics-otelcol`. Without it nothing leaves the VM.

`dev status` has a `vm metrics` line. It is information only, from local state: whether host-metrics is set up and
both units run, not whether the endpoint accepts the pushes, and it never makes the codespace unhealthy. For more:
`sudo host-metrics status` (it also asks the endpoint) and `journalctl -u host-metrics-otelcol -u
host-metrics-node-exporter`. To turn it off on one VM: `sudo host-metrics uninstall`.

A VM created from an image without host-metrics doesn't report. A VM from a new image whose Slack bot didn't set it up
(created between the two rollouts) can be fixed by hand, with the endpoint and tenant from the platform team:

```bash
sudo /usr/local/bin/host-metrics install --url https://<endpoint>/v1/metrics --tenant <tenant> --instance <vm> \
    --job cde-vm --label region=<region> --label image_tag=<image tag>
```

## CDE bootstrap: `cde-init` / `CDE_SETUP_SCRIPT`

When `codespace-ensure` creates or starts the container, it runs a one-time bootstrap (`cde-boot`) driven by the `CDE_SETUP_SCRIPT` environment variable (supplied by the Slack bot via `/etc/glueops/codespace.env`). The value selects what runs:

- **unset / empty** (the default — the Slack bot leaves it commented out) — runs **`cde-init`**: authenticates GitHub from `GITHUB_TOKEN` (non-interactive; runs `gh auth setup-git` so `git`/private-repo clones work, and sets your git identity), clones `GLUEOPS_CDE_CLONE_REPO` into `/workspaces/glueops/<repo>` (public repos need no token), and seeds `gluekube-ssh` (AutoGlue) `prod`/`nonprod` profiles from `GLUEKUBE_SSH_AUTOGLUE_{PROD,NONPROD}_{URL,TOKEN}` — a profile is seeded only when **both** its URL and token are set.
- **a command** — e.g. `curl setup.example.com | zsh` runs instead of `cde-init`.
- **`base64:<encoded>`** — a base64-encoded script, for complex/multi-line setup (`<your script> | base64 -w0`). A decode failure is refused (never runs a partial script).
- **`true`** (or any no-op) — skip setup entirely.

Every step is best-effort and non-fatal; unconfigured inputs are skipped. It runs once per home volume: the sentinel `~/.cde-init-done` lives in home, so a recreated container doesn't run it again. The sentinel is written **only when setup exits 0**, so a hard failure (or a bad `base64:` value) is tried again the next time `codespace-ensure` creates or starts the container, rather than silently marked done; output is captured to `~/.cde-init.log`. Set `CDE_INIT_FORCE=1`, or just run `cde-init` / `cde-boot` again, to re-run. The tools live in `.devcontainer/tools/` (`cde-init.sh`, `cde-boot.sh`) and are installed to `/usr/local/bin` by the image build.

Because the default GitHub auth is token-based, running `yolo` afterward is a smooth no-op (it detects the existing auth and skips the interactive browser login).

## OpenTofu mirror

New codespaces fetch OpenTofu providers and GitHub-hosted modules through the
[tofu-cache](https://github.com/GlueOps/tofu-cache) mirror on `repo.gpkg.io`, so `tofu init` keeps working when
GitHub is slow or down.

- `~/.tofurc` points `registry.opentofu.org` and `registry.terraform.io` provider installs at the mirror. Installs stay
  signed, and lock files are unchanged.
- `tofu` (and `terraform`) is a small wrapper (`.devcontainer/tools/tofu.sh`, real binary in `/usr/local/libexec/tofu`).
  On `init` and `get` it sends that command's `https://github.com/` module clones through the mirror; your own `git`
  is never rewritten.
- There is no fallback: while the mirror is down, `tofu init` fails.
- The mirror is public-only: a private GitHub module over HTTPS fails through it.
- **To turn it off, delete `~/.tofurc`.** The wrapper then does nothing.
- Only new home volumes get `~/.tofurc`. In an existing codespace, copy
  `.devcontainer/misc-configs/tofurc` to `~/.tofurc` to opt in.
- A `tofu` installed with devbox or nix comes first on `PATH` and skips the wrapper: providers still use `~/.tofurc`,
  but modules go direct.

## `captain-utils`: upgrading a cluster

`captain-utils menu` is the menu an operator drives a cluster upgrade from, run at the captain repo root. It is the
[GlueOps/captain-utils](https://github.com/GlueOps/captain-utils) binary: the Dockerfile installs the release pinned
in `VERSION_CAPTAIN_UTILS` (checked against the release's `checksums.txt`) as `captain-utils` (the old `captain_utils` name is gone: use the hyphen). With no arguments it prints the help;
`captain-utils menu` opens the menu (`captain-utils --help` lists the commands). The usage, the `crds` flow and its safety contract, exit codes and the `-o json` output for
scripts are documented in that repo's README. Run `crds` before ArgoCD.

To ship a new version, bump `VERSION_CAPTAIN_UTILS` in `.devcontainer/Dockerfile`. Its tests run in that repo; this
repo has none for it. `hack/test.sh` runs the suites of the tools that live here, including the VM suite
`hack/test-codespace-vm.sh` with `CODESPACE_VM_TEST_DOCKER=1`, which needs docker and the network.

### AutoGlue SSH and kubeconfig: `gluekube-ssh`

[GlueOps/gluekube-ssh](https://github.com/GlueOps/gluekube-ssh) binary, installed like captain-utils: the Dockerfile
pins the release in `VERSION_GLUEKUBE_SSH` (checked against `checksums.txt`) as `gluekube-ssh` (the old `gluekube_ssh` name is gone: use
the hyphen). `gluekube-ssh menu` opens the menu. The old flags still work
(`gluekube-ssh --profile nonprod --cluster <fqdn> --kubectl`), as do the profiles in `~/.config/autoglue-ssh/config.json`
that `cde-init` seeds. Commands, `-o json` output and exit codes are in that repo's README. Its tests run there.

Behaviour changes from the bash tool: usage errors exit 2, your own ssh-agent is no longer wiped, a busy local port is
freed only after a confirmation (or `--yes`), and the profile file is written with mode 0600.

#### k9s on a GlueKube cluster: `gluekube-k9s`

```
gluekube-k9s --profile nonprod --cluster nonprod.foobar.onglueops.com   # --help lists the flags
```

Opens a tmux session named `gk-` plus the cluster with dots as dashes (`gk-nonprod-foobar-onglueops-com`; `-s` sets
another) with two windows: `port-forward` runs `gluekube-ssh kubectl <cluster>` (fresh kubeconfig plus the
localhost:6443 forward) and `k9s` (focused) starts k9s once the API answers through it. Any question gluekube-ssh asks
shows in the `port-forward` window. A dropped tunnel is reconnected with `gluekube-ssh port-forward` (up to 10 tries in
a row); Ctrl+C there stops the forward and leaves its status on screen. Closing the session closes the forward and
moves you to your other tmux session, if you have one, instead of leaving tmux.

Running it again for the same cluster attaches to its session, with the flags it was started with (new ones are
ignored), and brings back the window you closed: k9s, or the whole session if the forward was closed.

One cluster per codespace: the kubeconfig (`$KUBECONFIG`, else `~/.kube/config`) is replaced with the cluster's, so a
session for another cluster is refused until you close the first one. It also refuses a local port that's already taken
(`--port` picks another; `GLUEKUBE_PORT` and `GLUEKUBE_WAIT_TIMEOUT` set the defaults). The script is
`.devcontainer/tools/gluekube-k9s.sh`; `hack/test-gluekube-k9s.sh` runs its tests (stub gluekube-ssh, k9s and kubectl on
a private tmux server; needs tmux and python3).

### Before an app chart bump: `app_chart_preflight`

App chart bumps are done by hand, one captain at a time, by editing an ApplicationSet's chart `targetRevision` in
`manifests/manifest.yaml`. Before that edit, run the preflight:

```
captain-utils menu → app_chart_preflight  # asks for the target, then "all" or one ApplicationSet
app-chart-preflight --target 0.18.0       # the same, directly; --help lists the flags
```

It renders every tenant Application at the target through this cluster's Argo CD, so no tenant repository is read,
and prints per ApplicationSet `ok`, `diff`, `error` or `unknown`. For each app that changes it prints the old and new
`command`/`args` items, the tenant's values files and the pod-template diff. Bump only the sets reported `ok`; the
command exits 0 only then. It is read-only: it uses your kube context, writes nothing to the cluster and sends
nothing.

It is one bash script, `.devcontainer/tools/app-chart-preflight.sh`, installed like the other tools. It starts one
`argocd admin dashboard` on 127.0.0.1 for the run, with Argo CD's API on loopback only and your kube credentials, and
renders each app twice against it, at its current chart revision and at the target, a few apps at a time
(`--concurrency`, default 4). Both renders name their revision, so hook resources such as a PreSync Job are compared
too (without one, Argo CD returns its cached state, which leaves hooks out). The
exit code is 0 for safe to bump, 1 for a diff or error and 2 for no verdict. Tests: `hack/test-app-chart-preflight.sh`
(stubbed kubectl and argocd, offline).

## VM metrics: node exporter → OpenTelemetry Collector

Every CDE VM built from this image carries [`prometheus-node-exporter`](https://packages.debian.org/trixie/prometheus-node-exporter)
(Debian package, loopback-only on `127.0.0.1:9100`) and the [OpenTelemetry Collector](https://github.com/open-telemetry/opentelemetry-collector-releases)
(`otelcol-contrib`), which scrapes it, reads per-container stats from the Docker socket, and ships everything as
OTLP/HTTP. Steady-state cost is ~22 MB for the exporter and ~190 MB / well under 1% of a core for the collector.

**The image ships it inert.** `otelcol-contrib.service` has `ConditionPathExists=/etc/glueops/otel.env` and starts
only when that file exists; a VM without it — anything created before the Slack bot wrote one, or a hand-made VM —
leaves the unit inactive, not failed. Nothing per-VM is baked in: the endpoint and the VM's identity both come from
the file, which is written by [slackbot-developer-workspaces](https://github.com/GlueOps/slackbot-developer-workspaces)
through cloud-init, the same way it writes `cde_token` and `tunnel_endpoint`.

`/etc/glueops/otel.env` is a systemd `EnvironmentFile` (root-only is fine — PID 1 reads it) and must contain:

```
OTEL_EXPORTER_OTLP_ENDPOINT=https://otel-http-cde.observability.glueopshosted.com
OTEL_RESOURCE_ATTRIBUTES=cloud.region=<region>,host.type=<instance type>,host.image.name=<image tag>,deployment.environment.name=<prod|nonprod>,glueops.cde.owner=<email>
```

The endpoint is the base URL (`/v1/metrics` is appended by the exporter). `host.name` is not needed — the collector
takes it from the hostname, which cloud-init sets to the server name — and it doubles as `service.instance.id`, so
node-exporter dashboards that key on `instance` see the VM name. Values in `OTEL_RESOURCE_ATTRIBUTES` may not
contain `,` or `=`. To turn reporting off on one VM, delete the file and `systemctl stop otelcol-contrib`; to point
one elsewhere, edit it and `systemctl restart otelcol-contrib`.

Files live in `vm/`: `observability.sh` (the Packer step), `otelcol/config.yaml`, `otelcol/glueops.conf` (the
drop-in), `node-exporter/prometheus-node-exporter.default`. `hack/test-vm.sh` runs the offline checks and validates
the config against the pinned collector when one is available (CI downloads it); the installer's own smoke test in
the Packer build VM proves the units start, both receivers produce data, and the gate holds without the file.
Debugging on a VM: `systemctl status otelcol-contrib`, `journalctl -u otelcol-contrib`, and the collector's own
metrics at `curl 127.0.0.1:8888/metrics` (`otelcol_exporter_send_failed_metric_points` is the one to look at
when nothing arrives).

# Releasing:
- Please stick to semver standards when dropping a new tag.
- Once you publish a release a new image will be built and uploaded to GHCR.io: https://github.com/GlueOps/codespaces/pkgs/container/codespaces
- Please tag the release as a `pre-release` this will prevent it from being pulled by production users whie it's still building. Once the AWS/QMEU/etc. pipelines have finished, and after you have tested the `pre-release` go ahead and update the release to `latest release`. [Here is a quick video on promoting from pre-release to the latest release](https://github.com/user-attachments/assets/e94b4b34-9aa7-4440-a3d7-8c49cf32f2ea)



**Note:** Due to the connection between the packer workflows and the Docker build/publish workflow, it's not possible to cut a release from any branch other than `main`. Some limitations in GitHub prevent the actions checkout step in the packer workflows from accurately determining the parent commit SHA, which defaults to `main`. Therefore, if you're testing changes outside of the Dockerfile, this method may not provide accurate results. One potential solution is to combine all the workflows, but this would result in a runtime of an hour or more.


## The slim image

Every release also publishes `ghcr.io/glueops/codespaces:<tag>-slim` (~180 MB to pull instead of ~2.7 GB). It holds only what
[GlueOps/github-actions-captain-upgrade](https://github.com/GlueOps/github-actions-captain-upgrade) needs: `captain-utils`,
`gluekube-ssh`, `kubectl`, `helm`, `yq`, an ssh client and the AWS CLI (for its planned EKS support). It isn't a codespace. The tools are copied from that release's
full image, so a version bump in `.devcontainer/Dockerfile` reaches both; `.devcontainer/Dockerfile.slim` lists them.

The `slim` job of the publish workflow builds it once the full image is pushed. If only that job fails, use "Re-run failed
jobs". If `Dockerfile.slim` itself is broken, fix it and release a patch. Test it with
`hack/test-slim-image.sh ghcr.io/glueops/codespaces:latest codespaces:slim-test`.


# QA / Testing:

To test a `pre-release` you will first to do the following:
1) Make sure a nonprod/stage provisioner API functioning is working and has a node for you to test with.
2) In the nonprod slack channel for the developer workspaces (e.g. `#testing-developer-workspaces`) run `!vm` and you should see the `pre-release` tag.
3) Select the `pre-release` tag. The VM starts the codespace from that tag by itself; log in and run `dev` to see it.
4) To try a different image tag on that VM: `export ENVIRONMENT=nonprod`, then `dev reset` and pick the tag. This deletes the container and its home and `/nix` volumes.
5) Before promoting the `pre-release`, run `hack/vm-recovery-test.sh root@<vm>` (it also checks VM metrics: that the image has `host-metrics` and, when the VM has `/etc/glueops/host-metrics.env`, that both its units run and node_exporter answers on 127.0.0.1:9109; the nonprod Slack bot must already be the build that runs `host-metrics install`, with `VM_METRICS_*` set, so those lines read `ok`, not `skip`; also run `sudo host-metrics status` once on the VM, which asks the endpoint) against a nonprod VM created this way (one with a token and one without, both with the browser shells; on the one without, finish the device login first: the code is in `dev status`): it kills the editor, each sish tunnel and the container, restarts docker and tailscaled, and reboots, and checks the codespace comes back each time and the reboot keeps the VM's SSH host keys. Run it on a libvirt or Proxmox VM: they attach the cloud-init seed only at first boot, so only there does a reboot show whether cloud-init re-initialises the VM. Also check the first boot: the URL from Slack should work a few minutes after the VM is created, without logging in.


# Local Dev / Running packer locally:

It's best to just reference the github workflows under `.github/workflows` the packer workflows for each respective cloud start with `packer-*`. For each respective cloud you will notice env variables are being passed into a github action step. To do this locally, you will need to create credentials for the respective cloud and then `export` the applicable environment variables before running the `packer build` command. The qemu build compresses the image with zstd, so it needs `qemu-img` 5.1 or newer (as does anything that reads the image). Its build VM defaults to 12 GB of RAM and 4 vCPUs (`-var vm_memory=... -var vm_cpus=...` to change; CI uses 24 GB / 8).

### Break Glass Setup

If you are having issues spinning up a VM using our automation, just create a VM/Server with a provider of your choice and run these commands:

```bash
# Optional, export GLUEOPS_CODESPACES_CONTAINER_TAG if you want to specify a specific version. Otherwise the latest release will be grabbed/pulled. Note: if the latest release was just published then it may not be available for download yet and the bootstrap may fail
# export GLUEOPS_CODESPACES_CONTAINER_TAG=v0.129.0 #update tag to latest version found here: https://github.com/GlueOps/codespaces/releases
curl -sL setup.glueops.dev | bash
sudo tailscale up --ssh
sudo reboot   # the codespace starts on boot; or run `dev` to start it now
```

_Note:_ as of April 2025 we have been using Debian 12 as our base Operating System. It's possible Debian 13 or newer work but we haven't tested it yet.

