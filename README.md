# Unauthorised App Removal

A macOS bash script for detecting and removing policy-prohibited applications. Designed for deployment via MDM (Jamf, Intune, etc.) and integrates with [SwiftDialog](https://github.com/swiftDialog/swiftDialog) to notify the logged-in user during remediation.

---

## What it does

1. **Detects** any application from a configurable blocklist across `/Applications`, `~/Applications`, and via Spotlight fallback.
2. **Notifies** the user with a SwiftDialog prompt listing the apps being removed (gracefully skips if SwiftDialog is not installed).
3. **Removes** each app completely — bundle, caches, logs, preferences, saved state, containers, cookies, WebKit data, and LaunchAgent/LaunchDaemon entries.
4. **Confirms** remediation with a completion dialog and logs every action to `/var/log/unauthorised_app_removal.log`.

---

## Requirements

| Requirement | Notes |
|---|---|
| macOS | Tested on macOS 13+ |
| bash 3.2+ | Included with macOS |
| Root / sudo | Required for system-level cleanup (LaunchDaemons, `/Library`) |
| [SwiftDialog](https://github.com/swiftDialog/swiftDialog) | Optional — user notifications are skipped if not present at `/usr/local/bin/dialog` |

---

## Configuration

Edit the `UNAUTHORISED_APPS` array near the top of the script to match your organisation's policy:

```bash
UNAUTHORISED_APPS=(
    "AnyDesk"
    "TeamViewer"
    "uTorrent"
    "BitTorrent"
    "Handbrake"
    "VLC"
)
```

Use the exact application name as it appears in the `.app` bundle (without the `.app` extension).

---

## Usage

### Run manually (with root for full cleanup)

```bash
sudo bash unauthorised_app_removal.sh
```

### Deploy via Jamf Pro

1. Upload the script to **Jamf Pro > Settings > Computer Management > Scripts**.
2. Create a **Policy** targeting the relevant scope (e.g. Smart Group for affected devices).
3. Set the trigger to **Recurring Check-In** or **Enrollment Complete**.
4. Ensure SwiftDialog is pre-installed if user notifications are required.

### Deploy via Microsoft Intune

1. Upload as a **macOS Shell Script** in **Intune > Devices > macOS > Shell scripts**.
2. Set **Run script as signed-in user** to **No** (runs as root for full cleanup).
3. Assign to the relevant device group.

---

## Logging

All actions are appended to `/var/log/unauthorised_app_removal.log`:

```
2025-11-14 09:32:01  === Unauthorised App Removal started ===
2025-11-14 09:32:01  Found unauthorised app: AnyDesk at /Applications/AnyDesk.app
2025-11-14 09:32:02  Removing: AnyDesk (path: /Applications/AnyDesk.app, bundle: com.anydesk.anydeskapp)
2025-11-14 09:32:02    Deleted app bundle: /Applications/AnyDesk.app
2025-11-14 09:32:02    Deleted: /Users/dan/Library/Application Support/AnyDesk
2025-11-14 09:32:02    Done removing: AnyDesk
2025-11-14 09:32:02  === Unauthorised App Removal complete ===
```

---

## What gets removed

For each detected app the script removes:

- `.app` bundle
- `~/Library/Application Support/<app>`
- `~/Library/Caches/<app>`
- `~/Library/Logs/<app>`
- `~/Library/Saved Application State/<bundle>.savedState`
- `~/Library/Containers/<bundle>`
- `~/Library/Group Containers/<bundle>`
- `~/Library/Cookies/<bundle>.binarycookies`
- `~/Library/WebKit/<bundle>`
- `~/Library/Preferences/<bundle>*.plist`
- `~/Library/LaunchAgents/<bundle>*`
- `/Library/Application Support/<app>` *(root only)*
- `/Library/Caches/<app>` *(root only)*
- `/Library/LaunchAgents/<bundle>*` *(root only, unloaded via launchctl)*
- `/Library/LaunchDaemons/<bundle>*` *(root only, unloaded via launchctl)*
- `/Library/Preferences/<bundle>*.plist` *(root only)*

---

## License

See [LICENSE](LICENSE).

---

<a href="https://buymeacoffee.com/mdmmagic" target="_blank"><img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy Me A Coffee" height="41" width="174"></a>
