---
name: fleet-rollout
description: Use when a merge must reach the machines, when watching, pausing or undoing a deployment, or when a host still runs the old version.
version: 0.1.0
author: Automata
license: Apache-2.0
platforms: [linux, macos]
metadata:
  hermes:
    tags: [comin, nixos, rollout, rke2, machines]
    related_skills:
      - machines-change
      - secrets-authoring
---

# Roll Out to the Machines

| Machine | How it gets a merge |
| --- | --- |
| Cluster nodes | comin, by itself, from `release-unstable`, minutes after the checks on `main` passed |
| A node with comin suspended | not until somebody resumes it |
| `nixtar` | the maintainer runs `nixos-rebuild` there |
| `telsha` (Mac) | comin, or the maintainer runs `darwin-rebuild` |

Connect to a node as `commander@<host>.taila659a.ts.net`. If SSH says that the
host key is unknown or changed, stop and report it. Never accept it.

## What runs on a host

```bash
readlink /run/current-system
comin status
systemctl --failed
```

comin follows `release-unstable`, not `main`. When a merge doesn't arrive, look
first whether the `promote` job of its Release run on `main` passed.

`/run/current-system` is the truth. comin can say "failed" while the system was
switched, because one user service failed. It can also say nothing new when the
merge did not change that host. Compare with the store path that `main` builds:

```bash
nix eval --raw --accept-flake-config --no-pure-eval \
  .#nixosConfigurations.<host>.config.system.build.toplevel
```

For `telsha`, evaluate `.#darwinConfigurations.telsha.system` instead.

## A change that is safe everywhere

Merge, then check two different hosts. Done.

## A change that must go node by node

Use this for RKE2, a new kernel, the network, storage, or a unit that restarts
`rke2-server`. A plain kernel setting (`sysctl`) applies live and is safe
everywhere, unless it concerns the network. Ask first. Name the nodes and what
stops on each.

1. Before the merge, run `comin suspend` on every node.

2. Merge.

3. Take one node. Before it changes, check:

   ```bash
   kubectl get nodes
   kubectl get pods -A | grep -vE 'Running|Completed'
   kubectl -n longhorn-system get volumes.longhorn.io | grep -vE 'healthy|detached'
   kubectl -n longhorn-system get backups.longhorn.io | grep -i progress
   free -h
   ```

   All nodes are ready, no volume is rebuilding, no backup runs, and memory is
   free. Otherwise wait.

4. `comin resume` on that node. Wait for the switch.

5. Check the node, its pods, the volumes, and etcd on a server. Then take the
   next one. Never two servers at the same time.

6. When a node fails, stop. Leave the others suspended and report.

Agents first, servers after. Finish the same day: a suspended node gets no
fixes.

## Undo

Revert in Git and let comin deliver it. When a node can't reach Git, go back on
the node itself, after asking: `nixos-rebuild switch --rollback`, with comin
suspended, or it goes forward again.

## Pitfalls

- comin does not retry a failed build until a new commit arrives.
- Static Kubernetes manifests on a server are applied again each time
  `rke2-server` starts. After a restart, check that cluster DNS still answers.
- A rebuild from a flake address can use a copy downloaded within the last
  hour. Add `--refresh`.
- A change in `devlib` or another input reaches no host until this
  repository raises it: `nix flake update <input>`, as its own PR.
- A change of settings only does not restart every service. Check the start
  time: `systemctl show <unit> -p ActiveEnterTimestamp`.
- A new release of RKE2 can bring its own bugs. Read the release notes, and
  leave a day between the first node and the others when nothing presses.

## Verification

Every intended host runs the store path of `main`, `systemctl --failed` shows
nothing new, all nodes are `Ready`, and no node is left suspended by accident.
