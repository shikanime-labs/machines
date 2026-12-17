# Hyprland fleet verification runbook

The graphical fleet moves from niri to Hyprland through the stacked change
`feat/hyprland-graphical-profile` (#1916) → `feat/hyprland-session-config`
(#1924) → `feat/hyprland-quickshell-shell` (#1945). comin deploys `origin/main`
to every host, so the migration goes live the moment the stack lands — nothing
in CI can press the keys or look at the screen. This runbook is the manual
verification pass for machines#1801: one full pass on the reference laptop
(nixtar) and a spot check on a second graphical host.

## Pre-flight

- The three PRs above are merged to `main` in stack order; `origin/main` head
  contains `modules/home/hyprland.nix` and `modules/home/quickshell.nix`.
- Record the current generation before the roll:
  `ssh <host> readlink /run/current-system`.

## Rollout

- comin tracks `origin/main` and switches each host automatically; no manual
  rebuild is involved. Watch the comin journal on a graphical host:
  `journalctl -u comin -f`.
- The roll is complete on a host when `readlink /run/current-system` differs
  from the recorded generation.

## Reference host: nixtar

nixtar is the razer-blade-17 (Intel i7 + RTX 2070 Max-Q, prime offload,
proprietary NVIDIA driver) — every check runs on the live session.

1. **Session is live** — `pgrep Hyprland` returns a pid and the generation
   bumped per the pre-flight note.
2. **Prime offload intact** —
   `__GLX_VENDOR_LIBRARY_NAME=nvidia glxinfo | grep -i renderer` reports the
   RTX 2070 on the NVIDIA vendor path, and `nvidia-smi` lists no unexpected
   resident processes after the render.
3. **quickshell shell up, niri stack gone** — `pgrep quickshell` hits;
   `pgrep waybar`, `pgrep mako` and `pgrep vicinae` all miss (they are
   `mkDefault` in the graphical profile and switch off with the shell).
4. **Key parity against niri** — on the live session:
   - launcher: `SUPER + D` toggles the quickshell search/launcher overlay;
   - screenshots: `Print` / `Ctrl+Print` / `Alt+Print` drive the
     grim → slurp → swappy chain (full screen, region, active window);
   - maximize vs fullscreen: `SUPER + F` / `SUPER + SHIFT + F`;
   - workspaces: `SUPER + U`/`I` step, `SUPER + SHIFT + U`/`I` move the whole
     workspace, mouse wheel over the bar steps workspaces;
   - monitor moves: `SUPER + SHIFT + CTRL + <direction>` stay silent (no
     follow), matching niri;
   - center and last window: `SUPER + C`, `ALT + TAB`;
   - display sleep: `SUPER + SHIFT + P` issues the dpms-off dispatch
     (`hl.dsp.dpms { action = "off" }`), monitors blank and wake on input.

## Spot check: one more graphical host

On minish or ashira, confirm the session is live (`pgrep Hyprland`, bumped
generation) and the quickshell bar renders — the full key matrix is
nixtar-only.

## Rollback

Failed generations stay bootable: select the previous system profile entry at
the display manager, or `sudo nixos-rebuild switch --rollback` on the host.
Revert the offending commit on `main` afterwards so comin does not re-apply
it on the next poll.
