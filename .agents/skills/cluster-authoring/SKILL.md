---
name: cluster-authoring
description: Use when changing RKE2 on the cluster nodes - a flag, the audit policy, the cluster firewall, kernel settings, or the Flux, Longhorn, Canal, Multus and CoreDNS setup.
version: 0.1.0
author: Automata
license: Apache-2.0
platforms: [linux, macos]
metadata:
  hermes:
    tags: [nixos, rke2, kubernetes, longhorn, flux]
    related_skills:
      - machines-change
      - module-authoring
      - fleet-rollout
---

# Change RKE2 on the Nodes Safely

These profiles run RKE2 with the NixOS options `services.rke2`. They configure
the control plane and the network of real clusters, so a mistake can cut off
every node. A merge reaches every node that follows `main` by itself. Read
`machines-change` first, then follow the steps in order.

## 1. Find the file

All in `modules/nixos/profiles/`.

| Concern | File |
| --- | --- |
| RKE2 and kernel settings on every node | `rke2.nix` |
| The LAN bridge `br0`: firewall, IPv6 | `network.nix` |
| RKE2 servers: flags, audit policy, Multus, metrics | `control-plane.nix` |
| Flux operator and instance charts | `flux.nix` |
| What Longhorn needs on the host | `longhorn.nix` |
| The disks a server offers to Longhorn | `longhorn-disks.nix` |
| Pod network (Canal) | `leader.nix`, and `anshar.nix` for `nixtar` |
| Cluster DNS, Flux values and sync | `nishir.nix`, `kishar.nix`, `anshar.nix` |

An app or anything that Flux can apply goes in the `manifests` repository.

## 2. Look before editing

Read the module, and search who sets the option:

```bash
grep -rn "<option>" modules
```

Use an option of `services.rke2` when there is one, and `extraFlags` for the
rest. Do not add options of our own.

## 3. Edit

- Scripts with real logic are Rust, inline, with `pkgs.writers.writeRustBin`
  and its defaults.
- Never lower a NixOS default, such as `vm.max_map_count`. Compare first.
- Kubernetes data in Nix goes through `pkgs.formats` or `builtins.toJSON`,
  never through hand-written YAML text.

## 4. Check

```bash
nix fmt
nix flake check --accept-flake-config --no-pure-eval
```

On x86_64 Linux, the check also runs the virtual machine tests in `tests/`:
`firewall`, `cluster` and `longhorn`. They need KVM. Without it, let GitHub run
them. Extend them when you add a port, a kernel setting or a service.

Evaluate at least one server and one agent, as in `machines-change`.

For a refactor, the `drvPath` must be the same as on `main`. An import
moved to another place can change the order of firewall rules. For a
script or a service, also run it in one of the test machines when you can. Say
when you could not.

## 5. Say what it affects

Write in the PR what restarts on a node, and whether nodes must go one by one.

## 6. Ask first

- Merge a PR.
- A new RKE2 release or channel, or the etcd settings.
- Pod or service address ranges. They can't change on a running cluster.
- A firewall rule that opens a port.
- Turning an addon off.

## 7. Finish

A change that must go node by node needs its plan before the merge: see
`fleet-rollout`. Then write down what you learned, in this file.

## Pitfalls

- **Chart values and manifests do not merge.** Two files that set
  `values.instance` or `content` for the same name lose one of the two, without
  an error. Write each of them whole, in one file.
- **The order of flags matters to systemd.** A new order restarts RKE2, even
  when the flags are the same.
- **Agents get no static manifests, charts or audit policy.** Only servers do.
  `nishir.nix` reaches agents too, so it checks the role first.
- **Everything that enters through `br0` is accepted**, so a port list for `br0`
  does nothing.
- **Outgoing IPv6 to global addresses is rejected** on the cluster interface,
  except for DNS and neighbour discovery. A new exception goes before the
  reject rule. Programs that try IPv6 first look slow because of this rule.
- **Rules in `extraCommands` need their removal in `extraStopCommands`**, or
  they stay active after the firewall stops.
- **Ports 30000 to 32767 are kept for NodePorts.**
- **RKE2 applies its manifests folder again at each start of `rke2-server`.** A
  change made by hand in the cluster to one of these objects is lost then.
- **Removing a manifest from Nix does not delete the object** in the cluster.
- **Longhorn runs programs of the host.** A path it uses must exist on the
  node, in the place it looks for it.
- **Chart versions come with a hash.** Change both.

## Verification

`nix fmt` changes nothing more, the check passes, and one server and one agent
evaluate.
