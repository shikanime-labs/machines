# Machines

Shikanime's machine configuration for NixOS, nix-darwin, and shared Home Manager
modules. Source of truth for every host Shikanime manages — see README for the
full directory layout.

**Language:** Nix **License:** Apache-2.0

## Skills

Procedures live in `.agents/skills/<name>/SKILL.md`. Before any change, read
`.agents/skills/machines-change/SKILL.md`. It says which other skill to read, what
to check, and what to ask first. Open the files yourself when your tool does
not list them.

The last word of a name says what the skill is for: `change` is the start of
every change, `authoring` writes or edits something, `migration` moves it,
`rollout` delivers it, and `recovery` repairs it.

Workflows that are the same in every repository, such as commits, pull requests
and reviews, live in `shikanime-labs/skills`. A lesson about this repository
goes into the matching skill here, in the same pull request.

## Stack

- Nix flakes (`nixos-unstable`) — system configuration
- flake-parts + devlib — flake composition
- sops-nix — encrypted secrets (`secrets/**/*.enc.yaml`)
- devenv — repository dev shell
- treefmt-nix — formatting (`nix fmt`)
- Nix style: dotted assignment (`a.b.c = v;`) for a single leaf under a shared
  parent key; a record literal (`a = { b = …; c = …; };`) once two or more keys
  share that parent, with keys sorted. Run `nix fmt` before committing.
- comin — declarative remote deployment

## Common Commands

- Dev shell: `nix develop` (or let direnv auto-load via `.envrc`)
- Format: `nix fmt`
- Check: `nix flake check --accept-flake-config --no-pure-eval`
- Build host:
  `nix build .#nixosConfigurations.<host>.config.system.build.toplevel`
- Switch: `sudo nixos-rebuild switch --flake .#<host>` /
  `darwin-rebuild switch --flake .#telsha`

## Secrets

- Never commit plaintext. Edit encrypted files with
  `sops secrets/hosts/<host>.enc.yaml`.
- Hosts point `sops.defaultSopsFile` at their own secret file; there is no
  repo-owned secret schema to edit.

## VCS & Commit Style

- Git, with one branch and one pull request per change. `main` takes signed
  commits through the merge queue.
- Bot PRs: the reviewer takes the lead — the bot author never acts on
  review comments, so apply the verdict at review time (approve and arm clean PRs,
  fix or close broken ones) instead of commenting and waiting.
- One logical change per commit/PR.

## Gotchas

- `nix flake check` needs `--accept-flake-config --no-pure-eval` (CI uses
  these); pure eval fails on the comin / Nix access-token wiring.
- ARM (`aarch64-linux`) and x86_64 hosts share profiles but differ in the flake
  `systems` list — keep both in mind when touching
  `modules/nixos/profiles/distributed.nix`.
- Every host vmagent scrape of a localhost exporter must relabel
  `instance` to `config.networking.hostName` (plus a `cluster` label):
  `127.0.0.1` targets otherwise merge every host into one series and per-host
  rates are garbage. The node-exporter and comin jobs are the pattern.
- Host rosters are fleet-driven since #2081: `modules/lib/fleet.nix`
  feeds build machines, SSH known hosts and the A2A peer set; the literal
  lists under `modules/*/profiles/distributed.nix` and
  `modules/home/workstation.nix` are gone, so greping those files for a
  host name misses it — check `fleet.nix` first.
