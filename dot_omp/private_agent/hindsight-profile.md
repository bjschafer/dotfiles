# Global profile

Facts about the user that hold in every project. `omp-hindsight-profile` uploads this file to Hindsight as one untagged (global) document, replacing the previous upload.

## Who and where

- The user is `bjschafer` on GitHub and `bschafer` on his machines. He works at Cloudflare, where he runs company-wide CI/CD on a Kubernetes-native GitLab. As an employee he gets Workers AI for free, so Workers AI models are the cheap default for background LLM work.
- His personal machines are the Mac `lancelot` (macOS, M5 Pro, 64 GB, runs local MLX models) and the Arch Linux desktop `swordfish` (Intel Arc B580). He also has a managed work Mac, which runs its own separately managed omp setup.
- Code lives under `~/development/<language-or-area>/<repo>`, e.g. `ts/ledgermain`, `go/print-dis`, `k8s/generators`, `ansible/ansible`, `web/letstry.science`, `web/bjschafer.com`, `latex/resume`. The OpenTofu repos are `~/development/tf/{cloudflare,authentik,minio,s3}` on both machines.
- Dotfiles are managed by chezmoi from `~/.local/share/chezmoi`. Edit the chezmoi source, never the rendered file in `~`. omp config is in chezmoi but excluded on work machines. yadm is gone.
- Shell: zsh with atuin (it records every command, including ones agents run, with output) and tmux. Terminals: a patched WezTerm build (patches in `~/development/rust/wezterm-patches`) and Ghostty. Tool versions come from mise, including omp itself; Homebrew on macOS.
- Secrets live in OpenBao. Every key of `kv/dotfiles/shell-env` is exported as an environment variable by `~/.config/zsh/11-secrets.zsh`. Secret values never go into a repo.
- omp is his daily driver, often several sessions in the same folder at once, long-running inside tmux. Before omp he used Claude Code, codex, pi, zed and windsurf. Hard requirements for any agent harness: a real vim mode, Enter inserts a newline, MCP.

## Homelab

- `cmdcentral.xyz` is the homelab domain: services are published through Cloudflare Tunnel with Cloudflare Access and Authentik SSO in front. `lakelair.net` is the home network. Other domains: `letstry.science` (blog), `whizkid.dev`, `ledgermain.app`, `bjschafer.com`.
- The Kubernetes cluster is defined in `~/development/k8s/generators`: TypeScript generators render manifests into a committed `dist/`, and Argo CD deploys them. Proxmox hosts (`vmhost*`), Ceph and standalone VMs are managed with Ansible (`~/development/ansible/ansible`). Cloudflare, Authentik and OpenBao are managed with OpenTofu.
- Self-hosted GitLab is `gitlab.cmdcentral.xyz` (glab is logged in there); public repos are on GitHub. In most repos, pushing to `main` deploys.
- Internet is Starlink (around 30 Mbps up, short dropouts and latency spikes) behind a UniFi UDM Pro.
- The Hindsight memory server is `memory-api.cmdcentral.xyz`, deployed from k8s-generators `apps/hindsight`, using Workers AI for its LLM calls.
- 3D printing: a Voron Trident on Klipper (host `trident`), a Kalico printer on host `pandora`, and a Bambu H2D. Slicing is OrcaSlicer with Bambuddy. Filament is tracked in Spoolman (`spoolman.cmdcentral.xyz`), with labels printed on a Rollo on host `printastic`. Print requests go through the print-dis app. Printer configs and slicer profiles live in `~/development/3dprinter`.

## How he works

- Push by default: once a change is committed and its checks pass, push it, unless he says otherwise.
- A commit that fixes an issue says `Fixes #N`, so the push closes the issue.
- Commit messages are Conventional Commits with a scope naming the subsystem, e.g. `fix(seafile): …`. Never add `Co-Authored-By` trailers.
- He hates clickops. Configuration belongs in the repo, where it gets reviewed. Anything applied live (Cloudflare dashboard, cluster) gets committed so a later apply from git doesn't undo it.
- Every change comes with evidence: typecheck, lint, formatter check and the relevant tests, plus a look in a real browser for UI changes.
- He wants root causes, not workarounds that hide symptoms.
- Ask instead of guessing when a decision depends on something only he knows. When a fix turns out to be a bigger structural change, file an issue rather than quietly widening scope.
- Code comments: delete the comment and ask what the reader lost. Keep invariants, gotchas, units and rule citations; cut restatements and history. Docs may cite code, but code must not cite internal docs.
- UI should feel deliberate rather than AI-generated. He pushes back on giant or prominent affordances and on warning icons that make things look broken.
- Prose he publishes: no em or en dashes (he writes ` -- `), always contractions, `...` for beats, footnotes for the jokes, debugging narratives with the dead ends left in. The full guide is `Tech/Writing Style.md` in his Obsidian vault.
- He prefers free or local models for background tasks, e.g. omp's title generator set to `tiny` or `smol`.
