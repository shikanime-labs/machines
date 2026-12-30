# Reset or Restore the Control Plane

For RKE2 with its own etcd, after two of three servers are gone, or when the
cluster state is wrong.

This follows the [RKE2 documentation](https://docs.rke2.io/datastore/backup_restore).
Read that page for the version in use first, and trust it over this one. The
maintainer runs the commands: they need root, and there is no way back.

## Know what comes back

A snapshot holds the Kubernetes objects of that moment: what ran, the secrets in
the cluster, and Longhorn's records of its volumes. It holds no data of volumes
or databases. What Flux applies comes back from Git anyway, so when the disks
are gone too, a new cluster (`disaster-recovery` in `manifests`) is often
better than an old state.

Snapshots are made twice a day on each server and copied outside. Only a few are
kept, so an old one may not exist: copy the one you need away first.

## Before

1. Suspend comin on all nodes: `comin suspend`.

2. On each server that still has its disk, copy the state away. The snapshots
   are inside the folder that a later step deletes:

   ```bash
   systemctl stop rke2-server
   cp -a /var/lib/rancher/rke2/server/db /root/rke2-db-$(date +%F)
   cp -a /var/lib/rancher/rke2/server/token /root/rke2-token-$(date +%F)
   ls -l /root/rke2-db-*/snapshots
   ```

3. Choose one server to start from. Take the one that made the snapshot.

4. Have the cluster's token. A snapshot can only be opened with the token of the
   cluster that made it. Never show it: use a file or a variable.

## Use the same flags as the service

NixOS gives RKE2 its settings as flags of the service, not in a file. A bare
`rke2 server` therefore runs with other settings. Start from the real command:

```bash
systemctl cat rke2-server | grep -A40 ExecStart
```

Take it as it is, with these changes, for the two commands below:

- add the `--cluster-reset` flags
- remove `--server`, if it is there: RKE2 refuses a reset with it
- replace `--etcd-s3` and `--etcd-s3-config-secret` with `--etcd-s3=false`. The
  settings in a Secret can't be read during a restore

## Lost quorum

The state on the server that is left is good. Nothing goes back in time.

1. With `rke2-server` stopped, run the command with `--cluster-reset`. Wait for
   the message that the membership has been reset.
2. Start the service: `systemctl start rke2-server`.
3. Check: `kubectl get nodes`. Then add the others, one at a time.

## Restore a snapshot

1. Stop `rke2-server` on all servers.
2. On the chosen one, run the command with `--cluster-reset` and
   `--cluster-reset-restore-path=/root/rke2-db-<date>/snapshots/<file>`. On a new
   machine, add the old token with `--token`, read from its file.
3. Start the service, and check nodes and pods.
4. Before the apps go on, check Longhorn: its records are older than the disks.
   Load `longhorn-recovery` in `manifests`, and delete nothing that looks
   unknown.

A snapshot that exists only outside has to be downloaded to the server first.
Give the file to `--cluster-reset-restore-path` in the same way.

## Add the other servers

One at a time. Its state must be saved as above.

1. `rm -rf /var/lib/rancher/rke2/server/db`
2. `systemctl start rke2-server`
3. Wait until it is `Ready` and a member of etcd. Then take the next.

The first server has no address to join. When another one was the starting point,
move that part to it first: `node-recovery`, Replace a node, step 1.

## Afterwards

- Delete the nodes that no longer exist from the list of nodes.
- See that Flux is `Ready`, and that it brings the cluster forward to Git.
- Check that cluster DNS answers.
- Resume comin on one node, look at it, then resume the rest.
- Wait for the next snapshot, then delete the copies in `/root`. They hold the
  secrets of the cluster.
