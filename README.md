# Unauthorised App Removal

A macOS agent that finds apps your policy doesn't allow and **reports, quits or deletes** them.

It runs all the time as a LaunchDaemon, and you control it entirely from your MDM with a configuration profile. There's no console, no server and no per-Mac setup.

**[Download the latest release](https://github.com/MDMMagic/Unauthorised_App_Removal/releases/latest)** · **[Read the documentation](https://github.com/MDMMagic/Unauthorised_App_Removal/wiki)**

---

## What it does

You decide:

- **which apps are blocked**: by app name, bundle identifier (wildcards allowed) or developer Team ID
- **what happens to them**: `report`, `kill` or `delete`, as a default with optional per-app overrides
- **how often it looks**: running apps every 2 seconds and installed apps every hour by default, and you can change both

| Action | Blocked app is running | Blocked app is installed but not running |
|---|---|---|
| `report` | Logged | Logged |
| `kill` | Quit | Left alone |
| `delete` | Quit, then the app and its data are removed | The app and its data are removed |

## Features

- **Managed from your MDM.** Works with Jamf Pro (a custom schema form is included), Microsoft Intune, and any MDM that can deploy a custom profile. Profile changes are applied within seconds.
- **Hard to get around.** Matching by bundle ID or Team ID means renaming an app doesn't help. Spotlight finds copies in Downloads, on the Desktop and anywhere else on disk.
- **Thorough clean-up.** `delete` removes the app's launch items and helpers, and its data **for every user on the Mac**.
- **Safe by design.** System folders, shared folders, and users' home and Library folders are never deleted.
- **Tells the user.** A clear message with the app's icon appears when something is quit or removed.
- **Menu-bar viewer.** Shows the person at the Mac which apps are blocked.
- **Reports back.** You get a log file, the unified log, and a Jamf extension attribute you can build smart groups from.
- **Privacy access for the agent only.** Full Disk Access and App Management are granted to the signed agent alone.
- **Native and signed.** A universal Swift binary in a signed, notarised package.

## Quick start

1. Download the package and the privacy profile from the [latest release](https://github.com/MDMMagic/Unauthorised_App_Removal/releases/latest).
2. In your MDM, deploy:
   - a **settings profile** for the domain `com.mdmmagic.unauthorisedappremoval`, which holds your blocklist
   - the **privacy profile**
   - the **package**
3. Start with `Action` set to `report`, check what would be affected, then switch to `kill` or `delete`.

A minimal settings profile payload looks like this:

```xml
<key>Action</key>
<string>kill</string>
<key>BlockedApplications</key>
<array>
    <dict>
        <key>BundleIdentifier</key>
        <string>com.philandro.anydesk</string>
        <key>Action</key>
        <string>delete</string>
    </dict>
    <dict>
        <key>TeamIdentifier</key>
        <string>JWBJ5GXYC3</string>
    </dict>
    <string>uTorrent</string>
</array>
```

For step-by-step guides, see the wiki:

- [Getting Started](https://github.com/MDMMagic/Unauthorised_App_Removal/wiki/Getting-Started)
- [Deploying with Jamf Pro](https://github.com/MDMMagic/Unauthorised_App_Removal/wiki/Deploying-with-Jamf-Pro)
- [Deploying with Microsoft Intune](https://github.com/MDMMagic/Unauthorised_App_Removal/wiki/Deploying-with-Microsoft-Intune)
- [Deploying with Other MDMs](https://github.com/MDMMagic/Unauthorised_App_Removal/wiki/Deploying-with-Other-MDMs)
- [Blocking Apps](https://github.com/MDMMagic/Unauthorised_App_Removal/wiki/Blocking-Apps)
- [Settings Reference](https://github.com/MDMMagic/Unauthorised_App_Removal/wiki/Settings-Reference)
- [Troubleshooting](https://github.com/MDMMagic/Unauthorised_App_Removal/wiki/Troubleshooting)

## Requirements

- macOS 13 or later (Apple silicon or Intel)
- An MDM that can deploy configuration profiles and packages

## Support

See [Support](https://github.com/MDMMagic/Unauthorised_App_Removal/wiki/Support) in the wiki, or [open an issue](https://github.com/MDMMagic/Unauthorised_App_Removal/issues).
