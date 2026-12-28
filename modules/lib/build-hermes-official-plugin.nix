{
  buildHermesPlugin,
  fetchFromGitHub,
  lib,
}:

# Build a plugin of NousResearch/hermes-official-plugins, all from one commit.
{ name, ... }@args:

buildHermesPlugin (
  {
    sourceRoot = "source/${name}";
    src = fetchFromGitHub (lib.importJSON ./hermes-official-plugins.json);
  }
  // args
)
