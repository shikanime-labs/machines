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
`flake.lock`. A rev-pinned input is a digest-only update for Renovate, so a
version filter cannot hold it back; `.github/renovate.json` pauses the
digest update instead:

```json
{
  "enabled": false,
  "matchDepNames": ["hermes-agent"],
  "matchUpdateTypes": ["digest"]
}
```

`cua` is rev-pinned the same way. Its known-broken revision (#1868) is held
back by that closed PR: Renovate does not recreate a closed PR for the same
digest.

Unpin criterion: once nixpkgs ships a `patchelf` new enough for the upstream
patch context (or upstream drops the `fetchpatch`), bump the input by hand
and delete the pause rule.

## Fleet plugins without a fork

`pkgs/hermes-agent/default.nix` wraps the input package with
`hermes-agent.overrideAttrs` and extends `postInstall`. The upstream package
installs `$out/share/hermes-agent/plugins` as a read-only store symlink, so
the wrapper:

1. removes the symlink and copies the bundled plugins in (`cp -rL`, since
   plugin discovery scans the bundled root),
2. copies the fleet's directory plugins into the same root: `hermes-lcm`,
   `memory-wiki`, `ponytail`,
3. points the Discord audio adapter at an absolute `libopus` path, because
   `ldconfig` is absent on NixOS and `ctypes.util.find_library("opus")`
   resolves nothing.

The `libopus` substitution is conditional on which adapter file the pinned
revision ships: the opus lookup moved from `adapter.py` to `adapter_opus.py`
between revisions, so the build patches whichever file exists instead of
failing when the other one is absent. This kept the adapter build working
across pin moves without a fork.

## cua-driver zstd input

`cua` stays on upstream; the driver build gains `zstd` through a local
`overrideAttrs`. `zstd-sys` resolves `libzstd` through `pkg-config`, and
nixpkgs stopped propagating `zstd.pc` through pipewire's `dev` output, so the
Rust build could no longer find it implicitly. Adding `zstd` to the build
inputs restores the `.pc` lookup.

## References

- PR #1866 — fix the hermes-agent and cua-driver builds without forks.
- PRs #1870, #1872, #1890 — earlier Renovate rules for the broken input revs.
- `pkgs/hermes-agent/default.nix` — the `overrideAttrs` wrapper.
- `.github/renovate.json` — the `hermes-agent` digest pause rule.
