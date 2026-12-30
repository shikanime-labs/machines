---
name: secrets-authoring
description: Use when adding, reading, renaming or re-keying a sops secret of a host, cluster or user here, or when a unit fails because a secret is missing.
version: 0.1.0
author: Automata
license: Apache-2.0
platforms: [linux, macos]
metadata:
  hermes:
    tags: [sops, sops-nix, age, secrets, machines]
    related_skills:
      - machines-change
      - module-authoring
---

# Secrets of the Machines

The files are in `secrets/`. The rules, meaning who can read which file, are in
`modules/flake/devenv.nix`. The dev shell gives them to `sops`. General sops
handling: the catalog skill `sks-edit`, `references/sops-secrets.md`.

## Rules

- Least privilege: a host, role or user can read only what it needs. Split a
  file by reader instead of adding a reader to a shared one.
- Never print a decrypted file, not even a part of it.
- Never weaken a rule to make an error go away.

## Which file

| The secret belongs to | File in `secrets/` |
| --- | --- |
| One machine | `hosts/<host>.enc.yaml` |
| Every node of a cluster | `clusters/<cluster>/node.enc.yaml` |
| The servers of a cluster only | `clusters/<cluster>/server.enc.yaml` |
| Every machine, or many of them | `shared/<topic>.enc.yaml` |
| An account's password | `users/<user>/login.enc.yaml` |
| A user's own programs | `users/<user>/home.enc.yaml` |
| A Git and GitHub persona | `identities/<name>.enc.yaml` |

Each path has its own rule. A new file needs a new rule first, and moving a
file means moving its rule in the same commit.

## Add a secret

1. Pick the file in the table, then check in `modules/flake/devenv.nix` that
   its readers are exactly the ones that need the secret.

2. Set the value inside the dev shell, without showing it:

   ```bash
   jq -Rs . < /path/to/value | sops set --value-stdin <file> '["<key>"]'
   ```

   Remove the last newline of the value first if the program does not expect
   one. Delete the plain file afterwards.

3. Check whether the rule has an `encrypted_regex`. sops then encrypts only
   names that match, and leaves the rest readable. This repository is public.

4. Declare it in the module that uses it:

   ```nix
   sops.secrets.<name> = {
     restartUnits = [ "<unit>.service" ];
     sopsFile = ../../../secrets/<path>.enc.yaml;
   };
   ```

   A host already has its own file as `sops.defaultSopsFile`, so leave
   `sopsFile` out there.

   For a file that a user reads, declare the secret and its template in the
   user's system module with `owner = "<user>"`, and link to it from Home
   Manager with `osConfig.sops.templates.<name>.path`. The operators and a part
   of nixtar still declare theirs in Home Manager.

5. Pass the path, `config.sops.secrets.<name>.path`, never the value. To put a
   secret inside a larger file, use `sops.templates` and
   `config.sops.placeholder.<name>`.

6. Run `nix fmt`, then check that the file still opens:
   `sops -d <file> >/dev/null && echo ok`. When it does not, restore it with
   Git and report: the formatter of the shared `devlib` is too old.

## Add a reader

1. Get the reader's public age key. For a host:
   `ssh-to-age < /etc/ssh/ssh_host_ed25519_key.pub`, run on that host.

2. Add it to the rules, with the same naming as its siblings.

3. `sops updatekeys <file>` for each file concerned. Only someone who can
   already read the file can do this.

4. Compare the recipients before and after. `updatekeys` also removes every key
   that the rules do not list:

   ```bash
   git diff <file> | grep recipient
   ```

   A removed line that you did not expect means stop.

## Pitfalls

- A user without any secret gets no sops service, so a home template of that
  user never appears.
- When one secret of a user can't be read, the whole user service fails, and
  the deployment is reported as failed.
- A value that needs `neededForUsers = true` is a password hash. It is set
  before the accounts are created.
- Changing a value restarts only the units in `restartUnits`.

## Verification

The diff shows only the intended keys and recipients, the file opens, no plain
value is in the diff, and every host that reads the file evaluates.
