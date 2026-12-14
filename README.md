# Ubuntu DevOps & CLI Setup Scripts

Consistent, idempotent `install` / `uninstall` Bash scripts for Ubuntu (tested syntax on Ubuntu 26.04 LTS, `x86_64` / `arm64`).

Each tool script defaults to `install` when called with no arguments, accepts `install` or `uninstall`, logs its output, and escalates with `sudo -E` when system-level changes are required (`agy.sh` runs per-user without `sudo`).

## Available Scripts

| Script | Tool | Install Source |
| :--- | :--- | :--- |
| `Jenkins.sh` | Jenkins LTS + Java 21 | Official Jenkins Debian repo |
| `agy.sh` | Antigravity CLI | `antigravity.google/cli/install.sh` (per-user `~/.local/bin`) |
| `aws-cli.sh` | AWS CLI v2 | Official AWS CLI v2 zip (`awscli.amazonaws.com`) |
| `docker.sh` | Docker Engine, CLI, containerd, Buildx | Official Docker APT repo (`download.docker.com`) |
| `docker-compose.sh` | Docker Compose v2 (`docker-compose-plugin`) | Official Docker APT repo (`download.docker.com`) |
| `jenkins-docker.sh` | Docker access for `jenkins` user | Adds/removes `jenkins` in `docker` group & restarts Jenkins |
| `eksctl.sh` | Amazon EKS CLI (`eksctl`) | Official GitHub release + SHA-256 verification |
| `helm.sh` | Helm v3 | Official `get-helm-3` installer |
| `kubectl.sh` | Kubernetes CLI (`kubectl`) | Official `dl.k8s.io` stable release + SHA-256 verification |
| `kind.sh` | Kubernetes in Docker (`kind`) | Official `kind.sigs.k8s.io/dl/latest` release |
| `uvx.sh` | `uv` and `uvx` | Official Astral installer (`/usr/local/bin`) |
| `npm.sh` | Node.js LTS + `npm` | Official NodeSource LTS APT repo |
| `manage-tools.sh` | Master orchestrator | Runs all or selected scripts in dependency order |

## Quick Usage

Make all scripts executable once:

```bash
chmod +x *.sh lib/*.sh
```

Install or uninstall a single tool:

```bash
./aws-cli.sh install      # or simply ./aws-cli.sh
./aws-cli.sh uninstall
```

Install or uninstall all tools in dependency order:

```bash
./manage-tools.sh install
./manage-tools.sh uninstall
```

Install or uninstall a subset of tools:

```bash
./manage-tools.sh install docker docker-compose jenkins-docker kind kubectl
./manage-tools.sh uninstall kind kubectl
```
