---
name: knix-authoring
description: Use when changing modules/nixos/knix, the RKE2 module behind services.knix - an option, an RKE2 setting, the firewall, kernel settings, or the Flux, Longhorn, Multus and CoreDNS addons.
version: 0.1.0
author: Automata
license: Apache-2.0
platforms: [linux, macos]
metadata:
  hermes:
    tags: [nixos, rke2, kubernetes, longhorn, knix]
    related_skills:
      - machines-change
      - fleet-rollout
---

# Change Knix Safely

Knix is a NixOS module that runs RKE2. It configures the control plane and the
network of real clusters, so a mistake here can cut off every node. A merge
reaches every node that follows `main` by itself. Read `machines-change` first,
then follow the steps in order.

## 1. Find the file

| Concern | File |
| --- | --- |
| General options under `services.knix` | `modules/nixos/knix/knix.nix` |
| RKE2 flags, kernel settings, firewall | `modules/nixos/knix/rke2.nix` |
| Pod network | `modules/nixos/knix/canal.nix`, `modules/nixos/knix/multus.nix` |
| Cluster DNS | `modules/nixos/knix/coredns.nix` |
| Flux operator and instance | `modules/nixos/knix/flux.nix` |
| Longhorn and what it needs on the host | `modules/nixos/knix/longhorn.nix` |
| Prometheus resource definitions | `modules/nixos/knix/prometheus.nix` |

One concern per file. A new one gets its own file, plus a line in
`modules/nixos/knix/default.nix`.

Does the change belong here?

- True for any RKE2 cluster: in `modules/nixos/knix`.
- True for one cluster or machine: in its profile or host file, through an
  option.
- An app or anything that Flux can apply: in `manifests`.

## 2. Look before editing

Read the module, and search who sets the option:

```bash
grep -rn "<option>" modules
```

Before you add an option, check that `extraConfig` can't already do it.

## 3. Edit

- When an option name has to change, change its users in the same PR.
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

- **A list replaces the default list.** `extraConfig` values are merged over
  the defaults, but lists are not joined. Repeat the entries you want to keep.
- **Agents get no static manifests, charts or audit policy.** Only servers do.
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
