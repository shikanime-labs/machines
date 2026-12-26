# A2A mesh

How the fleet's `hermes-agent` A2A listeners find, authenticate and reach
each other. As built on `main` at `08b4685f`.

## Shape

Two modules share one peer table:

- `modules/nixos/profiles/ai.nix` for the NixOS nodes: the eight cluster
  peers (`clusterPeers`), nixtar and the hub automata
- `modules/home/ai.nix` for the darwin workstation telsha, with the
  launchd serve shim in `modules/darwin/profiles/workstation.nix`

`workstationPeers` lists automata, nixtar, telsha and ishtar;
`hubPeers` names automata as the hub. Cluster peers and telsha publish
their local `:9900` through Tailscale serve, so peers dial them at
`https://<host>.taila659a.ts.net:9900`. The hub is the exception: it is
dialed at `https://a2a.automata.i.shikanime.studio`, an ingress route
owned by `manifests`. automata is not a machine: it is the pod that
`manifests` runs from `apps/hermes-agent`. It works in its own container and
asks a cluster peer whenever a task needs a machine.

## Directional boundary

Each node derives the peers it dials from the table and always excludes
itself (`mkSelfExcludedPeers`):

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

2. Application. Each node renders `A2A_TRUSTED_PEERS` and
   `A2A_PEER_TOKENS` from the same lists into the sops template
   `hermes-agent-a2a-env`:

   - outbound: `a2a_agents.<peer>.auth` is `bearer` and carries the
     node's own `A2A_OWN_TOKEN`
   - inbound: the receiver maps that token to a peer name through
     `A2A_PEER_TOKENS`; no token is `401`, a name outside
     `A2A_TRUSTED_PEERS` is `403`

Every peer token is a symmetric secret `hermes-agent-a2a-token-<name>`
in `secrets/machine.enc.yaml`: a new node joins by entering the peer
lists and having its token shipped to every peer.
