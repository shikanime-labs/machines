# Release identity of the hermes-agent input, as upstream's own
# scripts/releases/distance.py counts it at the pinned commit: the highest
# stable tag the pin reaches and the commits since it. Upstream's flake passes
# neither value to nix/hermes-agent.nix, so its package stamps 0.0.0 and
# `hermes --version` reports it. A flake input is a tarball, so this cannot be
# derived at eval time.
#
# Recompute on each hermes-agent bump, in an upstream checkout at the new rev:

#
#   python3 -m scripts.releases.distance    # <version>+<distance>.g<short rev>
#
# rev is the `hermes-agent` node's rev in flake.lock. A stale rev fails the
# build (pkgs/hermes-agent's postInstall, modules/flake/darwin.nix).
{
  version = "0.23.6";
  distance = 3701;
  rev = "a6d0aa4b94379d04b12cc80d9e661432bcab8554";
}
