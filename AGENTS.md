# Machines

Shikanime's machine configuration for NixOS, nix-darwin, and shared Home Manager
modules. Source of truth for every host Shikanime manages — see README for the
full directory layout.

**Language:** Nix **License:** Apache-2.0

## Start here

A merge to `main` reaches the cluster nodes by itself: once its checks passed,
`release-unstable` moves to it, and each node builds and switches to that. A
mistake here can cut a machine off.

1. Start from the newest `main`:

   ```sh
   git fetch origin
   git switch -c fix/<short-name> origin/main
   ```

   The name starts with `feat/`, `fix/`, `docs/`, `refactor/`, `test/`, `ci/`,
   `build/`, `perf/` or `chore/`, in small letters. GitHub refuses others.
   Without a network, start from what you have, and name that commit.

2. Get the tools with `direnv allow`, once, or with
   `nix develop --accept-flake-config --no-pure-eval`. When one tool is still
   missing, borrow it: `nix shell nixpkgs#<tool> -c <command>`.

3. Read `.agents/skills/machines-change/SKILL.md`. It names the other
   skill for your task, and the traps. Open the files yourself: not every tool
   lists them.

4. Look before you write. Search the name with `git grep -n "<name>"`, read the
   whole file, then the closest file that does the same job, and copy its shape.

5. Change only what the task asks for. One pull request has one subject.

6. Run [Check](#check). Then read your own `git diff` once more.

7. Open the pull request, and stop there. A person decides on the merge.

**When you are not sure:**

- Never make up a name, an option, a version or a path. Look it up in this
  repository or in the documentation of the tool. If you can't find it, say so.
- The same check fails twice for the same reason: stop. Report the command, its
  last lines and what you tried.
- The files don't look as the task or this file says: trust the files, and say
  what differs.
- Write only what you ran and saw. "Not checked" is a good answer.

## Find the file

| To change | Look in |
| --- | --- |
| one machine | `modules/nixos/hosts/<host>/`, `modules/darwin/hosts/telsha/` |
| all machines of a kind | `modules/nixos/profiles/`, `modules/darwin/profiles/` |
| a user or an account | `modules/nixos/users/`, `modules/darwin/users/` |
| programs and settings of a user | `modules/home/` |
| the list of machines, their keys and roles | `modules/lib/fleet.nix` |
| a package or an image of ours | `pkgs/` |
| a virtual machine test | `tests/` |
| a secret | `secrets/`, with the skill `secrets-authoring` |

An app that runs in the cluster is in the `manifests` repository.

## Check

```sh
git add -N .          # Nix does not see a new file before this
nix fmt               # run it again: the second run changes nothing
nix eval --raw --accept-flake-config --no-pure-eval \
  .#nixosConfigurations.<host>.config.system.build.toplevel.drvPath
```

- The last one must print a path that ends in `.drv`. Run it for every host that
  imports the file: `git grep -n "/<file>.nix"` finds them, by way of other files.
  The first run takes minutes.
- `telsha` is a Mac: evaluate `.#darwinConfigurations.telsha.system.drvPath`.
  Nothing on GitHub builds it, so say in the pull request that it wasn't built.
- A refactor must print the same path as on `main`, for every host.
- `nix flake check --accept-flake-config --no-pure-eval` checks everything, as
  GitHub does. It needs these two options.

## Commit and pull request

```text
Say what changes, capitalized, at most 72 characters

Why it was needed, and what someone would not see in the diff. Lines of at
most 80 characters.

Related: #12
```

- Commit with `git commit -s`. It adds the `Signed-off-by` line, and the Git
  hook refuses a commit without it. No `feat:` or `fix:` before the title. An
  agent adds one `Co-authored-by` line below it, with its own name, and what else
  its tool asks for.
- A hook refuses the commit: fix what it names. Never use `--no-verify`.
- Push with `git push -u origin HEAD`, then `gh pr create --base main`. The
  title is the commit's. The body says why, what changes, what restarts or moves
  when it's merged, and which checks you ran.
- A draft skips nearly all checks. Mark it ready before you trust a green result.
- `main` needs green checks and goes through the merge queue. No approval is
  needed, but a person says yes to each merge.
- A bot never answers comments. When you review its pull request, give the verdict
  at once: approve a clean one, and fix or close a broken one.

## Ask first

Do none of these without a clear yes in this task:

- Merge, push to `main`, force-push to a branch that isn't yours, or go around a
  required check.
- Delete data, or something that only looks unused. It may be kept on purpose.
- Restart or rebuild a machine: `nixos-rebuild switch`, `darwin-rebuild switch`.
- Change who can sign in, SSH keys, the firewall, or who can read a secret.
- Update RKE2, the kernel or `nixpkgs`.

## Never

- Commit a secret, or print one, not even a part of it.
- Edit a file under `secrets/` by hand. Only `sops` can write it.
- Use `mkForce` to silence "defined multiple times". Move the value to the one
  file that fits all its hosts.
- Use `mkDefault` where a plain value works.

## Skills

Procedures live in `.agents/skills/<name>/SKILL.md`. Before any change, read
`.agents/skills/machines-change/SKILL.md`. It says which other skill to read, what
to check, and what to ask first. Open the files yourself when your tool does
not list them.

The last word of a name says what the skill is for: `change` is the start of
every change, `authoring` writes or edits something, `migration` moves it,
`rollout` delivers it, and `recovery` repairs it.

Workflows that are the same in every repository, such as commits, pull requests
and reviews, live in `shikanime-labs/skills`. A lesson about this repository
goes into the matching skill here, in the same pull request.

## Stack

- Nix flakes (`nixos-unstable`) — system configuration
- flake-parts + devlib — flake composition
- sops-nix — encrypted secrets (`secrets/**/*.enc.yaml`)
- devenv — repository dev shell
- treefmt-nix — formatting (`nix fmt`)
- comin — declarative remote deployment

## Nix style

- Keys are sorted, with `imports` first.
- `a.b.c = v;` for one value below a shared key, and `a = { b = …; c = …; };`
  from two on. `nix fmt` does part of it.
- No comment that repeats the code. The reason goes in the commit message.

## Secrets

- Edit encrypted files with
  `sops secrets/hosts/<host>.enc.yaml`.
- Hosts point `sops.defaultSopsFile` at their own secret file; there is no
  repo-owned secret schema to edit.

## Traps

- ARM (`aarch64-linux`) and x86_64 hosts share profiles but differ in the flake
  `systems` list — keep both in mind when touching
  `modules/nixos/profiles/distributed.nix`.
- Every host vmagent scrape of a localhost exporter must relabel
  `instance` to `config.networking.hostName` (plus a `cluster` label):
  `127.0.0.1` targets otherwise merge every host into one series and per-host
  rates are garbage. The node-exporter and comin jobs are the pattern.
- Host rosters are fleet-driven since #2081: `modules/lib/fleet.nix`
  feeds build machines, SSH known hosts and the A2A peer set; the literal
  lists under `modules/*/profiles/distributed.nix` and
  `modules/home/workstation.nix` are gone, so greping those files for a
  host name misses it — check `fleet.nix` first.

## Learn more

- [README](README.md): every folder and host
- [Development lifecycle](https://docs.shikanime.studio/contributing/lifecycle):
  from an idea to what runs
- [Checks](https://docs.shikanime.studio/contributing/ci): what GitHub runs, and
  when
- [Fix a failed check](https://docs.shikanime.studio/contributing/fix-a-failed-check)
