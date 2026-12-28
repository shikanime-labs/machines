{ fetchFromGitHub, lib }:

fetchFromGitHub (lib.importJSON ./version.json)
