#!/bin/zsh --no-rcs

####################################################################################################
#
# Adobe Acrobat Uninstaller
#
####################################################################################################
#
# Description
#
#   Script to uninstall the unified Adobe Acrobat from macOS.
#   A restart may be required after uninstall to fully unload Adobe background components
#   and ensure Acrobat is completely removed.
#
####################################################################################################
#
# HISTORY
#
#   Version 1.0.0, 12.17.2026, Mike Fredette (@beatlemike)
#
####################################################################################################

####################################################################################################
#
# Global Variables
#
####################################################################################################

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Acrobat
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Acrobat app and the RemoverTool tucked inside it
acrobat_app="/Applications/Adobe Acrobat DC/Adobe Acrobat.app"
remover_tool="$acrobat_app/Contents/Helpers/Acrobat Uninstaller.app/Contents/Library/LaunchServices/com.adobe.Acrobat.RemoverTool"

# Temp file to catch whatever the RemoverTool spits out
tool_output="/tmp/acrobat_removal_output.log"

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Cleanup Paths
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# System-level leftovers the RemoverTool tends to miss
system_paths=(
	"/Library/Application Support/Adobe/Acrobat"
	"/Library/Application Support/Adobe/Reader"
	"/Library/Application Support/Adobe/MACPDFM"
	"/Library/Application Support/Adobe/Adobe PDF"
	"/Library/Application Support/Adobe/WebExtnUtils"
	"/Library/Application Support/Adobe/HelpCfg"
	"/Library/Application Support/Adobe/ARMDC"
	"/Library/Application Support/Adobe/ARMNext"
	"/Library/Internet Plug-Ins/AdobePDFViewer.plugin"
	"/Library/Internet Plug-Ins/AdobePDFViewerNPAPI.plugin"
	"/Library/Internet Plug-Ins/AdobePDFViewerFF.plugin"
	"/Library/Application Support/Mozilla/NativeMessagingHosts/com.adobe.acrobat.firefox_native_message.json"
	"/Library/Google/Chrome/NativeMessagingHosts/com.adobe.acrobat.chrome_webcapture.json"
	"/Library/Preferences/com.adobe.acrobat.pdfviewer.plist"
	"/Library/Preferences/com.adobe.Acrobat.Pro.plist"
	"/Library/Preferences/com.adobe.ARMDC.plist"
	"/Library/Application Support/Microsoft/Office365/User Content.localized/Startup/Word/linkCreation.dotm"
	"/Library/Application Support/Microsoft/Office365/User Content.localized/Startup/Excel/AcrobatExcelAddin.xlam"
	"/Library/Application Support/Microsoft/Office365/User Content.localized/Startup/Powerpoint/SaveAsAdobePDF.ppam"
	"/Library/Automator/Save as Adobe PDF.action"
	"/Library/PDF Services/Save as Adobe PDF.app"
)

# User-level leftovers (relative to the logged in user's home folder)
user_paths=(
	"Library/Application Support/Adobe/Acrobat"
	"Library/Application Support/Adobe/Reader"
	"Library/Application Support/Adobe/com.adobe.ARMDCHelper"
	"Library/Caches/Acrobat"
	"Library/Caches/com.adobe.Reader"
	"Library/Preferences/com.adobe.Acrobat.Pro.plist"
	"Library/Preferences/com.adobe.Reader.plist"
	"Library/Preferences/com.adobe.ARMDC.plist"
	"Library/Preferences/com.adobe.acrobat_webcapture.plist"
	"Library/Preferences/com.adobe.Acrobat.Uninstaller.plist"
	"Library/Preferences/com.adobe.AdobeAcroCEFHelper.plist"
	"Library/Preferences/com.adobe.AdobeRdrCEFHelper.plist"
	"Library/Preferences/com.adobe.distillerDC.plist"
	"Library/Preferences/com.adobe.Synchronizer.DC.plist"
	"Library/Application Support/Google/Chrome/External Extensions/efaidnbmnnnibpcajpcglclefindmkaj.json"
	"Library/Application Support/Google/Chrome/External Extensions/djadjknidgpacfohfhmimdifiggegoci.json"
	"Library/Application Scripts/com.microsoft.Word/AcrobatUtils.scpt"
	"Library/Application Scripts/com.microsoft.Excel/AcrobatUtils.scpt"
	"Library/Application Scripts/com.microsoft.Powerpoint/AcrobatUtils.scpt"
	"Library/Group Containers/UBF8T346G9.Office/User Content.localized/Startup.localized/Word/linkCreation.dotm"
	"Library/Group Containers/UBF8T346G9.Office/User Content.localized/Startup.localized/Excel/SaveAsAdobePDF.xlam"
	"Library/Group Containers/UBF8T346G9.Office/User Content.localized/Startup.localized/Powerpoint/SaveAsAdobePDF.ppam"
)

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# User
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Get the logged in user and their home folder
logged_in_user=$(/usr/bin/stat -f %Su /dev/console)
user_home=$(/usr/bin/dscl . -read "/Users/$logged_in_user" NFSHomeDirectory | /usr/bin/awk '{print $2}')

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Logging
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Use the user's Logs folder if someone's logged in, otherwise the system Logs folder
if [[ -z "$logged_in_user" || "$logged_in_user" == "root" || "$logged_in_user" == "loginwindow" ]]; then
	log_dir="/Library/Logs/ORG"
