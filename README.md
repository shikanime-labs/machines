<!-- markdownlint-disable first-line-heading MD041 -->

![header.png](https://raw.githubusercontent.com/shikanime/shikanime/main/assets/github-header.png)

<!-- markdownlint-enable first-line-heading MD041 -->

# Machines

Shikanime's machine configuration repository for NixOS, nix-darwin, and related
shared home modules.

## What This Repo Contains

This flake is the source of truth for the machines I manage. It wires together:

- host-specific NixOS and nix-darwin configurations
- shared system modules for Linux and Darwin
- shared Home Manager modules
- encrypted secrets with `sops-nix`
- distributed build and deployment helpers
- a `devenv` shell for repository tooling

## Repository Layout

### `flake.nix`

The flake entry point. It imports the module sets and exposes the host
configurations and build outputs.

### `modules/nixos/hosts/` and `modules/darwin/hosts/`

Per-machine entry points.

- `modules/nixos/hosts/<name>/configuration.nix` is the main NixOS host
  definition
- `modules/darwin/hosts/<name>/darwin-configuration.nix` is the nix-darwin host
  definition
- NixOS host definitions import shared user modules from `modules/nixos/users/`
- `modules/nixos/hosts/<name>/facter.json` stores hardware facts for hosts that
  rely on `nixos-facter`

Current hosts:

- `ashira` - NixOS server node
- `manash` - NixOS server node
- `nalsha` - NixOS server node
- `fushi` - NixOS ARM node
- `minish` - NixOS ARM node
- `nemishi` - NixOS ARM node
- `kushira` - NixOS inference node (Minisforum MS-S1 Max, Strix Halo)
- `sashina` - NixOS inference node (Minisforum MS-S1 Max, Strix Halo)
- `krensha` - NixOS inference node (Minisforum UM880 Plus, Radeon 780M)
- `kirvesh` - NixOS inference node (Minisforum UM880 Plus, Radeon 780M)
- `tulvash` - NixOS inference node (Minisforum UM880 Plus, Radeon 780M)
- `nixtar` - NixOS GUI workstation (Razer Blade 17 (2019), Hyprland on Wayland +
  NVIDIA)
- `telsha` - nix-darwin workstation (MacBook with an M4, 2024)

### `modules/`

Shared module layers.

- `modules/nixos/profiles/` contains Linux host profiles
  - `base.nix` - common NixOS defaults, `comin`, Nix access token wiring, GC,
    auto-upgrade, and Home Manager defaults
  - `machine.nix` - machine-level defaults above `base.nix`
  - `server.nix` - server nodes: tailscale join through the sops auth key
  - `wifi.nix` - wireless network configuration
  - `workstation.nix` - workstation-oriented tooling and desktop defaults
  - `graphical.nix` - Wayland graphical sessions: compositor, greeter, and
    screen recording
  - `minimal.nix` - minimal Home Manager defaults
  - `follower.nix` - RKE2 server that joins the leader
  - `leader.nix` - RKE2 servers of nishir and kishar: Canal and Flux secrets
  - `agent.nix` - RKE2 agent that joins the leader
  - `distributed.nix` - remote build machines and distributed build settings
  - `cluster.nix` - what every cluster shares, nixtar included: RKE2, Longhorn,
    monitoring and the Hermes endpoints on Tailscale
  - `rke2.nix` - RKE2 and its kernel settings on every cluster node
  - `control-plane.nix` - what every RKE2 server adds, nixtar included: flags,
    audit policy, Multus, metrics and the Flux charts
  - `longhorn.nix` - what Longhorn needs on the host
  - `network.nix` - the LAN bridge of the server nodes: firewall and IPv6
  - `node.nix` - what every server node adds: comin auto-deploy,
    wifi and remote builds
  - `nishir.nix` - what only nishir has: CoreDNS zones, Flux sync, token file,
    Tailscale Service and metrics label
  - `kishar.nix` - what only kishar has: Flux sync, token file, Tailscale
    Service and metrics label
  - `anshar.nix` - what only anshar has: Flux sync, without decryption, and
    metrics label
  - `monitoring.nix` - metrics and log upload of cluster nodes and workstations
- `modules/nixos/hardware/` contains per-machine hardware modules
- `modules/nixos/users/` contains shared user modules — the `operator-*` agent
  users and the human users — imported by host definitions
- `modules/lib/` contains shared Nix libraries
  - `builders.nix` - remote build machine declarations
  - `fleet.nix` - the host table with per-node capabilities
  - `peers.nix` - the A2A peer dial list, self excluded
  - `monitoring.nix` - wraps the local metrics pipeline
    (node_exporter/vmagent); each cluster profile calls it with its
    cluster label
- `modules/darwin/profiles/` contains macOS host profiles
  - `base.nix`, `workstation.nix`, `distributed.nix`, `minimal.nix`
- `modules/darwin/users/` contains the `shikanimedeva.nix` user module
- `modules/home/` contains shared Home Manager modules
  — `modules/home/ai.nix` carries the hermes-agent service config,
  `modules/home/graphical.nix` the Wayland session stack, alongside shell,
  editor, font, VCS, and workstation settings
  - `identities/` - Git, Jujutsu and glab personas, see `docs/identities.md`
- `modules/flake/` contains flake-parts glue for NixOS, Darwin, and devenv
  - `nixos.nix` and `darwin.nix` wire the host configurations,
    `packages.nix` the package outputs and the virtual machine tests, and
    `devenv.nix` the dev shell

### `docs/`

Canonical in-repo documentation: `a2a-mesh.md`, `automata-vault.md`,
`hermes-agent-build-pins.md`, `identities.md`, `network-equipment.md`, and
`nix-build-dirs.md`. The repository wiki mirrors these pages.

### `pkgs/`

Package derivations for the `packages` flake outputs, including the
hermes-agent build and the OCI images.

### `tests/`

Virtual machine tests of the cluster profiles: the firewall, a two-node cluster,
the host programs of Longhorn, and a nishir agent and server with fake secrets.
They are the packages `cluster-test`, `firewall-test`, `longhorn-test` and
`node-test`, on x86_64 Linux only. They need KVM, and the merge queue runs them.

### `alchemy.run.ts`

[Alchemy](https://alchemy.run) stack for the org's GitHub repositories and
Google Cloud projects, with its state in Cloudflare. It is deployed by hand:

- `pnpm install`
- `sops exec-env secrets/alchemy.enc.yaml 'pnpm alchemy plan --stage prod'`
  previews the changes
- `sops exec-env secrets/alchemy.enc.yaml 'pnpm alchemy deploy --stage prod'`
  applies them

Add `--adopt` on the first run to take over resources that already exist.
`secrets/alchemy.enc.yaml` holds `OPERATOR_PRIVATE_KEY` and one Cachix token per
organization, each for that organization's cache. The stack stores them in the
`trusted` environment of each repository. Only `main`, the merge queue, release
branches and version tags can read them. Pull requests run in `untrusted`, which
holds no secrets. Private repositories of shikanime-x get plain repository
secrets, because GitHub Free has no environments for them.

### `secrets/`

Encrypted secrets managed by `sops-nix`.

- files use the `*.enc.yaml` naming convention
- `alchemy.enc.yaml` - the CI secrets that `alchemy.run.ts` deploys
- `clusters/<cluster>/` - `node.enc.yaml` for every node of the cluster,
  `server.enc.yaml` for its servers only
- `hosts/<host>.enc.yaml` - one machine
- `identities/<name>.enc.yaml` - the personas in `docs/identities.md`
- `shared/` - `machine.enc.yaml` for every machine, `wifi.enc.yaml` for the
  cluster nodes
- `users/<user>/` - `login.enc.yaml` for the password hash, `home.enc.yaml` for
  the secrets of the Home Manager configuration
- decrypted values are generated at evaluation or activation time
- do not commit plaintext secret material

### `wallpapers/`

Desktop wallpapers, one light and one dark SVG per Catppuccin accent.

### `skaffold.yaml`

Repository automation for render/build workflows.

## Host Configuration

### Theming

The desktop is niri with Dux Shell, which draws the bar, launcher,
notifications, quick settings and session lock. The login screen is Dux Greeter
with the same theme. Everything follows Catppuccin, through its Nix modules and
`modules/home/dux-shell.nix`.

`catppuccin.accent` in `modules/nixos/profiles/graphical.nix` picks the accent
and its wallpaper from `wallpapers/`: `red` for Kurumi and `green` for Mobius.
To use your own picture, run `dms ipc call wallpaper set <file>`.

The bar and other settings start from `modules/home/dux-shell.nix` and can then
be changed in the shell's settings window. The next login brings the
repository's settings back.

### Bitwarden biometric unlock

Graphical NixOS hosts wire Bitwarden's fingerprint/PAM unlock and relocate its
SSH agent socket — setup, enrollment, and troubleshooting live in the
repository wiki.

## Flake Outputs

The flake exposes these primary outputs:

- `nixosConfigurations.ashira`
- `nixosConfigurations.manash`
- `nixosConfigurations.nalsha`
- `nixosConfigurations.fushi`
- `nixosConfigurations.minish`
- `nixosConfigurations.nemishi`
- `nixosConfigurations.sashina`
- `nixosConfigurations.kushira`
- `nixosConfigurations.krensha`
- `nixosConfigurations.kirvesh`
- `nixosConfigurations.tulvash`
- `nixosConfigurations.nixtar`
- `darwinConfigurations.telsha`
- `packages.<system>.*` for the corresponding system builds, including the
  `hermes-agent-oci-image` container

The `packages` outputs are mostly convenience build artifacts for CI and local
verification.

## Usage

### Build A Host

```sh
nix build .#nixosConfigurations.manash.config.system.build.toplevel
nix build .#darwinConfigurations.telsha.system
```

For the published package outputs:

```sh
nix build .#packages.x86_64-linux.manash-toplevel
nix build .#packages.aarch64-darwin.telsha
nix build .#packages.x86_64-linux.hermes-agent-oci-image
```

The SD card images of `fushi`, `minish` and `nemishi` are built on demand, on an
`aarch64-linux` machine:

```sh
nix build .#nixosConfigurations.fushi.config.system.build.sdImage
```

### Switch A NixOS Host

```sh
sudo nixos-rebuild switch --flake .#manash
```

Replace `manash` with `ashira`, `nalsha`, `kushira`, `sashina`, `fushi`,
`minish`, `nemishi`, `krensha`, `kirvesh`, `tulvash`, or `nixtar` as needed.

### Switch A Darwin Host

```sh
darwin-rebuild switch --flake .#telsha
```

### Enter The Dev Shell

```sh
nix develop
```

The shell is defined through `devenv` and includes the repository tooling used
for build and workflow tasks.

## Secret Handling

Most hosts consume encrypted data from `secrets/hosts/<host>.enc.yaml`.
Every node of a cluster can decrypt `secrets/clusters/<cluster>/node.enc.yaml`.
Only its servers can decrypt `secrets/clusters/<cluster>/server.enc.yaml`. The
identity keys can decrypt both.

- host configs point `sops.defaultSopsFile` at their matching secret file
- secrets are restarted through systemd unit hooks where required
- some hosts also use `sops.templates.*` to materialize config fragments

## Cluster And Build Topology

The Linux nodes run three RKE2 clusters over Tailscale:

- nishir is the main cluster: `manash` leads, `ashira` and `nalsha` follow,
  and the inference nodes `kushira`, `sashina`, `krensha`, `kirvesh`, and
  `tulvash` join as agents
- kishar is the Raspberry Pi cluster: `nemishi` leads, `fushi` and `minish`
  follow
- anshar is the development cluster: `nixtar` runs it alone, without secrets

`nixtar` is the standalone graphical workstation and `telsha` the Darwin
workstation profile. Several hosts share remote build configuration through
`modules/nixos/profiles/distributed.nix`, which lets local builds offload work
to the other machines.

Every machine and the Hermes image refuse SSH servers they don't know. Host keys
are in `modules/lib/fleet.nix`: add a new machine's or service's key there, and
replace it when its host key changes. For a server outside the fleet, check its
fingerprint once and connect with `ssh -o StrictHostKeyChecking=ask <host>`.

## Related Repos

This repository follows the same general shape as the other Shikanime
configuration repos:

- `shikanime-labs/colemak`
- `shikanime-labs/manifests`
