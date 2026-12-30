---
name: module-authoring
description: Use when writing or editing Nix here - a module, profile, host, user, package or flake helper - or when adding a new machine.
version: 0.1.0
author: Automata
license: Apache-2.0
platforms: [linux, macos]
metadata:
  hermes:
    tags: [nix, nixos, home-manager, modules, machines]
    related_skills:
      - knix-authoring
      - machines-change
      - secrets-authoring
---

# Nix Modules in This Repo

## Where a setting goes

| It concerns | File |
| --- | --- |
| Every machine | `modules/nixos/profiles/base.nix` or `machine.nix` |
| Every cluster, `nixtar`'s included | `modules/nixos/profiles/cluster.nix` |
| Kubernetes on the nodes, for any RKE2 cluster | `modules/nixos/knix/`, see `knix-authoring` |
| Every server node, so not `nixtar` | `modules/nixos/profiles/node.nix` |
| Servers only (control plane) | `modules/nixos/profiles/leader.nix` |
| Agents only | `modules/nixos/profiles/agent.nix` |
| One cluster | `modules/nixos/profiles/{nishir,kishar,anshar}.nix` |
| Every laptop or desktop | `modules/nixos/profiles/workstation.nix`, `graphical.nix` |
| A kind of hardware | `modules/nixos/hardware/<model>.nix` |
| One machine only | `modules/nixos/hosts/<host>/configuration.nix` |
| A user's programs | `modules/home/<topic>.nix` |
| One account | `modules/nixos/users/<user>.nix` |
| A Git, Jujutsu or glab persona | `modules/home/identities/<name>.nix` |
| The Mac | `modules/darwin/...`, the same layout |
| A function used by several modules | `modules/lib/<topic>.nix` |
| A package | `pkgs/<name>/default.nix` |

Put a setting in the most shared file where one value fits all. A setting on
one host that others need too is a mistake, even if you roll it out node by
node.

## Roles in a cluster

- Leader: an RKE2 server that starts the cluster. No token and no server
  address.
- Follower: an RKE2 server that joins. It imports `leader.nix` and sets both.
- Agent: an RKE2 agent. It sets both.
- The server address is in the host file. Node addresses are the LAN ones, not
  the Tailscale ones.

## Style

`nix fmt` sorts keys and settles most of this. The rest is on you:

- `imports` first, then sorted keys. No blank line inside a set.
- One child: write a path, `programs.git.enable = true;`. Two or more: write a
  set.
- No `mkDefault` and no `mkForce`. When two files disagree, move the setting
  to where it belongs.
- No aliases for single values. Use `config.networking.hostName` where you need
  it.
- Write settings as Nix values, inline, in the module that uses them. Do not
  build a file with `runCommand`, and do not share a long static block through
  `modules/lib`.
- Prefer an existing NixOS or Home Manager option over a file or a script.
- Keep a tool's default. Delete a setting that repeats it.
- A script with real logic is Rust, inline, with
  `pkgs.writers.writeRustBin "<name>" { } ''...''`. In that text, write `'''`
  for two quotes and `''${` for `${`. A one-line wrapper stays shell.
- Add no comments, and leave the ones that are there. The reason goes in the
  commit message.

## Libraries and flake helpers

- A file in `modules/lib` returns a set of functions. Load it with
  `pkgs.callPackage ../../lib/<name>.nix { }`, never with `import`. Do not pass
  `pkgs` or `system`: `callPackage` gives them.
- Helpers in `modules/flake` are `mkXxxModules = system: [ ... ]` and return a
  list. comin comes last. `darwin.nix` mirrors `nixos.nix`.
- Name an intermediate build in a `let`. Do not nest calls in a list.

## Users

- A user file is a system module that sets `home-manager.users.<name>`. Inside
  it, `config` is the user's configuration. Read host settings through
  `osConfig`.
- `commander` is the only administrator account on the nodes. The operator
  accounts run agents and are not administrators.
- Turn vendor telemetry off for each tool with that tool's own setting. Do not
  set the general `DO_NOT_TRACK`: it breaks some tools.
- Importing a persona turns it on; it has no `enable` option. Read
  `docs/identities.md` before you edit one.

## Add a machine

Do these in one PR, except the secrets, which need the machine's key first:

1. `modules/nixos/hosts/<host>/configuration.nix`, and `facter.json` from
   `nixos-facter` on the machine.
2. `modules/flake/nixos.nix`: the configuration, next to one of the same
   hardware. `modules/flake/packages.nix`: its `<host>-toplevel`, so that CI
   builds it.
3. `modules/lib/fleet.nix`: name, role, type and SSH host public key. Build
   machines, known SSH hosts and agent peers all come from there.
4. `modules/flake/devenv.nix`: its age key, and the rules of the files it
   reads. See `secrets-authoring`.
5. For a cluster node: every list of node addresses. Find them with
   `grep -rn "<address of a sibling node>" modules`.

Get the host key from the machine itself or from the maintainer, never from a
first SSH connection. Every machine refuses a server whose key is not in
`fleet.nix`, so replace the key there when a machine is reinstalled.

## Pitfalls

- **The same option in two modules fails** unless it is a list or a set. Move
  it to the more shared file. For one that Knix sets, change `modules/nixos/knix`.
- **Desktops are the hosts that import `graphical.nix`.** Labels in `fleet.nix`
  install nothing.
- **A program for Linux only can't go in a file that the Mac imports.**

## Verification

`nix fmt` changes nothing more, and every host that imports the file evaluates.
