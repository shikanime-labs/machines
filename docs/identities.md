# Identities

Home Manager modules for the personas this fleet commits as. Each one reads
its name, email and SSH signing key from sops and writes config fragments for
Git and Jujutsu, and for glab where the persona uses it. They do not enable the
tools themselves.

## Usage

Importing a module turns it on. There are no options. The modules are in
`modules/home/identities/`, and a user in `modules/nixos/users/` or
`modules/darwin/users/` lists the ones it needs in its Home Manager `imports`:

- `automata.nix`: commits as automata everywhere. Only the `operator-*` users
  import it.
- `gouv.nix`: commits as gouv only in checkouts under
  `~/Projects/Repos/github.com/cloud-pi-native`, and writes a glab login.
- `shikanime.nix`: commits as shikanime everywhere else, and writes a glab login.

glab reads only one config folder and doesn't pick these logins up by itself.
Choose one per command or shell:

```sh
GLAB_CONFIG_DIR=~/.config/glab-cli/gouv glab mr list
GLAB_CONFIG_DIR=~/.config/glab-cli/shikanime glab mr list
```

The templates they share are functions in `modules/lib/identities.nix`.

These modules only link to files that the system decrypts. The user's system
module declares them, with the account that owns them. An operator uses
`mkAutomataSecrets` and `mkAutomataTemplates` in the same way:

```nix
sops = {
  secrets =
    identities.mkGouvSecrets { owner = "<user>"; }
    // identities.mkShikanimeSecrets { owner = "<user>"; };
  templates =
    identities.mkGouvTemplates {
      inherit (config.sops) placeholder secrets;
      projectsDirectory = config.home-manager.users.<user>.xdg.userDirs.projects;
      owner = "<user>";
    }
    // identities.mkShikanimeTemplates {
      inherit (config.sops) placeholder secrets;
      owner = "<user>";
    };
};
```

## Secrets

The encrypted values live in `secrets/identities/<name>.enc.yaml`.

Each file needs its own creation rule in `modules/flake/devenv.nix`. Its
readers are the hosts that load the identity. When a host starts to load one,
add its public key to that rule, then run:

```bash
sops updatekeys secrets/identities/<name>.enc.yaml
nix fmt
```
