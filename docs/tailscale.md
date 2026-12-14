# Tailscale on the Mac

Tailscale lets this Mac reach the servers on my tailnet (`tailscale ssh <user>@<host>`). Connections go one way, from this Mac out: nothing on the tailnet can connect in (shields up, below).

## Decisions

- **Standalone app** (the `tailscale-app` cask in `home/.chezmoidata/packages.yaml`), not the Mac App Store app or the open-source `tailscaled`. Tailscale recommends it ([three ways to run Tailscale on macOS](https://tailscale.com/kb/1065/macos-variants)): full CLI, no Apple ID, updates itself.
- **Homebrew only installs it**; the app updates itself. Its installer is a `.pkg`, so the apply asks for your Mac password.
- **No settings in the repo.** Tailscale's preference keys act as organisation policies that lock the matching settings ([system policies](https://tailscale.com/kb/1315/mdm-keys)), so settings are made in the app.
- **Shields up**: this Mac refuses all incoming tailnet connections.

## Rules

- Install only one variant of Tailscale; two can stop the extension from launching. To switch, delete `Tailscale.app`, empty the Bin and restart first.
- Don't connect another VPN while Tailscale is connected; most VPNs block its traffic ([Tailscale alongside other VPNs](https://tailscale.com/kb/1105/other-vpns)).

## Setup, once per Mac

The apply installs the app, which also puts the `tailscale` command in `/usr/local/bin` and opens Tailscale. Then:

1. **Tailscale opens** and asks to load its system extension. If it didn't open, open it from Applications.
2. **Approve the extension:** **System Settings → General → Login Items & Extensions → Network Extensions (ⓘ)**. Turn on **Tailscale Network Extension** and confirm with Touch ID. If asked to add a VPN configuration, click **Allow** ([system extension](https://tailscale.com/kb/1340/macos-sysext)).
3. **Log in:** Tailscale icon in the menu bar → **Log in**, and finish in the browser.
4. **Start on login:** Tailscale menu → **Settings** → turn on **Start on login**.
5. **Shields up:** in a new terminal, `tailscale set --shields-up`.

## Check

- `tailscale status` lists this Mac and your other devices.
- `tailscale debug prefs | grep ShieldsUp` shows `"ShieldsUp": true`.
- In the Tailscale menu, **Allow incoming connections** is off.
- `systemextensionsctl list` shows Tailscale's network extension as `[activated enabled]`.

## Remove

Removing it from `packages.yaml` doesn't uninstall it. Follow [Uninstall Tailscale](https://tailscale.com/kb/1069/uninstall): drag `Tailscale.app` to the Bin and confirm removing the system extension, then remove the VPN configuration, files and Keychain entries it lists, and `sudo rm /usr/local/bin/tailscale`.

## After resetting this Mac

The reinstalled app joins the tailnet as a new device with `-1` added to its name, and the old one shows as offline. In the [admin console](https://login.tailscale.com/admin/machines), remove the old device, then rename the new one to drop the `-1`.
