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
- `modules/nixos/hosts/<name>/users/<user>/home-configuration.nix` contains
  host-specific Home Manager config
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
- `automata` - KubeVirt containerdisk (NixOS qcow2 wrapped as an OCI image)
- `telsha` - nix-darwin host

### `modules/`

Shared module layers.

- `modules/nixos/` contains Linux host profiles
  - `base.nix` - common NixOS defaults, `comin`, Nix access token wiring, GC,
    auto-upgrade, and Home Manager defaults
  - `workstation.nix` - workstation-oriented tooling and desktop defaults
  - `follower.nix` - server defaults shared by cluster nodes
  - `distributed.nix` - remote build machines and distributed build settings
  - `cluster.nix` - shared cluster-node substrate: tailscale, wifi, comin
    auto-deploy, bridge firewalling
  - `monitoring.nix` (lib) - wraps the local metrics pipeline
    (node_exporter/vmagent/vlagent); each cluster profile calls it with its
    cluster label
  - `nishir.nix` - nishir cluster node profile on top of `cluster.nix`: knix
    server wiring (coredns, canal, multus, manifests), distributed builds, the
    forgejo runner, the hermes serve exposure, and the builder/nishir users
  - `kishar.nix` - kishar cluster node profile on top of `cluster.nix`: comin
    auto-deploy, tailscale, monitoring labelled `kishar`, the nishir admin
    user, the rke2 agent token from `kishar.enc.yaml`, distributed builds, the
    forgejo runner, and the builder user — the fushi/minish/nemishi profile
  - `ai.nix` - hermes-agent service, computer-use wiring; the `cua-driver`
    binary (AT-SPI/D-Bus) is installed fleet-wide via `flake/nixos.nix` so
    hermes-agent's `computer-use` extra can drive computer automation
- `modules/darwin/` contains macOS host profiles
  - `base.nix`, `workstation.nix`, `distributed.nix`
- `modules/home/` contains shared Home Manager modules
  - shell, editor, font, VCS, and workstation-specific settings
  - `identities/` - Git and Jujutsu personas, see `docs/identities.md`
- `modules/flake/` contains flake-parts glue for NixOS, Darwin, and devenv

### Theming

Noctalia (the Wayland shell/bar) is configured entirely through Nix — there is
no repo-owned theme schema or UI component to edit. The theme is set per user in
`modules/nixos/hosts/<host>/users/<user>/home-configuration.nix` under
`programs.noctalia.settings`:

- `theme.mode` — the auto-mode flag. `"auto"` follows the day/night schedule;
  set it to `"dark"` or `"light"` to disable auto and pin a fixed theme.
- `location.auto_locate` — when `true` (current nixtar setting), the schedule is
  derived from runtime IP geolocation. For a fixed-location, offline setup use
  `location.latitude`/`longitude` instead, or `location.custom_schedule` with
  explicit `sunrise`/`sunset` times.

Plugins (e.g. `noctalia/translator`, the launcher `/tr` provider) are enabled
under the same `programs.noctalia.settings.plugins.enabled` attrset — setup
lives in the repository wiki.

### Bitwarden biometric unlock

Graphical NixOS hosts wire Bitwarden's fingerprint/PAM unlock and relocate its
SSH agent socket — setup, enrollment, and troubleshooting live in the
repository wiki.

### `secrets/`

Encrypted secrets managed by `sops-nix`.

- files use the `*.enc.yaml` naming convention
- `secrets/identities/` holds the persona secrets
- decrypted values are generated at evaluation or activation time
- do not commit plaintext secret material

### `skaffold.yaml`

Repository automation for render/build workflows.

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
- `packages.<system>.*` for the corresponding system builds, including `automata`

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
nix build .#packages.x86_64-linux.manash
nix build .#packages.aarch64-darwin.telsha
nix build .#packages.x86_64-linux.automata
```

### Switch A NixOS Host

```sh
sudo nixos-rebuild switch --flake .#manash
```

Replace `manash` with `ashira`, `nalsha`, `fushi`, `minish`, `nemishi`,
`krensha`, `kirvesh`, `tulvash`, or `nixtar` as needed.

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

Most hosts consume encrypted data from `secrets/<host>.enc.yaml`.

- host configs point `sops.defaultSopsFile` at their matching secret file
- secrets are restarted through systemd unit hooks where required
- some hosts also use `sops.templates.*` to materialize config fragments

## Cluster And Build Topology

The Linux server nodes are split between cluster-oriented machines and general
workstation-style machines:

- `ashira`, `manash`, and `nalsha` are x86_64 Linux nodes with Tailscale,
  distributed build settings, and cluster runner duties
- `fushi`, `minish`, and `nemishi` are ARM Linux nodes with the same shared
  cluster profile shape
- `nixtar` is a bare-metal GUI workstation (Hyprland on Wayland + NVIDIA)
- `telsha` is the Darwin workstation profile

Several hosts share remote build configuration through
`modules/nixos/profiles/distributed.nix`, which lets local builds offload work
to the other machines.

## Related Repos

This repository follows the same general shape as the other Shikanime
configuration repos:

- `shikanime-labs/colemak`
- `shikanime-labs/manifests`
- `shikanime-labs/knix`
