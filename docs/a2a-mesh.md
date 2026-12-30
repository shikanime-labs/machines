# A2A mesh

How the fleet's `hermes-agent` A2A listeners find, authenticate and reach
each other. As built on `main` at `4ee50390`.

## Shape

Every host reads one peer table, `hosts` in `modules/lib/fleet.nix`. Each
entry has a `role`:

- `hub`: automata
- `worker`: the cluster peers
- `workstation`: ishtar, nixtar and telsha

`modules/lib/peers.nix` turns the table into each host's dial list, trust
list and tokens. The operator modules `modules/nixos/users/operator-*.nix`
and `modules/darwin/users/shikanimedeva.nix` apply them, and
`modules/home/ai.nix` holds the settings that all agents share. The launchd
serve shim for telsha is in `modules/darwin/profiles/workstation.nix`.

Cluster peers and telsha publish their local `:9900` through Tailscale
serve, so peers dial them at `https://<host>.taila659a.ts.net:9900`. The hub
is the exception: it is dialed at `https://a2a.automata.i.shikanime.studio`,
an ingress route owned by `manifests`. automata is not a machine: it is the
pod that `manifests` runs from `apps/hermes-agent`. It works in its own
container and asks a cluster peer whenever a task needs a machine.

## Directional boundary

`a2aTargets` derives the peers a node dials from its role and always
excludes the node itself (`withoutSelf`). `hubTrust` adds the workstations
to the peers the hub accepts:

| node | dials | accepts from |
| --- | --- | --- |
| cluster peer | other cluster peers, the hub | the same list |
| hub | every cluster peer | cluster peers, every workstation |
| workstation | other workstations, the hub | the same list |

The hub never dials a workstation and no workstation dials a cluster
peer. #1810 made the workstation set a full mesh.

## Enforcement

Two independent layers gate every call:

1. Tailnet ACL. Port `9900` opens only along the paths the tailnet
   policy grants (`shikanime-labs/tailnet`, `policy.hujson`):
   workstations and admins to members and `tag:automata`, plus
   `tag:automata` to itself. A `tag:machine` deny on
   `tag:workstation:9900` backstops the boundary at the network.

2. Application. Each node renders two lists into the sops template
   `hermes-agent-a2a-env`: `A2A_PEER_TOKENS` holds the token of every
   other host in the table, and `A2A_TRUSTED_PEERS` only the names from
   `a2aTargets` and `hubTrust`.

   - outbound: `a2a_agents.<peer>.auth` is `bearer` and carries the
     node's own `A2A_OWN_TOKEN`
   - inbound: the receiver maps that token to a peer name through
     `A2A_PEER_TOKENS`; no token is `401`, a name outside
     `A2A_TRUSTED_PEERS` is `403`

Every peer token is a symmetric secret `hermes-agent-a2a-token-<name>` in
`secrets/shared/machine.enc.yaml`. A new node joins with an entry and a role in
`fleet.nix`, and with its token and its `hermes-agent-api-server-key-<name>` in
that file. Every peer declares both, so they must exist before the entry is
merged.