else
	log_dir="$user_home/Library/Logs/ORG"
fi
log_name="Adobe Acrobat Uninstaller $(/bin/date "+%Y-%m-%d %H.%M.%S").log"
logfile="$log_dir/$log_name"

####################################################################################################
#
# Functions
#
####################################################################################################

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Logging
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Logs a timestamped message to terminal
logMe() {
	local msg="$1"
	local notimestamp="$2"

	if [[ -z "$msg" || -n "$notimestamp" ]]; then
		echo "$msg"
		[[ -n "$logfile" ]] && echo "$msg" >> "$logfile"
		return
	fi

	local ts
	ts=$(date "+%b %e %T")

	echo "$ts $msg"
	[[ -n "$logfile" ]] && echo "$ts $msg" >> "$logfile"
}

# Logs a success message
logSuccess() {
	logMe "✅ $1"
}

# Logs a warning message
logWarn() {
	logMe "⚠️ $1"
}

# Logs an error message
logError() {
	logMe "❌ $1"
}

# Logs the closing banner and exits with the given code
exitScript() {
	logMe ""
	logMe "================================================================" "banner"
	if [[ "$1" -eq 0 ]]; then
		logMe " ✅ Adobe Acrobat Uninstaller Complete" "banner"
	else
		logMe " ❌ Adobe Acrobat Uninstaller Failed ($1)" "banner"
	fi
	logMe "================================================================" "banner"

	exit "$1"
}

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Adobe Output
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Strips timestamps and process prefixes off the RemoverTool's chatty output
cleanAdobeOutput() {
	/usr/bin/sed -E \
		-e 's/^[0-9]{4}-[0-9]{2}-[0-9]{2}[ T][0-9]{2}:[0-9]{2}:[0-9]{2}([.,][0-9]+)?([[:space:]]?[+-][0-9]{4})?[[:space:]]*//' \
		-e 's/^[A-Z][a-z]{2} [A-Z][a-z]{2} [ 0-9]{1,2} [0-9]{2}:[0-9]{2}:[0-9]{2}[[:space:]]*//' \
		-e 's/^com\.adobe\.Acrobat\.RemoverTool\[[0-9]+:[0-9]+\][[:space:]]*//' \
		-e 's/^AcrobatUpdaterUninstaller\[[0-9]+:[0-9]+\][[:space:]]*//' \
		-e 's/^defaults\[[0-9]+:[0-9]+\][[:space:]]*//' \
		-e 's/^[0-9]{2}:[0-9]{2}:[0-9]{2}[[:space:]]*//'
}

