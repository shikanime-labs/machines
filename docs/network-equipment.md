# Network equipment

The devices and links that connect the cluster nodes at home. Speeds were read
on the nodes on 31 December 2026, after new network hardware was installed.

## Devices

| Device | Role | Notes |
| --- | --- | --- |
| SFR box | Router, `192.168.1.1` | Default gateway of every node |
| NETGEAR MS308 | Switch | 8 ports of 2.5 Gbit/s, unmanaged |

An unmanaged switch has no settings and can't do LACP. The nodes with two
network ports therefore share the load themselves, as described below.

Not documented yet: the model of the hardware installed on 31 December 2026,
whether the MS308 is still in use since then, and which node plugs into which
switch. The nishir nodes use 13 switch ports, more than one MS308 has.

## Links of the nishir nodes

| Node | Machine | LAN ports | Port maximum | Link |
| --- | --- | --- | --- | --- |
| ashira | Beelink EQ14 | `enp1s0`, `enp2s0` | 2.5 Gbit/s | 2 × 2.5 Gbit/s |
| manash | Beelink EQ14 | `enp1s0`, `enp2s0` | 2.5 Gbit/s | 2 × 2.5 Gbit/s |
| nalsha | Beelink EQ14 | `enp1s0`, `enp2s0` | 2.5 Gbit/s | 2 × 2.5 Gbit/s |
| kushira | Minisforum MS-S1 Max | `enp97s0`, `enp98s0` | 10 Gbit/s | 2 × 2.5 Gbit/s |
| sashina | Minisforum MS-S1 Max | `enp97s0`, `enp98s0` | 10 Gbit/s | 2 × 2.5 Gbit/s |
| krensha | Minisforum UM880 Plus | `enp2s0` | 2.5 Gbit/s | 2.5 Gbit/s |
| kirvesh | Minisforum UM880 Plus | `enp2s0` | 2.5 Gbit/s | 2.5 Gbit/s |
| tulvash | Minisforum UM880 Plus | `enp2s0` | 2.5 Gbit/s | 2.5 Gbit/s |

- kushira and sashina are limited by the switch ports, which offer 2.5 Gbit/s at
  most.
- krensha, kirvesh and tulvash have a single cable. Unplugging it takes the node
  out of the cluster.
- No node uses Wi-Fi.

The kishar nodes (fushi, minish and nemishi) and nixtar were offline, so their
links are not listed.

## How the nodes use their ports

- **Two ports:** `bond0` joins both in `balance-alb` mode, which needs nothing
  from the switch. One connection still uses one port, so it gets 2.5 Gbit/s at
  most. `bond0` is in the bridge `br0`.
- **One port:** it is directly in `br0`.
- **Address:** `br0` holds the node's fixed address, set in
  `modules/nixos/hosts/<host>/configuration.nix`.
- **Direct link:** a USB4 cable joins kushira and sashina without a switch. It
  shows up as `thunderbolt0`, in the bridge `br1` on `10.66.0.0/29`.

The ports and bonds are set per machine model in `modules/nixos/hardware/`, and
the firewall of `br0` in `modules/nixos/profiles/network.nix`.

## Check a link

These commands need no root access:

```sh
cat /sys/class/net/enp2s0/speed    # in Mbit/s
cat /proc/net/bonding/bond0        # state of both ports
ip -s link show enp2s0             # errors and drops
```

## Before unplugging a cable

A node that loses its link makes Longhorn rebuild its volumes. Move one cable at
a time, and wait until every volume is healthy before the next one:

```sh
kubectl -n longhorn-system get volumes.longhorn.io
```
