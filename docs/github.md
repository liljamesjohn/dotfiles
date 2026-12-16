# GitHub on the Mac

This Mac has full access to my GitHub account (pushing and pulling, signed commits, `gh` and the API) with no prompts, so agents can work unattended for hours. Servers get no GitHub credentials from this setup.

## Decisions

- **One SSH key per Mac, in the Secure Enclave.** It's made by macOS's own `sc_auth` (P-256, non-exportable, no Touch ID) and used through Apple's provider `/usr/lib/ssh-keychain.dylib`. It can't be copied off the Mac, not even by a process running as me, and it needs no approval, so agents never stall. The file `~/.ssh/id_ecdsa_sk_github` is only a reference to it. Apple doesn't document the provider for SSH; it works on macOS 26 and later ([arianvp's gist](https://gist.github.com/arianvp/5f59f1783e3eaf1a2d4cd8e952bb4acf)).
- **The same key for both uses.** It's on GitHub as an authentication key and as a signing key. A second key on the same Mac, with the same protection, would add work without adding safety.
- **Git over SSH.** My own repos always use SSH, even when given an `https://` URL, and every push to GitHub goes over SSH. Other repos fetch over HTTPS, and `gh` answers for private ones (`gh auth setup-git`), so Git never prompts.
- **Commits and tags signed with SSH**, not GPG: there's no gpg-agent and no passphrase cache. GitHub shows them as **Verified**, and keeps them verified after a key is removed ([persistent verification](https://docs.github.com/en/authentication/managing-commit-signature-verification/about-commit-signature-verification#persistent-commit-signature-verification)).
- **`gh` with expiring tokens** ([GitHub CLI docs](https://docs.github.com/en/github-cli/github-cli/authenticating-with-github-cli#using-expiring-refreshable-tokens), public preview). The access token lasts 8 hours and `gh` renews it itself. Each refresh token works once, so a stolen copy dies at my next renewal, or my own `gh` breaks and I notice.
- **`gh` scopes:** `repo`, `read:org`, `gist` (gh's minimum) and `delete_repo` (agents may delete repos). There's no `workflow` scope: workflow files go over SSH, so a stolen token can't change them. It holds the scopes that add keys (`write:public_key`, `write:ssh_signing_key`) only while the setup script adds a new Mac's key.
- **GitHub's host keys are pinned** (`~/.ssh/known_hosts_github`, from [GitHub's list](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/githubs-ssh-key-fingerprints)). There's never a "trust this host?" prompt, and `BatchMode` makes ssh fail rather than wait for input.
- **No secrets anywhere:** nothing to back up.

## Files

- `home/private_dot_ssh/config.tmpl`: the `github.com` block. Hosts for this Mac only go in `~/.ssh/config.local`, which isn't managed.
- `home/private_dot_ssh/known_hosts_github`: GitHub's host keys.
- `home/dot_config/git/config-macos.tmpl`: signing and URL settings, included by the shared Git config (macOS only).
- `home/dot_config/git/executable_ssh-sign`: Git's signing program. It's Apple's `ssh-keygen` with the Secure Enclave provider, which `ssh-keygen` doesn't read from `~/.ssh/config`.
- `home/.chezmoiscripts/run_onchange_after_60-github.sh.tmpl`: makes the key, signs `gh` in, adds missing keys to GitHub, sets `gh` as Git's HTTPS helper, and writes `~/.config/git/allowed_signers` (every signing key on the account). It changes nothing on a Mac that's set up.

## Setup, once per Mac

`chezmoi apply` runs the script. Be at the Mac with the screen unlocked; the one-time codes are copied to the clipboard.

1. **Browser:** sign in to GitHub as <github-user> and approve GitHub CLI. On a new Mac this also lets `gh` add keys.
2. **New Mac only, browser again:** after adding the key, `gh` gives that permission back.
3. **New Mac only:** GitHub's SSH keys page opens. Keep both **Secure Enclave (<this Mac>)** keys, delete keys you no longer use (such as old Macs'), and check that **Flag unsigned commits as unverified** is on.

To run the script again outside an apply:

```sh
chezmoi execute-template <"$(chezmoi source-path)/.chezmoiscripts/run_onchange_after_60-github.sh.tmpl" | /bin/bash
```

## Check

```sh
ssh -T git@github.com        # Hi <github-user>! You've successfully authenticated...
gh auth status               # Logged in (keyring); the token expires and refreshes
git log -1 --show-signature  # after a commit: Good "git" signature ... ECDSA-SK
sc_auth list-ctk-identities  # one p-256-ne key labelled github, protection none
```

## Replace the key

You only need to if you suspect a problem. Nothing needs rotating on a schedule: the key can't be copied, and `gh` renews its own token.

1. `sc_auth list-ctk-identities`, then `sc_auth delete-ctk-identity -h <hash>` for the `github` key.
2. `rm ~/.ssh/id_ecdsa_sk_github ~/.ssh/id_ecdsa_sk_github.pub`
3. Run the script (above). It makes a new key and adds it.
4. On the [SSH keys page](https://github.com/settings/keys), delete the old key's two entries.

`sc_auth` shows a **Valid To** date a year after the key was made. It's the date of a certificate that SSH doesn't use. Reports say signing keeps working after it ([Evan Pratten](https://ewpratten.com/blog/ssh-secure-enclave/)); not tested here. If signing ever fails after that date, replace the key as above.

## A lost or compromised Mac

From another device, signed in to GitHub with a passkey:

1. On the [SSH keys page](https://github.com/settings/keys), delete that Mac's two **Secure Enclave** entries.
2. Under [Authorized OAuth Apps](https://github.com/settings/applications), revoke **GitHub CLI**. This signs `gh` out on every Mac; run the script on the others to sign in again.
3. Check the [security log](https://github.com/settings/security-log), and each repo's deploy keys and webhooks.

Commits it pushed before step 1 stay Verified, so review recent ones.

## After resetting this Mac

The old key is gone with the reset, so delete its entries on the SSH keys page. The setup above makes and adds a new one.