# Translates the cleaned RemoverTool output into friendlier log lines
prettifyAdobeOutput() {
	local line item

	cleanAdobeOutput | while IFS= read -r line; do

		# Skip blank lines
		[[ -z "$line" ]] && continue

		case "$line" in
			# Adobe talking to itself, nobody needs to see this
			"No receipt for "*|"File does not exist at path "*|"Defaults have not been changed."*)
				continue
				;;
			# More Adobe chatter about how it found the user and what it's checking
			"Trying to get User name from "*|"plist path is already instantiated"*|"url for temp-doc_file"*)
				continue
				;;
			# Adobe narrating its own updater removal step by step
			"Running in elevated mode"*|"Uninstalling ARMAgent"*|"TEMP: "*|"Checking if "*" directory is empty")
				continue
				;;
			# Add-ins that were never there to begin with
			*" not present at path "*|"Couldn't find "*" Addin at path "*)
				continue
				;;
			# Which user Adobe is cleaning up after
			"Got User name from CF APIs as : "*)
				logMe "Adobe is cleaning up for user: ${line#Got User name from CF APIs as : }"
				;;
			# Package receipts forgotten
			"Forgot package "*)
				logSuccess "Removed package receipt: ${line#Forgot package }"
				;;
			# Chrome extension removal
			"Will remove Chrome Extension files for Acrobat")
				logMe "Removing Chrome extension files for Acrobat"
				;;
			# Unified bundle check
			"Application being uninstalled is a Unified bundle.")
				logSuccess "Confirmed unified Acrobat bundle"
				;;
			# Files Adobe couldn't delete (usually because they were already gone)
			"Could not remove file at "*)
				item="${line#Could not remove file at }"
				logWarn "Adobe couldn't remove (may already be gone): ${item## }"
				;;
			# Word isn't installed so Adobe skipped its add-in
			*"Unable to determine Word Application path"*)
				logWarn "Word not found, skipped removing the Acrobat add-in from Word"
				;;
			# An Office app's settings file is missing so Adobe skipped its add-in entry
			*"Expected plist not found at "*)
				item="${line#*\[}"
				item="${item%%\]*}"
				logWarn "Office settings file not found, skipped add-in cleanup: $item"
				;;
			# Office add-ins and scripts Adobe removed
			*" successfully removed from path "*)
				logSuccess "Removed: ${line##* from path }"
				;;
			# Office add-ins Adobe swapped for blank placeholders
			"Successfully copied blank "*" at path ["*"]")
				item="${line#*\[}"
				item="${item%\]}"
				logSuccess "Replaced add-in with a blank placeholder: $item"
				;;
			# Adobe's updater (ARM) removal starting and finishing
			"ARM Uninstaller triggered"*)
				logMe "Removing the Adobe updater"
				;;
			"ARM Uninstaller Done."*)
				logSuccess "Adobe updater removed"
				;;
			# Background helpers being unloaded
			"Unloading tool "*)
				logMe "Unloading helper: ${line#Unloading tool }"
				;;
			"Unloading ARMAgent scheduler"*)
				logMe "Unloading the Adobe updater schedule"
				;;
			# acrobat:// style links handed back to macOS
			"Successfully set the default handler for "*" url scheme")
				item="${line#Successfully set the default handler for }"
				item="${item% url scheme}"
				logSuccess "Reset default app for $item:// links"
				;;
			# Items removed (peel the braces and return code off the path)
			"Removing item at path {"*"} returned 1"|"Remove item at path {"*"} returned 1")
				item="${line#*\{}"
				item="${item%\} returned 1}"
				logSuccess "Removed: $item"
				;;
			# Folders Adobe left alone since they still have stuff in them
			"Not removing non-empty directory "*)
				logWarn "Skipped non-empty directory: ${line#Not removing non-empty directory }"
				;;
			# Anything else gets logged as-is
			*)
				logMe "$line"
				;;
		esac
	done
}

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Cleanup
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Removes a file, folder, or symlink if it exists and confirms it's gone
removePathIfPresent() {
	local target_path="$1"

	# Nothing there, nothing to do
	[[ -e "$target_path" || -L "$target_path" ]] || return 0

	# Delete it and make sure it actually left
	/bin/rm -rf "$target_path"
	if [[ -e "$target_path" || -L "$target_path" ]]; then
		logWarn "Could not remove: $target_path"
	else
		logSuccess "Removed: $target_path"
	fi
}

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Notification
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Nudges the logged in user to restart with a macOS notification
showRestartNotification() {
	local user_uid

	# No one to nudge if nobody's logged in
	if [[ -z "$logged_in_user" || "$logged_in_user" == "root" || "$logged_in_user" == "loginwindow" ]]; then
		return
	fi

	# Pop the notification in the user's session
	user_uid=$(/usr/bin/id -u "$logged_in_user")
	/bin/launchctl asuser "$user_uid" /usr/bin/osascript -e 'display notification "Restart recommended to fully complete Adobe Acrobat removal." with title "Adobe Acrobat Uninstalled"'
}

####################################################################################################
#
# Do The Thing
#
####################################################################################################

