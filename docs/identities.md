# Identities

Home Manager modules for the personas this fleet commits as. Each one reads
its name, email and SSH signing key from sops and writes config fragments for
Git and Jujutsu, and for gh and glab where the persona uses them. They do not
enable the tools themselves.

## Usage

`modules/flake/nixos.nix` and `modules/flake/darwin.nix` import
`modules/home/identities` next to the sops-nix Home Manager module. A user then
enables what they need:

```nix
identities = {
  enable = true;
  shikanime.enable = true;
  gouv = {
    enable = true;
    git.condition = "gitpath:/home/shika/Source/Repos/github.com/cloud-pi-native";
  };
};
```

`identities.enable` is off by default, and no identity loads without it.

## Options

- `identities.enable`: switch for all identities
- `identities.<name>.enable`: one identity (`shikanime`, `gouv`, `automata`)
- `identities.<name>.git.enable` and `.jj.enable`: output per tool, on when the
  matching program is enabled
- `identities.<name>.git.condition`: Git include condition
- `identities.<name>.git.extraConfig` and `.jj.extraConfig`: extra settings;
  signing is fixed by the module
- `identities.gh.enable` and `identities.automata.gh.enable`: sign `gh` in as
  automata by writing `gh/hosts.yml`; off by default, since it replaces the
  user's own login
- `identities.shikanime.glab` and `identities.gouv.glab`: CLI credentials, off by
  default

## Secrets

The encrypted values live in `secrets/identities/<name>.enc.yaml`. The files in
`secrets/` can have the same name but hold different values: for example,
`secrets/shikanime.enc.yaml` holds the Nix settings secrets of `shika` and
`shikanimedeva`.

Each file needs its own creation rule in `modules/flake/devenv.nix`. When a
user that loads an identity gets a new age key, add its public key to that
rule, then run:

```bash
sops updatekeys secrets/identities/<name>.enc.yaml
nix fmt
```
