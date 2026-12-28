# Hermes-agent build pins and local overrides

`hermes-agent` and `cua` are third-party inputs the fleet builds from source.
Both occasionally break against nixpkgs, and the fleet fixes them with local
pins and `overrideAttrs` instead of forks, so a bump back to upstream is a
one-line change once upstream recovers.

## Why hermes-agent is pinned

`hermes-agent`'s Python stack patches `patchelf` through a `fetchpatch`
written against post-0.18 master (`patchelf 59acc3d9`, NixOS/patchelf#672).
The `patchelf` attribute nixpkgs ships is still 0.15.2, where the patch
context does not exist: 4 of 6 hunks fail, the `patchelf` build fails, and
every host toplevel that depends on the stack fails with it.

The fix (PR #1866) pins the `hermes-agent` flake input to the last upstream
revision before that broken `patchelf` overlay. The live pin lives in
`flake.lock`; the negated `allowedVersions` rules in `.github/renovate.json`
stop Renovate from proposing the known-broken revisions back:

```json
{
  "matchDepNames": ["hermes-agent"],
  "allowedVersions": "!/^(<rev with the broken patchelf overlay>|...)$/"
}
```

`cua` carries the same treatment: one broken revision is excluded through
`allowedVersions` so Renovate never proposes it.

Unpin criterion: once nixpkgs ships a `patchelf` new enough for the upstream
patch context (or upstream drops the `fetchpatch`), bump the input past the
ignored revs and delete the ignore entries.

## Fleet profiles and plugins

Hosts use the upstream package with its version set from upstream's
`pyproject.toml` (`modules/flake/packages.nix`). Upstream's flake leaves it at
`0.0.0`, and Hermes then refuses every plugin that asks for a minimum version.

Nix lists the enabled plugins and adds what they need to run, because a plugin
cannot install Python packages into a Nix build:

- `extraPythonPackages`: `honcho-ai` for honcho, `playwright` for google-meet.
  google-meet pins an exact `playwright` version. When nixpkgs moves past it,
  the plugin's install names the version it wants.
- `extraPackages`: `elan`, `bubblewrap`, `tectonic`, `poppler-utils` and a
  Python with the math packages for proof-finder; `nodejs` for rea; `defuddle`
  and `obsidian-headless` for obsidian.

The plugins come from Hermes's catalog and the profiles from
`shikanime-labs/skills`. Each agent installs and updates both with the
`sks-curate` skill.

`pkgs/hermes-agent-oci-image/default.nix` overrides the package for the
container image. It carries its own google-meet, patched to accept a newer
`playwright` than the one the plugin pins (`pkgs/hermes-plugin-google-meet`),
so the pod must not install that plugin from the catalog: an installed copy
replaces the patched one. It also points the Discord audio adapter at an
absolute `libopus` path, because `ctypes.util.find_library("opus")` resolves
nothing without `ldconfig`. NixOS hosts don't carry that fix, so Discord voice
playback is off there.

## cua-driver zstd input

`cua` stays on upstream; the driver build gains `zstd` through a local
`overrideAttrs`. `zstd-sys` resolves `libzstd` through `pkg-config`, and
nixpkgs stopped propagating `zstd.pc` through pipewire's `dev` output, so the
Rust build could no longer find it implicitly. Adding `zstd` to the build
inputs restores the `.pc` lookup.

## References

- PR #1866 — fix the hermes-agent and cua-driver builds without forks.
- PRs #1870, #1872 — Renovate ignores for the known-broken input revs.
- `pkgs/hermes-agent-oci-image/default.nix` — the image's override.
- `.github/renovate.json` — the `allowedVersions` exclusion rules.
