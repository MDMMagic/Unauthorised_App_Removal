#!/bin/bash

# unauthorised_app_removal.sh
# Detects and removes unauthorised applications from macOS, with SwiftDialog user notification.

# ─────────────────────────────────────────────────────────────
# CONFIGURATION — edit this list to match your policy
# ─────────────────────────────────────────────────────────────
UNAUTHORISED_APPS=(
    "AnyDesk"
    "uTorrent"
    "BitTorrent"
    "Cisco Secure Client"
)

# Extra system-level paths to remove per app (requires root).
# Key = app name, value = space-separated list of paths.
declare -A APP_EXTRA_PATHS
APP_EXTRA_PATHS["Cisco Secure Client"]="/opt/cisco /Library/Application\ Support/Cisco /private/var/db/receipts"
# ─────────────────────────────────────────────────────────────

DIALOG="/usr/local/bin/dialog"
LOG_FILE="/var/log/unauthorised_app_removal.log"
FOUND_APPS=()

# ─── Logging ──────────────────────────────────────────────────
log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S')  $*" | tee -a "$LOG_FILE"
}

# ─── Resolve bundle ID from an .app path ──────────────────────
get_bundle_id() {
    local app_path="$1"
    defaults read "${app_path}/Contents/Info" CFBundleIdentifier 2>/dev/null
}

# ─── Find app across common install locations ─────────────────
find_app_path() {
    local app_name="$1"
    local candidates=(
        "/Applications/${app_name}.app"
        "/Applications/${app_name}/${app_name}.app"
        "${HOME}/Applications/${app_name}.app"
    )
    for path in "${candidates[@]}"; do
        [[ -d "$path" ]] && echo "$path" && return 0
    done
    # Check one level of subdirectories under /Applications (e.g. /Applications/Cisco/Cisco Secure Client.app)
    local nested
    nested=$(find /Applications -maxdepth 2 -name "${app_name}.app" -type d 2>/dev/null | head -1)
    [[ -n "$nested" ]] && echo "$nested" && return 0
    # Fallback: use mdfind for Spotlight lookup
    mdfind -onlyin /Applications "kMDItemKind == 'Application' && kMDItemDisplayName == '${app_name}'" 2>/dev/null | head -1
}

# ─── Remove all traces of an app ─────────────────────────────
remove_app() {
    local app_name="$1"
    local app_path="$2"
    local bundle_id
    bundle_id=$(get_bundle_id "$app_path")

    log "Removing: ${app_name} (path: ${app_path}, bundle: ${bundle_id:-unknown})"

    # Kill any running processes
    if [[ -n "$bundle_id" ]]; then
        pkill -f "$bundle_id" 2>/dev/null
    fi
    pkill -f "${app_name}" 2>/dev/null

    # Remove the .app bundle
    rm -rf "$app_path"
    log "  Deleted app bundle: ${app_path}"

    # Per-user traces
    local user_library="${HOME}/Library"
    local locations=(
        "${user_library}/Application Support/${app_name}"
        "${user_library}/Application Support/${bundle_id}"
        "${user_library}/Caches/${app_name}"
        "${user_library}/Caches/${bundle_id}"
        "${user_library}/Logs/${app_name}"
        "${user_library}/Logs/${bundle_id}"
        "${user_library}/Saved Application State/${bundle_id}.savedState"
        "${user_library}/Containers/${bundle_id}"
        "${user_library}/Group Containers/${bundle_id}"
        "${user_library}/Cookies/${bundle_id}.binarycookies"
        "${user_library}/WebKit/${bundle_id}"
    )

    for loc in "${locations[@]}"; do
        if [[ -e "$loc" ]]; then
            rm -rf "$loc"
            log "  Deleted: ${loc}"
        fi
    done

    # Per-user preference files
    find "${user_library}/Preferences" -maxdepth 1 \
        \( -name "${bundle_id}*.plist" -o -name "*${app_name}*.plist" \) \
        -exec rm -f {} + 2>/dev/null
    log "  Deleted preference files for: ${app_name}"

    # Per-user LaunchAgents
    if [[ -n "$bundle_id" ]]; then
        find "${user_library}/LaunchAgents" -maxdepth 1 \
            -name "${bundle_id}*" -exec rm -f {} + 2>/dev/null
    fi

    # System-level traces (requires root)
    if [[ $EUID -eq 0 ]]; then
        local sys_locations=(
            "/Library/Application Support/${app_name}"
            "/Library/Application Support/${bundle_id}"
            "/Library/Caches/${app_name}"
            "/Library/Caches/${bundle_id}"
        )
        for loc in "${sys_locations[@]}"; do
            if [[ -e "$loc" ]]; then
                rm -rf "$loc"
                log "  Deleted (system): ${loc}"
            fi
        done

        # System LaunchAgents / LaunchDaemons
        if [[ -n "$bundle_id" ]]; then
            for plist_dir in /Library/LaunchAgents /Library/LaunchDaemons; do
                find "$plist_dir" -maxdepth 1 -name "${bundle_id}*" | while read -r plist; do
                    launchctl bootout system "$plist" 2>/dev/null
                    rm -f "$plist"
                    log "  Removed launch item: ${plist}"
                done
            done
        fi

        # System preference files
        if [[ -n "$bundle_id" ]]; then
            find /Library/Preferences -maxdepth 1 \
                -name "${bundle_id}*.plist" -exec rm -f {} + 2>/dev/null
        fi

        # App-specific extra paths
        if [[ -n "${APP_EXTRA_PATHS[$app_name]+x}" ]]; then
            IFS=' ' read -ra extra_paths <<< "${APP_EXTRA_PATHS[$app_name]}"
            for extra in "${extra_paths[@]}"; do
                if [[ -e "$extra" ]]; then
                    rm -rf "$extra"
                    log "  Deleted (extra): ${extra}"
                fi
            done
        fi
    fi

    log "  Done removing: ${app_name}"
}

