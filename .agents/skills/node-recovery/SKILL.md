---
name: node-recovery
description: Use when a machine of a cluster is lost, must be reinstalled or replaced, or when the RKE2 control plane has lost its quorum or its data.
version: 0.1.0
author: Automata
license: Apache-2.0
platforms: [linux, macos]
metadata:
  hermes:
    tags: [rke2, etcd, nixos, recovery, continuity, machines]
    related_skills:
      - fleet-rollout
      - machines-change
      - secrets-authoring
---

# Recover a Node or the Control Plane

The targets and the order for everything above the machines are on
<https://docs.shikanime.studio/infrastructure/continuity>. For the data and the
apps, go to `disaster-recovery` in the `manifests` repository.

Looking is always allowed. Every other step here needs a clear yes, and most
need the maintainer at the keyboard, because they need root.

## Choose the way

```bash
kubectl get nodes -o wide
```

| What you see | Do |
| --- | --- |
| One node is `NotReady` and the machine still starts | find out why. Reboot once. Do not delete the node |
| An agent is gone for good | Replace a node |
| One server is gone for good, two answer | Replace a node, one at a time |
| Two servers are down, their disks are fine | start one of them. Quorum comes back by itself |
| Two servers are gone for good | `references/etcd-restore.md`, Lost quorum |
| All servers are gone, or the state is wrong | `references/etcd-restore.md`, Restore a snapshot |

While the API does not answer, pods on the nodes keep running. That leaves time
to choose well. Do not restart the agents meanwhile.

## Before a node goes

1. Count the copies of its volumes. A volume with its only copy there must be
   copied away, or restored later from its backup:

   ```bash
   kubectl -n longhorn-system get replicas.longhorn.io -o wide | grep <node>
   ```

2. Look at the databases with an instance there. The other one must be primary
   and healthy.

3. Tell the maintainer what stops, and what has its last copy there.

## Replace a node

1. Is it the first server, the host that imports `leader.nix` without
   `follower.nix`? Then stop here. It has no `serverAddr`, so a fresh install of
   it starts a new and empty cluster. First give that part to a server that
   still runs: swap the profiles, and point every `serverAddr` at it. Merge that
   and check the nodes before you go on.

2. Remove the dead one, after asking: `kubectl delete node <node>`. For a server
   this also takes it out of etcd. A server of the same name can't join before.

3. Install the machine from its host folder. For new hardware, make a new report
   with `nixos-facter`, and check disks, interface names and addresses.

4. A new installation has a new SSH host key, and so a new age key. Until the
   secrets know it, nothing that needs one starts:

   - `secrets-authoring`, Add a reader, for each file of that host and its
     cluster. Remove the old key in the same change
   - the host's public key in the list of known hosts

   When the old host key was saved and is safe, put it back instead, and skip
   this step.

5. Let it join, and check: the node is `Ready`, `comin status` shows
   `release-unstable`, and its disks are in Longhorn.

6. A database instance whose volume was on the old node stays `Pending`. Delete
   its pod and its claim, after checking the other instance, and the operator
   makes a new copy.

7. Wait for all volumes to be healthy before you touch another node.

## Pitfalls

- **`kubectl delete node` is not a repair.** It drops the node's Longhorn
  membership. Use it only for a machine that never comes back as it was.
- **Two servers of three are not safer than one.** With two, losing either one
  stops the control plane. Replace the third the same day.
- **After power came back everywhere,** let the servers start first, then the
  agents. Check volumes before you restart an app.
- **comin goes on deploying during a recovery.** Suspend it on the nodes that you
  work on, and resume it afterwards.
- **An old key that leaked stays readable in Git history.** Replacing the
  recipients is not enough: replace the values too.

## Verification

All nodes are `Ready`, three servers are members of etcd, every volume is
healthy, no node is left suspended, and a new snapshot of the cluster state
arrives at its next time.
