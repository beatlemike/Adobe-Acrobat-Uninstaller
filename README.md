<img src="Uninstall%20Acrobat%20Icon.png" alt="Uninstall Acrobat" width="128">

# Adobe Acrobat Uninstaller
![platform][platform-Jamf-shield] ![language][language-zshell-shield]

**macOS** script for use in **Jamf** that uninstalls the unified **Adobe Acrobat** application using Adobe's built-in RemoverTool, followed by an extended cleanup of system and user-level remnants.

---

## Script Overview

| Script | Uses Adobe RemoverTool | System Cleanup | User Cleanup | Prettified Output | Restart Notification |
|--------|------------------------|----------------|--------------|-------------------|----------------------|
| [Adobe Acrobat Uninstaller](Adobe%20Acrobat%20Uninstaller.zsh) | ✅ | ✅ | ✅ | ✅ | ✅ |

---

## Table of Contents

- [What It Does](#what-it-does)
- [Where It Looks](#where-it-looks)
- [How It Works](#how-it-works)
- [Usage](#usage)
- [Notes for Developers](#notes-for-developers)

---

## What It Does

- Verifies Acrobat is installed before attempting removal
- Uses Adobe's native `RemoverTool`
- Parses and prettifies RemoverTool output
- Removes support files, preferences, browser plugins, and Office add-ins not handled by the RemoverTool
- Removes user caches, preferences, Chrome extension stubs, and Office scripts for the currently logged-in user
- Removes only the Acrobat Firefox extension (system-wide, user sideload, and Firefox profiles), leaving other Firefox extensions alone
- Logs every step to the terminal and to a log file
- Sends a restart notification to the user on completion

---

## Where It Looks

**Adobe RemoverTool:**
```
/Applications/Adobe Acrobat DC/Adobe Acrobat.app/Contents/Helpers/Acrobat Uninstaller.app/Contents/Library/LaunchServices/com.adobe.Acrobat.RemoverTool
```

**System-level paths cleaned** (full list in the `system_paths` array)**:**
- `/Library/Application Support/Adobe/`
- `/Library/Internet Plug-Ins/`
- `/Library/Google/Chrome/NativeMessagingHosts/`
- `/Library/Application Support/Mozilla/`
- `/Library/Preferences/`
- `/Library/Application Support/Microsoft/Office365/`
- `/Library/Automator/`
- `/Library/PDF Services/`

**User paths cleaned** (logged-in user only, full list in the `user_paths` array)**:**
- `~/Library/Application Support/Adobe/`
- `~/Library/Caches/`
- `~/Library/Preferences/`
- `~/Library/Application Support/Google/Chrome/External Extensions/`
- `~/Library/Application Scripts/`
- `~/Library/Group Containers/UBF8T346G9.Office/`
- `~/Library/Application Support/Mozilla/Extensions/`
- `~/Library/Application Support/Firefox/Profiles/*/extensions/`

**Acrobat Firefox extension file removed (only this file, from each Firefox location above):**
```
web2pdfextension*@acrobat.adobe.com.xpi
```

**Log file:**
```
~/Library/Logs/ORG/Adobe Acrobat Uninstaller <date>.log
```
Falls back to `/Library/Logs/ORG/` when no user is logged in.

---

## How It Works

1. **Preflight Checks**
   - Confirms the Acrobat app bundle exists
   - Confirms the RemoverTool binary is present
   - Exits early with a log message if either check fails

2. **Run Adobe RemoverTool**
   - Executes the RemoverTool against the app bundle, capturing all output to a temporary log:
     ```
     /tmp/acrobat_removal_output.log
     ```

3. **Prettify RemoverTool Output**
   - Strips timestamps, PID prefixes, and process name prefixes via `cleanAdobeOutput` for readability and review in an MDM
   - `prettifyAdobeOutput` hides Adobe's internal chatter (missing receipts, unchanged defaults, user lookups, empty-folder checks) and rewrites meaningful events (package receipts, removed paths, Office add-ins, updater removal, unloaded helpers) into plain-English log lines

4. **Additional Cleanup**
   - Loops through the `system_paths` and `user_paths` arrays, removing anything the RemoverTool missed via `removePathIfPresent`
   - Removes the Acrobat Firefox extension file from the system-wide, user sideload, and Firefox profile locations
   - User cleanup is skipped if no user is logged in (`root` or `loginwindow`) or if a home directory cannot be found (for use by an MDM)

5. **Restart Notification**
   - Delivers an `osascript` notification to the logged-in user recommending a restart

6. **Exit**
   - Exits with the RemoverTool's exit code
   - Cleans up the temp log before exiting

---

## Usage

Intended to be deployed as a Jamf policy:

- Must be run as `root` — no Jamf script parameters required
- Requires an active logged-in user for user cleanup and the restart notification, system-level cleanup runs regardless
- If Acrobat has already been removed but remnants remain, use Adobe's standalone Acrobat Cleaner Tool

---

## Notes for Developers

- Built on the macOS Script Template; logging goes through `logMe`, `logSuccess`, `logWarn`, and `logError`, and all exits go through `exitScript`
- The logged-in user is found in Global Variables with `stat -f %Su /dev/console`, and their home folder with `dscl`
- To add or remove a cleanup path, add or delete a line in the `system_paths` or `user_paths` array (`user_paths` entries are relative to the user's home folder)
- RemoverTool output is noisy, `cleanAdobeOutput` and `prettifyAdobeOutput` normalize it without losing meaningful info; new Adobe messages can be translated by adding a line to the `case` block in `prettifyAdobeOutput`
- No Jamf script parameters are used

[platform-Jamf-shield]: https://img.shields.io/badge/platform-Jamf-blue  
[language-zshell-shield]: https://img.shields.io/badge/language-zshell-green