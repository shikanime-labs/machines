# Hermes vault on automata

<!-- owner: shikanime-labs/core | zone: technical | purpose: key storage, external managers, seeding, headless limits -->

How the Hermes credential vault is stored and operated on the automata host.

## Key storage

The vault key lives in **file mode**: an AES-GCM key at
`/var/lib/hermes/.hermes/vault/vault.key` (0600, 44 bytes), beside the
encrypted vault database in the same directory. This is the default
(`vault.key_storage = file`); nothing in the Nix config sets a different
mode.

```console
$ hermes vault key
Vault key: file /var/lib/hermes/.hermes/vault/vault.key (0600, beside the
encrypted vault)
New vaults use: vault.key_storage = file
OS keychain here: unavailable: the keychain feature is not installed (`hermes pm
install --extra keychain`)
```

`hermes vault key migrate --to {keychain,file}` moves the key (verified
before the old copy is removed). On this fleet the keychain destination is
**intentionally unavailable**: machines#1849 dropped the `keychain`
dependency group and the gnome-keyring service, because the dbus-activated
keyring on a headless VM arrives locked with no unlock path, and upstream's
`keychain` extra is declared in pyproject.toml but absent from its
`pm/uv.lock` (so the dependency group rendered empty on every pin —
machines#1844 proved a pin bump cannot fix it). `migrate --to keychain`
fails cleanly:

```console
$ hermes vault key migrate --to keychain
The keychain feature is not installed: venv: not installed and lazy installs are
disabled: ['keychain']: this process is not running from the install's
dependency environment
```

Do not re-add keychain wiring without solving both problems upstream.

## Persistence

`/var/lib/hermes` is a dedicated persistent disk (`/dev/vdb`, ext4) that
survives image rebuilds and VM rolls; only the root filesystem is ephemeral.
The vault database and key live there, so they survive every roll. The
guarantee was established by the rebuild-survival probe in
machines#1774 (state files intact across a forced image reimport).

## External password managers

`hermes vault sources` shows what the agent can reach:

```console
$ hermes vault sources
  1Password  not installed
  Bitwarden  detected · the agent asks you to unlock it when it needs a login
Managers are picked up automatically when their CLI is installed and signed in.
```

Bitwarden (`bw` CLI, shipped in the hermes package since machines#1789)
points at the cluster Vaultwarden at `https://vaultwarden.i.shikanime.studio`.
A locked manager is not silently worked around: in a session where nobody
can unlock it, the fill attempt reports the manager unavailable rather than
prompting (probe evidence in machines#1775 / machines#1776). The gateway
hostname (`vaultwarden-gateway.taila659a.ts.net`) is NOT usable — its
certificate SAN does not match; always use the `i.shikanime.studio` URL.

## Seeding logins and TOTP seeds

Logins are saved ahead of time so the agent never handles raw values:

```console
$ hermes vault add            # interactive; --kind {login,payment,address}
$ hermes vault list           # metadata only, never values
$ hermes vault rm <handle>    # remove by handle (full handle from add output)
```

`vault add --kind login` prompt order (verified on this host):

1. `Label` — display name
2. `Site origin` — the exact URL the fill is bound to
3. `Identifier type` — Enter accepts the `email` default (or `phone`/`username`)
4. `Email` — the login identifier (visible metadata)
5. `Password (hidden)`
6. `Authenticator key (optional, hidden)` — the 2FA setup key or `otpauth://`
   link; Enter skips. Seeding it here is how TOTP support is attached to the
   login.

Success prints `Stored. handle=vault_…` — record that full handle; `vault
list` truncates handles for display, and `vault rm` needs the full one.

The agent sees handles and identifiers (metadata). Passwords, TOTP seeds and
generated codes never enter the conversation; values are injected by the
desktop browser integration on the exact saved origin. Two probe items
(`probe-test`, `totp-probe`) from the machines#1775/#1776 rigs remain in the
vault as reference entries; `hermes vault rm` them when no longer wanted.

## Headless limits

- Gateway sessions (Discord, cron) have no interactive prompts. A login
  that is not in the vault cannot be requested mid-flow; seed it first.
- `browser_vault` (value injection) is desktop-only. This gateway build
  does not ship it; fills happen on a desktop session.
- Unlock prompts from external managers (`bw unlock`) cannot be answered
  headless; the session reports the manager unavailable (see above).

## Operator checklist after a roll

```console
$ hermes vault list             # decrypts → key + database survived the roll
$ hermes vault key              # still file mode, path above
$ hermes vault sources          # Bitwarden still detected (or expected absent)
```
