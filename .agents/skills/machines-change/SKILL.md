---
name: machines-change
description: Use when starting any change in this repo, before editing. Gives the steps, the checks, what to ask first, and which skill to load.
version: 0.1.0
author: Automata
license: Apache-2.0
platforms: [linux, macos]
metadata:
  hermes:
    tags: [nixos, nix-darwin, workflow, safety, machines]
    related_skills:
      - module-authoring
      - secrets-authoring
      - fleet-rollout
      - hermes-authoring
---

# Change This Repo Safely

A merge to `main` reaches the cluster nodes by itself: comin on each node pulls
it, builds it and switches to it. There is no other approval step. Follow the
steps in order. Stop where a step says stop.

## 1. Find the skill or the file

| The task | Load |
| --- | --- |
| Write or edit any `.nix` file, a host or a user | `module-authoring` |
| Add, change or share a secret | `secrets-authoring` |
| Deploy, watch, pause or undo a deployment | `fleet-rollout` |
| Change Hermes, its plugins, models or profiles | `hermes-authoring` |
| Kubernetes on the nodes, as an option | the `knix` repository |
| An app that runs in the cluster | the `manifests` repository |

## 2. Look before editing

```bash
git fetch origin && git checkout -b <branch> origin/main
grep -rn "<option or name>" modules pkgs
```

Read the file, the files it imports, and the same setting on the other hosts.
Find which hosts a file reaches with `grep -rln "/<file>.nix" modules`. When
the result is another profile, search for that one too, until only hosts are
left. The hosts that import `nishir.nix` or `kishar.nix` are that cluster's
nodes.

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
- On x86_64 Linux, `nix flake check` also starts `tests/node.nix`: a nishir
  agent and server in virtual machines, with fake secrets. It needs KVM.
  Without it, let GitHub run the test. Add a service there when you add one to
  every node.
- The merge queue builds the NixOS hosts. Nothing builds the Mac, `telsha`:
  evaluate `.#darwinConfigurations.telsha.system.drvPath` yourself, and say in
  the PR that it was not built.

## 5. Say what it affects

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

## Pitfalls

- **An input can set the same option.** `knix` sets kernel, firewall and RKE2
  options, and Nix then says "defined multiple times". Do not use `mkForce`.
  Change the value in `knix`, then raise the input here. When it must differ
  for one cluster only, ask: `knix` needs an option for it.
- **Memory reservations have three owners.** One Kubernetes control plane part,
  such as the API server, is RKE2's `control-plane-resource-requests` in
  `services.knix.extraConfig`. `kube-reserved` is for the kubelet and the
  container runtime, and `system-reserved` for the rest of the host. The first
  restarts `rke2-server`, so it goes to one server at a time.
- **`nix eval --raw` prints strings only.** Use `--json` for a list or a set.
- **A local check is not a deployment.** Never write that something is live
  before you read it on the host.

## Verification

`nix fmt` changes nothing more, every reached host evaluates, and the PR says
what restarts where.
