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

Hosts use the upstream package. Nix adds only the `honcho-ai` SDK
(`extraPythonPackages`), which the honcho plugin needs, and lists the enabled
plugins. The profiles live in `shikanime-labs/skills` and the plugins in
Hermes's catalog. Each agent installs and updates both with the `sks-curate`
skill.

Upstream's Nix build reports version `0.0.0`, so it refuses every catalog
plugin that asks for a minimum version. Only the container image carries such
plugins.

Each `pkgs/hermes-agent-plugins-*` package turns one of them into a Python
package for `extraPythonPackages`, without the minimum version, through
`buildHermesAgentPlugin` in `modules/lib/hermes-agent.nix`. Hermes finds them
through their `hermes_agent.plugins` entry points.
`pkgs/hermes-agent-with-plugins` adds a list of them to a Hermes package. It
also links their dashboard pages into the plugins folder of Hermes, the only
place Hermes reads those from. Eight of them use `buildHermesOfficialPlugin`,
which pins the commit of `hermes-official-plugins` once, in
`modules/lib/hermes-official-plugins.json`. After changing it, update the
`version` of each plugin. `rea` registers its MCP server through a private
Hermes function, because there is no public one. Check that it still loads
after a Hermes update.

`pkgs/hermes-agent` patches the upstream package. It points the Discord audio
adapter at an absolute `libopus` path, because
`ctypes.util.find_library("opus")` resolves nothing without `ldconfig`.
`pkgs/hermes-agent-oci-image/default.nix` adds the plugins to that package for
the container image. An installed copy of one of those plugins replaces the
packaged one, so the pod must not install them. NixOS hosts use the upstream
package without the audio fix, so Discord voice playback is off there.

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