# ─── SwiftDialog helpers ──────────────────────────────────────
check_dialog() {
    if [[ ! -x "$DIALOG" ]]; then
        log "SwiftDialog not found at ${DIALOG} — skipping UI prompt"
        return 1
    fi
    return 0
}

show_remediation_dialog() {
    local app_list_md=""
    for app in "${FOUND_APPS[@]}"; do
        app_list_md+="- ${app}  \n"
    done

    "$DIALOG" \
        --title "Unauthorised Applications Found" \
        --message "The following **unauthorised applications** have been detected on this device and are being removed:\n\n${app_list_md}\nPlease wait while remediation completes. Do not reopen these applications." \
        --icon "warning" \
        --overlayicon "warning" \
        --button1text "OK" \
        --messagefont "size=13" \
        --width 560 \
        --height 340 \
        --moveable \
        --quitkey k \
        &>/dev/null &
    DIALOG_PID=$!
}

close_dialog() {
    if [[ -n "$DIALOG_PID" ]]; then
        disown "$DIALOG_PID" 2>/dev/null
        kill "$DIALOG_PID" 2>/dev/null
    fi
}

show_complete_dialog() {
    "$DIALOG" \
        --title "Remediation Complete" \
        --message "All unauthorised applications have been successfully removed.\n\nPlease contact IT if you need assistance." \
        --icon "SF=checkmark.seal.fill,colour=green" \
        --button1text "OK" \
        --messagefont "size=13" \
        --width 480 \
        --height 280 \
        --moveable \
        &>/dev/null
}

# ─── Main ─────────────────────────────────────────────────────
main() {
    log "=== Unauthorised App Removal started ==="

    # 1. Detect installed unauthorised apps
    for app_name in "${UNAUTHORISED_APPS[@]}"; do
        app_path=$(find_app_path "$app_name")
        if [[ -n "$app_path" ]]; then
            log "Found unauthorised app: ${app_name} at ${app_path}"
            FOUND_APPS+=("$app_name")
        fi
    done

    if [[ ${#FOUND_APPS[@]} -eq 0 ]]; then
        log "No unauthorised applications found. Exiting."
        exit 0
    fi

    log "Unauthorised apps detected: ${FOUND_APPS[*]}"

    # 2. Notify the user via SwiftDialog
    DIALOG_PID=""
    if check_dialog; then
        show_remediation_dialog
    fi

    # 3. Remove each found app
    for app_name in "${FOUND_APPS[@]}"; do
        app_path=$(find_app_path "$app_name")
        [[ -n "$app_path" ]] && remove_app "$app_name" "$app_path"
    done

    # 4. Close remediation dialog and show completion
    close_dialog
    if check_dialog; then
        show_complete_dialog
    fi

    log "=== Unauthorised App Removal complete ==="
    exit 0
}

main "$@"