/bin/mkdir -p "$log_dir"
[[ "$log_dir" == "$user_home"* ]] && /usr/sbin/chown -R "$logged_in_user" "$log_dir"
logMe ""

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Begin Log
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "================================================================" "banner"
logMe " Adobe Acrobat Uninstaller" "banner"
logMe "================================================================" "banner"
logMe ""

logSuccess "Logged in user: $logged_in_user"
logSuccess "User home: $user_home"
logMe ""

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Preflight Checks
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "----------------------------------------------------------------" "banner"
logMe " Preflight Checks" "banner"
logMe "----------------------------------------------------------------" "banner"
logMe ""

# Bail if Acrobat isn't even here
if [[ ! -d "$acrobat_app" ]]; then
	logError "Acrobat is not installed at: $acrobat_app"
	logMe "Download the Acrobat Cleaner Tool from Adobe's website if you need to remove Acrobat remnants."
	exitScript 1
fi
logSuccess "Found Acrobat: $acrobat_app"

# Bail if Adobe's RemoverTool is missing
if [[ ! -x "$remover_tool" ]]; then
	logError "Adobe RemoverTool not found: $remover_tool"
	exitScript 1
fi
logSuccess "Found Adobe RemoverTool"
logMe ""

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Adobe RemoverTool
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "----------------------------------------------------------------" "banner"
logMe " Running Adobe RemoverTool" "banner"
logMe "----------------------------------------------------------------" "banner"
logMe ""

# Let Adobe take the first swing and save its output for later
"$remover_tool" "$acrobat_app" > "$tool_output" 2>&1
exit_code=$?

# Report how Adobe's tool did
if [[ "$exit_code" -eq 0 ]]; then
	logSuccess "Adobe RemoverTool finished with exit code: $exit_code"
else
	logError "Adobe RemoverTool finished with exit code: $exit_code"
fi

# Translate whatever the RemoverTool said into our log
if [[ -s "$tool_output" ]]; then
	prettifyAdobeOutput < "$tool_output"
fi
logMe ""

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Additional Cleanup
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "----------------------------------------------------------------" "banner"
logMe " Additional Cleanup" "banner"
logMe "----------------------------------------------------------------" "banner"
logMe ""

# Sweep up system-level leftovers
logMe "Cleaning system-level leftovers"
for cleanup_path in "${system_paths[@]}"; do
	removePathIfPresent "$cleanup_path"
done

# Pluck just the Acrobat extension out of Firefox's system-wide sideload folder
for xpi_path in "/Library/Application Support/Mozilla/Extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}"/web2pdfextension*@acrobat.adobe.com.xpi(N); do
	removePathIfPresent "$xpi_path"
done

# Sweep up the logged in user's leftovers if there's a real user with a home folder
if [[ -n "$logged_in_user" && "$logged_in_user" != "root" && "$logged_in_user" != "loginwindow" && -d "$user_home" ]]; then
	logMe "Cleaning user-level leftovers for: $logged_in_user"
	for cleanup_path in "${user_paths[@]}"; do
		removePathIfPresent "$user_home/$cleanup_path"
	done

	# Pluck the Acrobat extension out of the user's sideload folder and every Firefox profile
	for xpi_path in \
		"$user_home/Library/Application Support/Mozilla/Extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}"/web2pdfextension*@acrobat.adobe.com.xpi(N) \
		"$user_home/Library/Application Support/Firefox/Profiles"/*/extensions/web2pdfextension*@acrobat.adobe.com.xpi(N); do
		removePathIfPresent "$xpi_path"
	done
else
	logWarn "No logged in user home folder found, skipping user cleanup"
fi
logMe ""

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Final Status
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "----------------------------------------------------------------" "banner"
logMe " Final Status" "banner"
logMe "----------------------------------------------------------------" "banner"
logMe ""

# Tell it like it is
if [[ "$exit_code" -eq 0 ]]; then
	logSuccess "Acrobat removal completed successfully"
	logMe "A restart is recommended to fully unload Adobe background components and complete removal."
else
	logError "Acrobat removal finished with errors from Adobe RemoverTool"
	logWarn "Additional cleanup steps were still attempted"
	logMe "A restart is recommended before testing or reinstalling Acrobat."
fi

# Either way, a restart is a good idea
showRestartNotification

####################################################################################################
#
# Exit
#
####################################################################################################

# Toss the temp output file
/bin/rm -f "$tool_output"

exitScript "$exit_code"