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

Hosts use the upstream package. `modules/home/ai.nix` lists the enabled plugins
and adds Python packages with `extraPythonPackages`: the `honcho-ai` SDK, which
the honcho plugin needs, and seven plugins. For `obsidian` and `proof-finder`
that is all `ai.nix` installs: `obsidian` registers skills only, and the
`proof-finder` package ships its own `mathPython`, built on the Hermes
interpreter with `mpmath`, `numpy`, `scipy`, `sympy` and `z3-solver`. Neither
plugin gets a program from `home.packages`. The profiles come
from the `skills` flake input and change when `flake.lock` does. The other
plugins are in Hermes's catalog, and each agent installs and updates them with
the `sks-curate` skill.

Upstream's Nix build reports version `0.0.0`, so it refuses every catalog
plugin that asks for a minimum version. Nix packages the ones we use: ten in
the container image and seven of them on the hosts.

`pkgs/hermes-agent` is the upstream package with one fix. It points the Discord
audio adapter at an absolute `libopus` path, because
`ctypes.util.find_library("opus")` resolves nothing without `ldconfig`.

Each `pkgs/hermes-agent-plugin-*` package turns one plugin into a Python
package for `extraPythonPackages`, without the minimum version. Hermes finds it
through its `hermes_agent.plugins` entry point. The packages share no code on
purpose. Each one pins its source in its `version.json`. Eight of them pin the
same `hermes-official-plugins` commit: update them together. `rea` registers
its MCP server through a private Hermes function, because there is no public
one. Check that it still loads after a Hermes update.

`pkgs/hermes-agent-oci-image/default.nix` puts Hermes and the plugins in the
container image. It also links their dashboard folders into the plugins folder
of Hermes, the only place Hermes reads those from, by overriding the Hermes
package. An installed copy of one of those plugins replaces the packaged one,
so the pod must not install them. NixOS hosts use the upstream package without
the audio fix, so Discord voice playback is off there.

## One Python env in home.packages

`home.packages` carries exactly one Python env. `home-manager-path` is a
`pkgs.buildEnv` over `home.packages`, and Python envs all ship
`bin/python3.14-config`, so a second env fails the build with `two given paths
contain a conflicting subpath`. #2269 broke `telsha` that way when a math
Python joined the Jupyter env that devlib's home module adds; #2272 moved the
math libraries into the `proof-finder` package, whose `mathPython` never
enters `home.packages`. A plugin that needs math libraries gets them inside
its own package, like `proof-finder`, never as a second env in
`home.packages`.

## cua-driver zstd input

`cua` stays on upstream; the driver build gains `zstd` through a local
`overrideAttrs`. `zstd-sys` resolves `libzstd` through `pkg-config`, and
nixpkgs stopped propagating `zstd.pc` through pipewire's `dev` output, so the
Rust build could no longer find it implicitly. Adding `zstd` to the build
inputs restores the `.pc` lookup.

## References

- PR #1866 — fix the hermes-agent and cua-driver builds without forks.
- PRs #1870, #1872 — Renovate ignores for the known-broken input revs.
- #2269, #2272 — the two-Python-env break in `home.packages` and the fix that
  moved the math libraries into the proof-finder package.
- `pkgs/hermes-agent-oci-image/default.nix` — the image's override.
- `.github/renovate.json` — the `allowedVersions` exclusion rules.
