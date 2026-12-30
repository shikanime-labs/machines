---
name: machine-change
description: Use when starting any change in this repo, before editing. Gives the steps, the checks, what to ask first, and which skill to load.
version: 0.1.0
author: Automata
license: Apache-2.0
platforms: [linux, macos]
metadata:
  hermes:
    tags: [nixos, nix-darwin, workflow, safety, machines]
    related_skills:
      - nix-module-authoring
      - machine-secrets
      - fleet-rollout
      - hermes-settings
---

# Change This Repo Safely

A merge to `main` reaches the cluster nodes by itself: comin on each node pulls
it, builds it and switches to it. There is no other approval step. Follow the
steps in order. Stop where a step says stop.

## 1. Load the skill for the job

| The task | Load |
| --- | --- |
| Write or edit any `.nix` file, a host or a user | `nix-module-authoring` |
| Add, change or share a secret | `machine-secrets` |
| Deploy, watch, pause or undo a deployment | `fleet-rollout` |
| Change Hermes, its plugins, models or profiles | `hermes-settings` |
| Kubernetes on the nodes, as an option | the `knix` repository |
| An app that runs in the cluster | the `manifests` repository |

## 2. Find where the setting belongs

```bash
git fetch origin && git checkout -b <branch> origin/main
grep -rn "<option or name>" modules pkgs
```

Read the file, the files it imports, and the same setting on the other hosts.
Host lists are not in the host files: check `modules/lib/fleet.nix`.

## 3. Edit

One subject per PR. No comment that explains the code: the reason goes in the
commit message.

## 4. Check

```bash
nix fmt
git status --short
nix eval --raw --accept-flake-config --no-pure-eval \
  .#nixosConfigurations.<host>.config.system.build.toplevel.drvPath
```

- New files must be known to Git first: `git add -N <file>`. A flake does not
  see them otherwise.
- Evaluate every host that the file reaches. A shared profile reaches all of
  them.
- For a refactor, compare the `drvPath` with the one on `main`. It must be the
  same on every host.
- For a real change, build it when you can, or look at what changes:
  `nix store diff-closures <old> <new>`.
- The merge queue builds the NixOS hosts. Nothing builds the Mac, `telsha`:
  evaluate `.#darwinConfigurations.telsha.system.drvPath` yourself, and say in
  the PR that it was not built.

## 5. Say what restarts

Write in the PR which services restart and on which hosts. A change to RKE2,
the kernel, the network or Tailscale can cut a node off. Those go to one node
at a time: see `fleet-rollout`.

## 6. Ask first

Do not do any of these without a clear yes from the maintainer in this task:

- Merge a PR.
- Restart a node, RKE2, Tailscale, SSH or a Hermes gateway.
- Change who can log in, SSH keys, the firewall, or the recipients of a secret.
- Update RKE2, the kernel or `nixpkgs`.
- Suspend or resume comin on a node.
- Delete data on a host.
- Rebuild `nixtar` or `telsha`: these are the maintainer's own computers.

## 7. Finish

After the merge, check the hosts per `fleet-rollout`. Report what you checked
and what you could not. Then write down what you learned: a rule for this
repository goes into the matching skill here.

## Verification

`nix fmt` changes nothing more, every reached host evaluates, and the PR says
what restarts where.
