---
name: hermes-authoring
description: Use when changing Hermes on the machines - models, plugins, profiles, environment, gateway - or when a removed setting is still active on a host.
version: 0.1.0
author: Automata
license: Apache-2.0
platforms: [linux, macos]
metadata:
  hermes:
    tags: [hermes, home-manager, agents, plugins, machines]
    related_skills:
      - module-authoring
      - fleet-rollout
      - secrets-authoring
---

# Hermes on the Machines

| What | Where |
| --- | --- |
| Settings shared by every operator and by the desktop user | `modules/home/ai.nix` |
| The gateway service | `modules/home/gateway.nix`, not `ai.nix` |
| One operator | `modules/nixos/users/operator-<id>.nix` |
| Text of the main agent's role | `modules/lib/hermes.nix` |
| Agent addresses and peers | `modules/lib/fleet.nix`, `modules/lib/peers.nix` |
| Plugins and packages | `pkgs/hermes-agent-*` |
| The Hermes that runs in the cluster | `apps/hermes-agent` in `manifests` |
| Shared config of the workstations | `roles/dotfiles/files` in `dotfiles` |
| Agent profiles and skills | `shikanime-labs/skills` |

Search all four repositories when you rename or remove something.

## Models

Use `shikanime/flash-auto:vision` for the main agent and light profiles, and
`shikanime/pro-auto:vision` for profiles that do hard work. Every `:vision` name
also needs `supports_vision` under `providers.shikanime.models`, or Hermes
describes images instead of showing them. Name a single model only
with a stated reason.

## Add a plugin

1. Check that Hermes does not already offer it.
2. Package it in `pkgs/hermes-agent-plugin-<name>`. Its Python libraries go in
   its own package, not in the shared list.
3. Enable it in `ai.nix`, and add its keys per `secrets-authoring`.
4. Evaluate every host. `docs/hermes-agent-build-pins.md` explains which inputs
   are pinned and why. Do not raise a pin that it lists.

## Remove a setting

Deployment merges the Nix settings into `~/.hermes/config.yaml` and never
deletes a key. A setting removed from Nix therefore stays on each host.

1. Remove it from Nix and roll it out.
2. With the maintainer's yes, save the file on each host, then delete the key
   by hand.
3. Restart the gateway, also with their yes, at a quiet moment.

## Pitfalls

- A change to settings alone may not restart the gateway. Check its start time.
- `~/.hermes/.env` is written anew when Nix sets `environment` or
  `environmentFiles` for that user. Lines added by hand are lost.
- Installed profiles are copies. Changing the source does not change them.
- Set `HERMES_HOME` correctly before any `hermes` command on a host, even one
  that only reads: it also cleans up files.
- The desktop user and the operators do not have the same settings on purpose.

## Verification

Every host evaluates, the running gateway started after the change, and
`~/.hermes/config.yaml` on one host shows the new value.
