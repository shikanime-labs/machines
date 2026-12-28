{
  fetchFromGitHub,
  lib,
  runCommand,
}:

let
  sources = lib.mapAttrs (_: fetchFromGitHub) (lib.importJSON ./sources.json);
in
# Upstream's Nix build of Hermes reports version 0.0.0, so the plugins must not
# ask for a minimum version.
runCommand "hermes-plugins" { } ''
  mkdir -p $out/model-providers
  for plugin in advanced-delegation google-meet hermes-mobile-app-connector \
    hermes-security mcp-serve memory-wiki rea; do
    cp -r ${sources.official}/$plugin $out/$plugin
  done
  cp -r ${sources.official}/google $out/model-providers/google
  cp -r ${sources.obsidian}/plugins/obsidian $out/obsidian
  cp -r ${sources.proof-finder} $out/proof-finder
  chmod -R u+w $out

  find $out -name plugin.yaml -exec sed -i -E '/^ *"?requires_hermes"?:/d' {} +
  substituteInPlace $out/google-meet/pyproject.toml \
    --replace-fail 'playwright==' 'playwright>='
''
