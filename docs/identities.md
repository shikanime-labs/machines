# Identities

Home Manager modules for the personas this fleet commits as. Each one reads
its name, email and SSH signing key from sops and writes config fragments for
Git and Jujutsu, and for gh and glab where the persona uses them. They do not
enable the tools themselves.

## Usage

Importing a module turns it on. There are no options. The modules are in
`modules/home/identities/`, and a user in `modules/nixos/users/` or
`modules/darwin/users/` lists the ones it needs in its Home Manager `imports`:

- `automata.nix`: commits as automata everywhere. The `operator-*` users import
  it.
- `automata-repos.nix`: commits as automata only in checkouts under
  `~/Source/Repos/github.com/yorha-automata`. Don't import it with
  `automata.nix`.
- `automata-gh.nix`: signs `gh` in as automata, which replaces the user's own
  login. It needs `automata.nix`. No user imports it yet.
- `gouv.nix`: commits as gouv only in checkouts under
  `~/Source/Repos/github.com/cloud-pi-native`, and writes a glab login.
- `shikanime.nix`: commits as shikanime everywhere else, and writes a glab login.

glab reads only one config folder and doesn't pick these logins up by itself.
Choose one per command or shell:

```sh
GLAB_CONFIG_DIR=~/.config/glab-cli/gouv glab mr list
GLAB_CONFIG_DIR=~/.config/glab-cli/shikanime glab mr list
```

The templates they share are functions in `modules/lib/identities.nix`.

## Secrets

The encrypted values live in `secrets/identities/<name>.enc.yaml`. The files in
`secrets/` can have the same name but hold different values: for example,
`secrets/shikanime.enc.yaml` holds the Nix settings secrets of `shikanime` and
`shikanimedeva`.

Each file needs its own creation rule in `modules/flake/devenv.nix`. When a
user that loads an identity gets a new age key, add its public key to that
rule, then run:

```bash
sops updatekeys secrets/identities/<name>.enc.yaml
nix fmt
```
