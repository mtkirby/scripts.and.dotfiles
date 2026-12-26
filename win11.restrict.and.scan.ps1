<#
.SYNOPSIS
    VERSION 2026-12-26

    Keeps a Windows 11 PC used by non-technical person who is a target of scams
    and malware. Task Scheduler runs it every day at 20:00 (full virus scans
    on Fridays, quick ones otherwise), and the Start menu entry "My OS
    Refresher" runs it any time. Each run:
    - Locks down Chrome and Edge: CIS policies, an extension allowlist, no
      site notifications (the "your PC is infected, call this number"
      lure), risky downloads blocked, remote access sites blocked.
    - Locks down Windows and Office: CIS settings, 16 Defender attack surface
      reduction rules, Controlled folder access, SmartScreen, memory
      integrity and LSA protection, firewall, UAC, DNS over HTTPS, and risky
      file types that open in Notepad instead of running.
    - Undoes what scams and malware change: removes Quick Assist and remote
      access programs (AnyDesk, TeamViewer...), proxy settings, hosts file
      entries and Defender exclusions that aren't approved.
    - Updates Windows, Office, Chrome, Edge, Store apps, winget and
      Chocolatey packages. Chrome and Edge ask to be relaunched after an
      update, then relaunch by themselves an hour later.
    - Scans with Defender and Emsisoft, and checks disks, BitLocker, startup
      entries, and unsigned programs and drivers. On Fridays also Microsoft
      Safety Scanner, and checks Windows' own files (DISM, sfc, chkdsk).
    - Reports: a dated report and log in C:\ProgramData\win11.restrict.and.scan.
      When there's a problem or a restart is needed (or it was started from
      the Start menu), the report opens in Notepad with a plain-words
      message saying whether to send it to the helper and whether to
      restart. It never restarts the PC by itself, and the registry values
      it changes are saved to an undo file (.reg). Also a list of the
      installed software as CPEs, for OpenCVE.

.DESCRIPTION
    Every step runs even if an earlier one fails; the summary at the end lists what failed.

    1. patchmssigs:       update Microsoft Defender signatures
    2. restorepoint:      one System Restore point before the changes below.
                          If Windows already made one in the last 24 hours, that
                          is noted and the run continues. The script never
                          restarts the PC. When a restart is actually needed, a
                          window pops up at the end and says so.
    3. Hardening, re-applied every run so nothing drifts:
       - cis-chrome:      Chrome policies (CIS Google Chrome Benchmark v3.0.0), the
                          extension allowlist, the JavaScript optimizer allowlist,
                          Adblock Plus's allowlist of sites
                          (adblockplus.allowlist.txt on GitHub, as a filter
                          list), and Chrome Remote Desktop blocked. Against scam pages:
                          the remote access programs' sites blocked (see
                          remotetools),
                          notifications blocked for every site, pop-ups
                          allowed for $PopupsAllowedSites (Outlook.com) and
                          otherwise blocked unless the person allows a site,
                          malicious downloads blocked, PDFs kept in
                          Chrome's own viewer (not Acrobat), search
                          locked to Google and startup to a New Tab (obeyed
                          only on a managed PC). An installed extension
                          that is not approved is removed. A failure only if a
                          copy could not be removed.
       - edge:            Edge's Scareware blocker on, and the same
                          notification, pop-up, download and site blocks, and
                          PDFs in its own viewer, as Chrome. An extension
                          allowlist ($ApprovedEdgeExtensions): Edge disables
                          every other extension (they aren't deleted). The
                          same Adblock Plus allowlist as Chrome.
       - cis-services:    unneeded services disabled
       - quickassist:     Quick Assist removed (the app, the provisioned package
                          and the Windows capability). Noted when it was
                          installed. A failure only if a copy could not be removed.
       - remotetools:     AnyDesk, TeamViewer, RustDesk, UltraViewer, Splashtop,
                          Supremo, AeroAdmin, RemotePC, LogMeIn, ScreenConnect,
                          Zoho Assist, DWService, MeshAgent, TightVNC, RealVNC
                          and NetSupport uninstalled silently (programs, Store
                          apps, Chocolatey packages), leftover services
                          disabled, running copies stopped, and copies in
                          Downloads or on the Desktop reported. A failure for
                          each one found, unless in $ApprovedRemoteAccessApps.
                          Their sites are blocked in Chrome and Edge
       - smb1:            the SMB1Protocol Windows feature removed, without a
                          restart
       - cis-registry:    automatic logon and WDigest off. A saved automatic-logon
                          password is deleted and is not copied into the undo file.
       - dns:             Quad9 / OpenDNS with DNS over HTTPS preferred
       - hostsfile:       hosts file put back to the default plus approved
                          entries, with its location and permissions checked
       - proxy:           proxy settings removed: Windows' (each user and the
                          PC), WinHTTP's, proxy policies for Windows, Chrome
                          and Edge, and HTTP_PROXY-style environment
                          variables. A failure for each one found
       - scriptprotect:   Defender ASR rules, PowerShell logging,
                          PowerShell 2.0 removed, Windows Script Host off
       - taskhistory:     Task Scheduler history on (every task's History tab),
                          with a 100 MB log. A failure if it was turned off
                          after an earlier run turned it on
       - cis-office:      Microsoft Office (CIS Microsoft Office Enterprise
                          Benchmark v1.2.0, Level 1) for every user account
       - acrobat:         Adobe Acrobat and Reader locked down (Protected
                          Mode with AppContainer, Protected View for all
                          files, Enhanced Security, no privileged locations,
                          updates on, JavaScript off unless
                          $AdobeDisableJavaScript is $false), whether or not
                          it is installed yet
       - firewall:        a Windows Firewall profile that is off is turned back
                          on and noted. A failure only if it could not be turned on
       - lnkprotect:      shortcut extensions shown, mshta/regsvr32/certutil
                          firewalled. Double-click opens these file types in
                          Notepad instead of running them: hta, bat, cmd, reg,
                          scr, pif, ps1, com, rdp, jar, js, vbs, wsf,
                          jse, vbe, wsh, application and appref-ms; and no
                          longer mounts disk images (iso, img, vhd, vhdx)
       - explorerview:    File Explorer shows extensions, hidden files (not
                          protected operating system files) and the full path
                          in the title bar; End task on the taskbar's
                          right-click menu
       - autoplay:        AutoPlay and AutoRun off for the PC and every user
       - dep:             Data Execution Prevention for all programs
       - coreisolation:   memory integrity, kernel stack protection, LSA
                          protection and the vulnerable driver blocklist on,
                          and checked that they're running
       - devmode:         alert if Developer Mode is on, and turn it off
       - exploitprotect:  Exploit protection system settings back to
                          "Use default", alerting on any that were turned off
       - defendersettings: real-time, cloud, sample submission, potentially
                          unwanted apps, network protection, antivirus
                          allowed on Dev Drives, Controlled folder access
                          (also protecting each user's Desktop, Downloads,
                          OneDrive and
                          $ExtraProtectedFolders, without duplicating
                          Windows' own entries); checks Tamper protection
       - reputation:      App & browser control > Reputation-based protection:
                          SmartScreen (warn and prevent bypass), Edge
                          SmartScreen, phishing protection, Store apps
       - defenderexclusions: the approved exclusions are added, and an
                          exclusion, or a Controlled folder access app, that is
                          not on the approved lists is removed. A failure only
                          if one could not be added or removed
    4. Updates:
       - patchwindows:    Windows Update, drivers and other Microsoft products
                          included; optional updates listed, not installed.
                          Turns on updates for other Microsoft products and
                          restart notifications, and fails if Windows Update is
                          off, paused or redirected. Never restarts the PC.
       - patchoffice:     Click-to-Run Office (Microsoft 365, Office 2019-2024):
                          version and channel, fails if its updates are off or
                          redirected, and starts an update check. Never closes
                          open Office apps.
       - patchchoco:      choco upgrade all
       - patchmsstore:    winget upgrades from the Microsoft Store, then a Store
                          update scan
       - patchwinget:     winget upgrade --all
       - patchbrowsers:   Chrome and Edge: their updaters' services and tasks
                          turned back on if they were off, started now, and
                          waited for (up to 10 minutes) when the browser is
                          out of date. Fails if it still is. An update
                          waiting for the browser to be closed is a note
                          and a line in the message at the end; the browser
                          asks to be relaunched ($BrowserRelaunchNotification)
       - softwarelist:    after the updates, installed-software-<PC name>.csv
                          in the log folder, replaced each run: every
                          installed program (Windows, Programs and Features,
                          Store apps, winget, Chocolatey) as a CPE, for
                          OpenCVE. From $SoftwareCpeMap, or guessed. And
                          installed-programs-<PC name>.txt: just the names,
                          as Settings > Apps, the Store, winget list and
                          choco list show them
    5. msert:             Microsoft Safety Scanner, downloaded fresh, detect only:
                          a full scan, on Fridays and with -FullScan only (each
                          run downloads a few hundred MB)
       eekscan:           if C:\EEK exists, Emsisoft Emergency Kit, updated,
                          detect only, including potentially unwanted
                          programs: running programs and spyware traces
                          every day, plus every file on C: on Fridays and
                          with -FullScan (can take hours)
    6. Checks. Remote access, UAC, and encryption are repaired. Disk and
       Windows-health results are reported.
       - remoteaccess:    Remote Desktop, Remote Assistance, and WinRM turned
                          off. A failure only if one of them stays on
       - uac:             UAC and the secure desktop turned on. An admin who
                          could elevate with no prompt is put back on the
                          Windows default prompt. A failure only if a value
                          does not stick
       - bitlocker:       the system drive protected by BitLocker. A recovery
                          key is written in the log folder when one is created.
                          Protection that was suspended is turned back on
                          without a restart, except while a Data Execution
                          Prevention change is still waiting for one
       - diskhealth:      fails if a physical disk is Unhealthy or Warning
       - winhealthcheck:  DISM ScanHealth, sfc /scannow, DISM AnalyzeComponentStore,
                          on Fridays and with -FullScan
       - windiskcheck:    chkdsk /scan of the system drive, on Fridays and with
                          -FullScan
       - mywinprocsigs:   running programs without a valid Authenticode
                          signature (Store apps are checked against their signed
                          package instead), and LOLBAS programs renamed or
                          running from unusual folders
       - winstartupcheck: startup entries (tasks, Run keys, services, WMI...) and
                          shortcuts that run LOLBAS programs, alerting on signs of
                          misuse
       - winmodcheck:     loaded drivers without a valid signature or in the
                          loldrivers.io list, and settings that let unsigned or
                          blocklisted drivers load
    7. mywinvscan:        start a Defender scan, limited to 80% CPU, in the
                          background: full on Fridays and with -FullScan, quick
                          otherwise. After the checks, so it is not reading the
                          disk during DISM, sfc, or chkdsk
    8. protectionhistory: the last 7 days of Defender's Protection history,
                          written to the log folder
    9. statusfile:        "PC check report-<date>.txt" in the log folder, every run:
                          All clear, or Needs attention with the failures, notes
                          and restart reasons, then the Protection history.
                          Opened in Notepad at the end. Not on the Desktop:
                          Controlled folder access blocks PowerShell there.
    Then a message in plain words: no problems, or how many and who to send the
    report to ($HelperContact at the top), and Yes/No to restart when a restart
    is actually needed.

    For someone who isn't technical: run install-win11.restrict.and.scan.cmd once on their
    PC, signed in as them (their account must be an administrator). It copies
    the script to C:\Program Files\win11.restrict.and.scan, schedules it for every day at
    20:00 (full scans on Fridays), and puts "My OS Refresher" in their Start menu, which
    runs it with no permission prompt. See Install-Win11RestrictAndScan.

    Any run that changes registry values (including service startup types)
    writes registry-undo-<date>-<time>.reg to the log folder, with those values
    as they were before; importing it puts them back. The first run's file holds
    the PC's original settings, since later runs only change what has drifted.
    The file's header lists what it can't undo.

    The settings to edit (approved Chrome extensions, JavaScript optimizer sites,
    Office's old file formats, Controlled folder access apps and extra protected
    folders, DNS servers, hosts entries, and approved Defender exclusions) are at
    the top of the script.

.PARAMETER LogDir
    Where the transcript, the scan logs, the reports and the registry undo
    files go. Every run's are kept, named with the run's date and time
    (yyyyMMdd-HHmmss), e.g. win11.restrict.and.scan-20261107-200000.log.

.PARAMETER FullScan
    Full Defender, Safety Scanner and Emsisoft scans whatever the day.
    Without it, they're full on Fridays and quick on other days.
    run-win11.restrict.and.scan.cmd /full uses it.

.PARAMETER Scheduled
    Set by the Daily scheduled task. A run that finds no problems and needs
    no restart then ends without opening Notepad or showing a message; the
    report and log are still saved. Started from the Start menu, the message
    always shows.

.PARAMETER Install
    Set up the daily run and the Start menu shortcut for the signed-in user, then
    stop. install-win11.restrict.and.scan.cmd runs this.

.PARAMETER Uninstall
    Remove the scheduled tasks, the Start menu shortcut and the copy in Program
    Files. Settings already applied, logs and undo files stay.

.NOTES
    - Must be run as Administrator. Run it as yourself, not SYSTEM: winget only works
      in a user session, and the report opens in Notepad on your screen.
    - Windows blocks scripts by default, so start it with -ExecutionPolicy Bypass.
    - Exit code 1 if any step failed; the summary at the end lists them.
    - Restart Chrome after the first run (or reload policies at chrome://policy).
      The PC restarts only if Yes is clicked in the message at the end, which
      offers it only when a restart is actually needed. The reasons are also in
      the summary and the report.
    - Chrome policies need Chrome to read HKLM\SOFTWARE\Policies\Google\Chrome;
      check them at chrome://policy.
    - Hardening targets a stand-alone PC. On a domain, use Group Policy instead.
    - Not a complete CIS implementation: many recommendations are manual or
      environment-specific. Back up the system before the first run.
    - To run it on a schedule, use install-win11.restrict.and.scan.cmd (see above). To
      change the time: Task Scheduler > win11.restrict.and.scan > Daily > Triggers.

.EXAMPLE
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\win11.restrict.and.scan.ps1
#>


#Requires -RunAsAdministrator

param(
    [string]$LogDir = (Join-Path $env:ProgramData 'win11.restrict.and.scan'),
    # Full Defender, Safety Scanner and Emsisoft scans whatever the day
    [switch]$FullScan,
    # The Daily task: no Notepad or message at the end when all is well
    [switch]$Scheduled,
    # Set up, or remove, the daily run and the Start menu shortcut (see
    # install-win11.restrict.and.scan.cmd); nothing else runs
    [switch]$Install,
    [switch]$Uninstall
)

# Not 'Stop': in Windows PowerShell, a native program's stderr line would then end
# the step. Steps catch the errors that matter with -ErrorAction Stop, and the
# hardening steps set 'Stop' for themselves.
$ErrorActionPreference = 'Continue'

$script:Step = ''
$script:Failures = [System.Collections.Generic.List[string]]::new()
$script:Notes = [System.Collections.Generic.List[string]]::new()
# Real reasons a restart would finish something this run changed, or that
# Windows is already waiting on. Empty on a clean run: no popup, no nag.
$script:RestartReasons = [System.Collections.Generic.List[string]]::new()
# Set by the coreisolation step when it reports memory integrity not running,
# so winmodcheck doesn't report it a second time
$script:HvciReported = $false
# Set by the protectionhistory step, opened in Notepad at the very end
$script:HistoryFile = $null
# Set by the statusfile step. Written every run; not opened.
$script:StatusFile = $null
# Set by the patchbrowsers step: browsers with an update waiting for them to
# be closed and opened again, for the message at the end
$script:BrowserRelaunch = [System.Collections.Generic.List[string]]::new()
# Set by the softwarelist step; their paths go in the report
$script:SoftwareList = $null
$script:ProgramList = $null
# Set by the eekscan step when Emsisoft finds something; also opened at the end
$script:EekLog = $null
# Set by the dep step when the boot setting changed and Windows is not running
# it yet. The bitlocker step leaves protection suspended until then: resuming
# sooner makes the next restart ask for the recovery key.
$script:DepChangePending = $false
# Registry values this run changed, as they were before, for the undo file
# (see Set-TrackedValue); Seen holds each key and value name once
$script:RegistryUndo = [System.Collections.Generic.List[object]]::new()
$script:RegistryUndoSeen = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)

# ---------------------------------------------------------------
# Approved Chrome extensions: EDIT THIS LIST
# Every other extension is disabled in all users' Chrome profiles (see the
# extension allowlist in Section 1). Each run prints the extensions it finds
# installed, with their IDs, so they can be copied here. An ID is the 32
# letters in the extension's Web Store URL, or shown in chrome://extensions
# with Developer mode on. An empty list disables every extension.
# ---------------------------------------------------------------
$ApprovedChromeExtensions = @(
    'cfhdojbkjhnklbpkdaibdccddilifddb'  # Adblock Plus
    'nmmhkkegccagdldgiimedpiccmgmieda'  # google wallet
    'jmjflgjpcpepeafmmgdpfkogkghcpiha'  # Edge relevant text changes
    'ghbmnnjooekpmoecnnnilnnbdlolhkhi'  # Google Docs Offline
    'efaidnbmnnnibpcajpcglclefindmkaj'  # Adobe Acrobat
    'efbjojhplkelaegfbieplglfidafgoka'  # VT4Browser VirusTotal
)

# ---------------------------------------------------------------
# Approved Edge extensions: EDIT THIS LIST
# Edge disables every other extension in all users' Edge profiles (see
# Section 1b). Extensions from Edge Add-ons have different IDs from the
# Chrome Web Store's; one installed in Edge from the Chrome Web Store keeps
# its Chrome ID. Each run prints the extensions it finds installed, with
# their IDs. An ID is the 32 letters at the end of the extension's Edge
# Add-ons URL, or shown in edge://extensions. An empty list disables every
# extension.
# ---------------------------------------------------------------
$ApprovedEdgeExtensions = @(
    'gmgoamodcdcjnbaobigkjelfplakmdhh'  # Adblock Plus (Edge Add-ons)
    'feklilkmifhginhfoogmgelcopaplodb'  # VT4Browser VirusTotal
)

# ---------------------------------------------------------------
# Sites Adblock Plus doesn't block ads on: EDIT adblockplus.allowlist.txt
# in this script's GitHub repository, not this script
# Adblock Plus's own allowlist can't be set by policy, but it can be given
# extra filter lists, so the allowlist is a filter list there (one
# "@@||site^$document" line per site), which Chrome's and Edge's Adblock Plus
# subscribe to. Adblock Plus downloads it again about once a day, so a site
# added to the file on GitHub is allowed by the next day, without running
# this script. The person can't remove the list, and can still allowlist
# other sites themselves. '' for none (an Adblock Plus already subscribed
# may keep the list: empty the file instead).
# ---------------------------------------------------------------
$AdblockPlusAllowlistUrl = 'https://raw.githubusercontent.com/mtkirby/scripts.and.dotfiles/main/adblockplus.allowlist.txt'

# ---------------------------------------------------------------
# Sites allowed to use Chrome's JavaScript optimizer (see Section 1)
# Every other site runs JavaScript without the optimizing compilers: safer,
# but slower on heavy web apps. [*.] covers the domain and all its
# subdomains; https:// keeps a tampered plain-HTTP page from getting it.
# Ads and other content a listed site embeds from other domains still
# run without the optimizer.
# ---------------------------------------------------------------
$JsOptimizerAllowedSites = @(
    'https://[*.]google.com'         # Google: Search, Gmail, Docs, Maps, Drive
    'https://[*.]microsoft.com'      # Microsoft: main site, account, Learn
    'https://[*.]microsoft365.com'   # Microsoft 365 / Office web apps
    'https://[*.]office.com'         # Microsoft 365 / Office web apps (older address)
    'https://[*.]cloud.microsoft'    # Microsoft 365 apps' newer address
    'https://[*.]live.com'           # Outlook.com mail, personal OneDrive
    'https://[*.]yahoo.com'          # Yahoo: mail, finance, news
    'https://[*.]wellsfargo.com'     # Wells Fargo online banking
    'https://[*.]vanguard.com'       # Vanguard investments
)

# ---------------------------------------------------------------
# Sites allowed to open pop-ups in Chrome and Edge (see Section 1)
# Other sites' pop-ups are blocked, unless the person allows that site (the
# icon in the address bar). A window opened straight from a click works
# anywhere; these sites may also open one by themselves, as
# Outlook.com does a moment after a click (sending, attachments, a mail
# opened in its own window). Same format as the list above. Empty for none.
# ---------------------------------------------------------------
$PopupsAllowedSites = @(
    'https://[*.]google.com'         # Google: Search, Gmail, Docs, Maps, Drive
    'https://[*.]microsoft.com'      # Microsoft: main site, account, Learn
    'https://[*.]microsoft365.com'   # Microsoft 365 / Office web apps
    'https://[*.]office.com'         # Microsoft 365 / Office web apps (older address)
    'https://[*.]cloud.microsoft'    # Microsoft 365 apps' newer address
    'https://[*.]live.com'           # Outlook.com mail (outlook.live.com)
    'https://[*.]outlook.com'        # Outlook.com's other address
    'https://[*.]wellsfargo.com'     # Wells Fargo online banking
    'https://[*.]vanguard.com'       # Vanguard investments
)

# ---------------------------------------------------------------
# Office: what happens to old binary files (.doc, .xls, .ppt and older
# formats) that CIS blocks (see Section 7)
#   0 = they don't open at all (CIS)
#   1 = they open read-only in Protected View
#   2 = they open in Protected View and can be edited
# ---------------------------------------------------------------
$OfficeBlockedFileBehavior = 2

# ---------------------------------------------------------------
# Adobe Acrobat and Reader: JavaScript in PDFs (see Section 7b)
#   $true  = off. Malicious PDFs mostly attack Acrobat through JavaScript.
#            Fillable forms still open and can be typed in, but ones that
#            add up totals or check what's typed (tax and government forms)
#            stop doing so.
#   $false = on (Adobe's default)
# ---------------------------------------------------------------
$AdobeDisableJavaScript = $true

# ---------------------------------------------------------------
# Chrome and Edge: once an update has downloaded (see Sections 1 and 1b
# and the patchbrowsers step). An update only takes over when the browser
# is closed and opened again; until then the old version, with the holes
# the update fixes, keeps running.
#   1 = the browser asks to be relaunched, again and again, until it is
#   2 = it asks, then relaunches by itself once $BrowserRelaunchHours
#       have passed, counting down in its prompt
# Open tabs come back after a relaunch; anything typed into a page and
# not yet sent is lost.
# ---------------------------------------------------------------
$BrowserRelaunchNotification = 2
$BrowserRelaunchHours = 1  # 1 is the shortest the browsers allow

# How often Google's updater checks for a new Chrome, in minutes (its
# AutoUpdateCheckPeriodMinutes policy; 1 to 43200). Without it, every 4.5
# hours. The updater wakes once an hour and checks only if this long has
# passed, so anything under 60 means a check every hour. Only honored on a
# PC in a domain, joined to Entra ID or enrolled in Chrome Enterprise Core.
$ChromeUpdateCheckMinutes = 55

# ---------------------------------------------------------------
# Programs allowed to change files in folders that Controlled folder access
# protects (Documents, Pictures, Desktop...; see Section 10). Signed,
# well-known programs are allowed automatically. Add the full path of
# anything else it blocks; blocks show in the Protection history report.
# Every run adds these and removes any other allowed program. This is not
# for antivirus scan exceptions: they're $ApprovedDefenderExclusions below.
# ---------------------------------------------------------------
$ControlledFolderAllowedApps = @(
    'C:\cygwin\bin\bash.exe'
    'C:\cygwin\bin\git.exe'
    'C:\Program Files\Zoom\bin\Zoom.exe'
    'C:\Windows\System32\WinSAT.exe'  # Windows' own disk speed test (a maintenance task); writes straight to the disk
)

# ---------------------------------------------------------------
# More folders for Controlled folder access to protect (see Section 10),
# such as a backup folder or a data folder on another drive. Each user's
# Documents, Pictures, Videos, Music and Favorites are protected by Windows,
# and their Desktop, Downloads and OneDrive are added already. Only programs
# Windows trusts, or ones in $ControlledFolderAllowedApps above, can change
# files in them. A whole drive (D:\) doesn't work: protect a folder on it.
# A folder that isn't there (on an unplugged USB drive) is skipped. Removing
# one from this list doesn't unprotect it: Windows Security > Ransomware
# protection > Protected folders.
# ---------------------------------------------------------------
$ExtraProtectedFolders = @(
    # 'E:\Backups'
)

# ---------------------------------------------------------------
# DNS servers, in order of preference (see Section 5)
# Each has its DNS over HTTPS (DoH) address so Windows can encrypt queries to
# it. The IPv6 servers matter too: without them, a router that hands out its
# own IPv6 DNS server keeps getting queries.
# ---------------------------------------------------------------
$DnsServers = @(
    @{ Address = '9.9.9.9';         Template = 'https://dns.quad9.net/dns-query' }    # Quad9 (primary)
    @{ Address = '208.67.222.222';  Template = 'https://doh.opendns.com/dns-query' }  # OpenDNS (secondary)
    @{ Address = '2620:fe::fe';     Template = 'https://dns.quad9.net/dns-query' }    # Quad9 IPv6
    @{ Address = '2620:119:35::35'; Template = 'https://doh.opendns.com/dns-query' }  # OpenDNS IPv6
)

# ---------------------------------------------------------------
# Hosts file entries to keep (see Section 5b). Every run, the hosts file is
# put back to Windows' default plus these entries; anything else is removed
# and reported. One entry per line: the IP address, then one or more names.
# Some programs add their own (Docker Desktop adds host.docker.internal and
# kubernetes.docker.internal); list them here to keep them.
# ---------------------------------------------------------------
$ApprovedHostsEntries = @(
    # '192.168.1.10    nas.lan'  # example
)

# ---------------------------------------------------------------
# Remote access programs to keep (see the remotetools step). Every run
# uninstalls AnyDesk, TeamViewer, RustDesk, UltraViewer, Splashtop, Supremo,
# AeroAdmin, RemotePC, LogMeIn, ScreenConnect, Zoho Assist, DWService,
# MeshAgent, TightVNC, RealVNC and NetSupport: the programs tech-support
# scams install, and blocks their sites in Chrome and Edge. List one here,
# by that name, to keep it and its site.
# ---------------------------------------------------------------
$ApprovedRemoteAccessApps = @(
    # 'TeamViewer'
)

# ---------------------------------------------------------------
# Who to send the report to when a run finds problems, as the person using
# this PC should see it in the popup at the end, e.g. 'Mike (555-0123)'.
# Empty: "the person who set up this PC".
# ---------------------------------------------------------------
$HelperContact = ''

# ---------------------------------------------------------------
# Defender exclusions (antivirus scan exceptions): EDIT THIS LIST
# Every run adds anything listed here that Defender doesn't have, and removes
# any exclusion that isn't listed, so one added by malware or by an installer
# is taken off and shows in the report. Paths are compared without a
# trailing slash (a drive root such as C:\ keeps its slash) and without
# regard to case. Controlled folder access programs are
# $ControlledFolderAllowedApps above, not this list.
#   Path      - a file or folder that isn't scanned
#   Process   - a program whose files it opens aren't scanned as it opens
#               them. The program itself, and anything it starts, still is,
#               and scheduled and full scans still check every file.
#   Extension - a file type that isn't scanned, e.g. 'log'
#   AttackSurfaceReduction - a program, or a folder and everything in it,
#               that the attack surface reduction rules allow (it's still
#               scanned)
# ---------------------------------------------------------------
$ApprovedDefenderExclusions = @{
    Path                   = @(
        'C:\ProgramData\chocolatey'
        'C:\EEK'
    )
    Process                = @(
        'C:\cygwin\bin\bash.exe'
        'C:\cygwin\bin\git.exe'
        'C:\EEK\bin64\a2cmd.exe'
        'C:\EEK\bin32\a2cmd.exe'
    )
    Extension              = @()
    AttackSurfaceReduction = @(
        'C:\tools'  # Chocolatey installs some programs here
        'C:\cygwin'
        'C:\ProgramData\chocolatey'
        'C:\EEK'
    )
}

# ---------------------------------------------------------------
# Installed software as CPEs, for OpenCVE (see the softwarelist step)
# Windows doesn't record a program's CPE, so the step guesses one from its
# winget or Chocolatey ID, or its publisher and name, unless it's listed
# here. Match is a regex tried against the program's name and IDs (case
# doesn't matter); Cpe is the vendor:product NVD and OpenCVE use (look one
# up at nvd.nist.gov/products/cpe/search). The first match wins. Add a line
# when the file shows a guess that's wrong.
# ---------------------------------------------------------------
$SoftwareCpeMap = @(
    @{ Match = '^7-?zip\b'; Cpe = '7-zip:7-zip' }
    @{ Match = '^notepad(\+\+|plusplus)'; Cpe = 'notepad-plus-plus:notepad++' }
    @{ Match = '^(google chrome|google\.chrome|googlechrome)$'; Cpe = 'google:chrome' }
    @{ Match = '^mozilla[. ]firefox[. ]esr\b|^firefoxesr$'; Cpe = 'mozilla:firefox_esr' }
    @{ Match = '^mozilla[. ]firefox\b|^firefox$'; Cpe = 'mozilla:firefox' }
    @{ Match = '^mozilla[. ]thunderbird\b|^thunderbird$'; Cpe = 'mozilla:thunderbird' }
    @{ Match = '^microsoft[. ]edge$'; Cpe = 'microsoft:edge_chromium' }
    @{ Match = '^microsoft visual studio code\b|^microsoft\.visualstudiocode$|^vscode$'; Cpe = 'microsoft:visual_studio_code' }
    @{ Match = '^microsoft 365\b|^microsoft\.office$|^office365'; Cpe = 'microsoft:365_apps' }
    @{ Match = '^microsoft teams\b|^microsoft\.teams\b|^msteams$'; Cpe = 'microsoft:teams' }
    @{ Match = '^microsoft[. ]onedrive$'; Cpe = 'microsoft:onedrive' }
    @{ Match = '^microsoft asp\.net core\b|^microsoft\.dotnet\.aspnetcore\b|^dotnet-aspnet'; Cpe = 'microsoft:asp.net_core' }
    @{ Match = '^microsoft \.net framework\b'; Cpe = 'microsoft:.net_framework' }
    @{ Match = '^microsoft (\.net|windows desktop runtime)\b|^microsoft\.dotnet\.|^dotnet'; Cpe = 'microsoft:.net' }
    @{ Match = '^vlc media player$|^videolan\.vlc$|^vlc$'; Cpe = 'videolan:vlc_media_player' }
    @{ Match = '^adobe acrobat reader\b|^adobe\.acrobat\.reader\b|^adobereader$'; Cpe = 'adobe:acrobat_reader_dc' }
    @{ Match = '^adobe acrobat\b'; Cpe = 'adobe:acrobat_dc' }
    @{ Match = '^python \d|^python\.python\.|^python3?$'; Cpe = 'python:python' }
    @{ Match = '^git$|^git version \d|^git\.git$'; Cpe = 'git-scm:git' }
    @{ Match = '^libreoffice\b|^thedocumentfoundation\.libreoffice\b'; Cpe = 'libreoffice:libreoffice' }
    @{ Match = '^winrar\b|^rarlab\.winrar$'; Cpe = 'rarlab:winrar' }
    @{ Match = '^putty\b'; Cpe = 'putty:putty' }
    @{ Match = '^keepass( password safe|$)|^dominikreichl\.keepass$'; Cpe = 'keepass:keepass' }
    @{ Match = '^wireshark\b|^wiresharkfoundation\.wireshark$'; Cpe = 'wireshark:wireshark' }
    @{ Match = '^node\.js$|^openjs\.nodejs\b|^nodejs'; Cpe = 'nodejs:node.js' }
    @{ Match = '^itunes$|^apple\.itunes$'; Cpe = 'apple:itunes' }
    @{ Match = '^whatsapp\b|whatsappdesktop'; Cpe = 'whatsapp:whatsapp_desktop' }
)

# ---------------------------------------------------------------
# Helper functions
# ---------------------------------------------------------------

# Like mkbanner: text centred in a line of $Char across the window
function Write-Banner {
    param(
        [Parameter(Mandatory)][string]$Text,
        [string]$Char = '#',
        [ConsoleColor]$Color = 'Yellow'
    )
    $width = 0
    try { $width = $Host.UI.RawUI.WindowSize.Width } catch { $width = 0 }
    if (-not $width) { $width = 80 }
    $side = $Char * [Math]::Max(3, [int][Math]::Floor($width / 2) - [int][Math]::Floor(($Text.Length + 1) / 2) - 2)
    Write-Host "$side  $Text  $side" -ForegroundColor $Color
}

function Write-Fail {
    param([Parameter(Mandatory)][string]$Message)
    Write-Host "FAIL: $Message" -ForegroundColor Red
    $script:Failures.Add("${script:Step}: $Message")
}

# Items for the end of a FAIL or NOTE, one indented line each, so the
# report lists them instead of pointing at the log
function Format-ItemList {
    param([string[]]$Items)
    (@($Items) | ForEach-Object { [Environment]::NewLine + '    ' + $_ }) -join ''
}

# Who the report goes to, for the report and the popup ($HelperContact)
function Get-HelperName {
    if ("$HelperContact".Trim()) { "$HelperContact".Trim() } else { 'the person who set up this PC' }
}

# One place for "a restart is needed", so the summary, the status file
# and the popup stay the same. Does not restart the PC.
function Add-RestartReason {
    param([Parameter(Mandatory)][string]$Message)
    if (-not $script:RestartReasons.Contains($Message)) {
        $script:RestartReasons.Add($Message)
    }
    $note = "Restart needed: $Message"
    if (-not $script:Notes.Contains($note)) {
        $script:Notes.Add($note)
    }
}

# Full scans and the slow checks (Safety Scanner, DISM, sfc, chkdsk) run on
# Fridays, and whatever the day with -FullScan
function Test-FullScanDay {
    $FullScan -or (Get-Date).DayOfWeek -eq 'Friday'
}

function Write-Skip {
    param([Parameter(Mandatory)][string]$Message)
    Write-Host "SKIPPING: $Message" -ForegroundColor Yellow
}

# Run a program with its output passed through PowerShell, so the transcript
# records it; a program left to write straight to the console is not recorded.
# $Skip drops lines such as progress redraws. The exit code is in $LASTEXITCODE.
function Invoke-Native {
    param(
        [Parameter(Mandatory)][string]$FilePath,
        [string[]]$ArgumentList = @(),
        [string]$Skip = ''
    )
    & $FilePath @ArgumentList 2>&1 |
        ForEach-Object { "$_" -replace "`0", '' } |
        Where-Object { -not $Skip -or $_ -notmatch $Skip } |
        Out-Host
}

function Invoke-Step {
    param(
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][scriptblock]$Body
    )
    $script:Step = $Name
    Write-Banner $Name '#'
    try {
        & $Body | Out-Host
    } catch {
        Write-Fail $_.Exception.Message
    }
}

function Test-Winget {
    if (Get-Command winget -ErrorAction SilentlyContinue) { return $true }
    Write-Skip 'winget not found. Install App Installer from the Microsoft Store'
    return $false
}

# 0 = success. -1978335189 (0x8A15002B) = nothing needed an upgrade, which
# winget uses for both "upgrade" (the list) and "upgrade --all".
function Test-WingetExit {
    param([Parameter(Mandatory)][string]$What)
    $code = $LASTEXITCODE
    if ($code -in 0, -1978335189) { return }
    Write-Fail "$What exited $code"
}

# winget's progress bars and spinner, which come out as lines once redirected
$WingetProgress = '^\s*[-\\|/]?\s*$|[\u2588\u2592]{3,}'

# Hardening helpers

# --- Registry undo file ---
# Every registry value the hardening steps write goes through Set-TrackedValue
# (or Remove-TrackedValue), which notes the value as it was if the write
# changed it. Save-RegistryUndo then writes those old values to a .reg file
# in the log folder, which puts them back when imported.

# A value's type and data, or $null if it (or its key) doesn't exist.
# '(default)' is the key's unnamed default value.
function Get-RegistryValueState {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][AllowEmptyString()][string]$Name
    )
    $key = Get-Item -LiteralPath $Path -ErrorAction SilentlyContinue
    if (-not $key) { return $null }
    $n = if ($Name -eq '(default)') { '' } else { $Name }
    if ($key.GetValueNames() -notcontains $n) { return $null }
    [pscustomobject]@{
        Kind = "$($key.GetValueKind($n))"
        # Unexpanded, so %SystemRoot% and the like go back as they were
        Data = $key.GetValue($n, $null, 'DoNotExpandEnvironmentNames')
    }
}

# One value as a .reg file line; a $null state is a line that deletes it
function ConvertTo-RegLine {
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Name,
        $State
    )
    $quote = { param($s) '"' + ($s -replace '\\', '\\' -replace '"', '\"') + '"' }
    $hex = { param([byte[]]$b) ($b | ForEach-Object { $_.ToString('x2') }) -join ',' }
    # Text types other than plain strings are stored as UTF-16 with a closing null
    $utf16 = { param([string]$s) [Text.Encoding]::Unicode.GetBytes("$s`0") }
    $lhs = if ($Name -eq '' -or $Name -eq '(default)') { '@' } else { & $quote $Name }
    if ($null -eq $State) { return "$lhs=-" }
    $data = $State.Data
    switch ($State.Kind) {
        'String' {
            # A quoted string can't hold a line break; hex(1) is the same type
            if ("$data" -match '[\r\n]') { "$lhs=hex(1):$(& $hex (& $utf16 "$data"))" }
            else { "$lhs=$(& $quote "$data")" }
        }
        'DWord' { "$lhs=dword:$(([int]$data).ToString('x8'))" }
        'QWord' { "$lhs=hex(b):$(& $hex ([BitConverter]::GetBytes([long]$data)))" }
        'ExpandString' { "$lhs=hex(2):$(& $hex (& $utf16 "$data"))" }
        'MultiString' { "$lhs=hex(7):$(& $hex (& $utf16 ((@($data) | ForEach-Object { "$_`0" }) -join '')))" }
        'Binary' { "$lhs=hex:$(& $hex ([byte[]]$data))" }
        default { "$lhs=hex(0):$(& $hex ([byte[]]@($data)))" }
    }
}

# After a write: if the value is now different from $Before, note $Before for
# the undo file. Only a value's first change in a run is kept, which is how it
# was before the script touched it.
function Add-RegistryUndo {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][AllowEmptyString()][string]$Name,
        $Before
    )
    $key = Get-Item -LiteralPath $Path -ErrorAction SilentlyContinue
    if (-not $key) { return }
    $old = ConvertTo-RegLine -Name $Name -State $Before
    if ($old -eq (ConvertTo-RegLine -Name $Name -State (Get-RegistryValueState -Path $Path -Name $Name))) { return }
    # A user who wasn't signed in has their registry loaded as HKU\CIS_<sid>
    # (see Invoke-InEachUserHive); it's HKU\<sid> whenever they're signed in
    $keyName = $key.Name -replace '^HKEY_USERS\\CIS_(S-1-[\d-]+)', 'HKEY_USERS\$1'
    $n = if ($Name -eq '(default)') { '' } else { $Name }
    if (-not $script:RegistryUndoSeen.Add("$keyName`0$n")) { return }
    $script:RegistryUndo.Add([pscustomobject]@{ Key = $keyName; Line = $old; Step = $script:Step })
}

# Set-ItemProperty, creating the key if needed, with the old value noted for
# the undo file
function Set-TrackedValue {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][AllowEmptyString()]$Value,
        [string]$Type = 'DWord'
    )
    $before = Get-RegistryValueState -Path $Path -Name $Name
    if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    Set-ItemProperty -Path $Path -Name $Name -Value $Value -Type $Type -Force
    Add-RegistryUndo -Path $Path -Name $Name -Before $before
}

# Remove-ItemProperty, with the old value noted for the undo file
function Remove-TrackedValue {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$Name
    )
    $before = Get-RegistryValueState -Path $Path -Name $Name
    if ($null -eq $before) { return }
    Remove-ItemProperty -Path $Path -Name $Name -Force
    Add-RegistryUndo -Path $Path -Name $Name -Before $before
}

# Write the undo file, if this run changed any registry values
function Save-RegistryUndo {
    param([Parameter(Mandatory)][string]$File)
    if ($script:RegistryUndo.Count -eq 0) { return $null }
    $lines = [System.Collections.Generic.List[string]]::new()
    $lines.Add('Windows Registry Editor Version 5.00')
    $lines.Add('')
    foreach ($comment in @(
        "Written by win11.restrict.and.scan.ps1 on $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')."
        "Puts back the $($script:RegistryUndo.Count) registry values that run changed, as they were before it."
        'A value that didn''t exist before is deleted; keys the script created are left, empty.'
        ''
        'win11.restrict.and.scan.ps1 sets them again on its next run: take the setting out of the'
        'script (or stop running it) first.'
        ''
        'To use: run  reg import "<this file>"  as Administrator, then restart'
        'Windows (and Chrome). Double-clicking a .reg file opens it in Notepad'
        '(see lnkprotect).'
        '  - HKEY_USERS\S-1-... entries are other user accounts; each only applies'
        '    while that user is signed in.'
        '  - HKEY_USERS\CIS_Default entries are the Default profile (for new accounts);'
        '    first run:  reg load HKU\CIS_Default C:\Users\Default\NTUSER.DAT'
        '    and afterwards:  reg unload HKU\CIS_Default'
        ''
        'Not in this file, as they aren''t registry values (or Windows won''t take'
        'them from a .reg file): DNS servers and DoH addresses, the hosts file'
        '(backed up beside this file), firewall rules and firewall profiles,'
        'DEP (bcdedit), PowerShell 2.0, the SMB1Protocol feature, Quick Assist,'
        'the PowerShell log size, scheduled task history, Defender settings, ASR rules, and Defender'
        'exclusions, file permissions, removed Chrome extension folders, WinRM'
        'listeners, BitLocker protectors, System Restore points, installed Windows'
        'updates, and the Microsoft Update'
        'registration (turn off "Receive updates for other Microsoft products" in'
        'Settings > Windows Update > Advanced options).'
        'A saved automatic-logon password (DefaultPassword) is deleted and is not'
        'written here.'
    )) { $lines.Add("; $comment".TrimEnd()) }

    # Other accounts' keys last: if they can't be written (user not signed in),
    # everything before them is already in
    $entries = @($script:RegistryUndo | Where-Object { $_.Key -notlike 'HKEY_USERS\*' }) +
        @($script:RegistryUndo | Where-Object { $_.Key -like 'HKEY_USERS\*' })
    foreach ($group in $entries | Group-Object Key) {
        $lines.Add('')
        $lines.Add("; $(($group.Group.Step | Select-Object -Unique) -join ', ')")
        $lines.Add("[$($group.Name)]")
        foreach ($e in $group.Group) { $lines.Add($e.Line) }
    }
    # UTF-16 with a byte order mark, as regedit writes them
    Set-Content -LiteralPath $File -Value $lines -Encoding Unicode
    $File
}

function Set-ChromePolicy {
    param(
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)]$Value,
        [string]$Type = 'DWord',
        [string]$Description
    )
    Set-TrackedValue -Path 'HKLM:\SOFTWARE\Policies\Google\Chrome' -Name $Name -Value $Value -Type $Type
    Write-Host "  [Chrome] $Name = $Value  # $Description" -ForegroundColor Green
}

# List policies are a subkey with values named 1, 2, 3... The subkey is
# rebuilt each run so entries removed from the script are removed from Chrome.
# Edge's list policies work the same way (-Browser Edge).
function Set-ChromePolicyList {
    param(
        [Parameter(Mandatory)][string]$Name,
        [string[]]$Values = @(),
        [string]$Description,
        [ValidateSet('Chrome', 'Edge')][string]$Browser = 'Chrome'
    )
    $root = if ($Browser -eq 'Edge') { 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' } else { 'HKLM:\SOFTWARE\Policies\Google\Chrome' }
    $path = "$root\$Name"
    # The old entries, for the undo file
    $before = @{}
    if (Test-Path $path) {
        foreach ($n in (Get-Item -LiteralPath $path).GetValueNames()) {
            $before[$n] = Get-RegistryValueState -Path $path -Name $n
        }
        Remove-Item -Path $path -Recurse -Force
    }
    New-Item -Path $path -Force | Out-Null
    $i = 1
    foreach ($v in $Values) {
        New-ItemProperty -Path $path -Name "$i" -Value $v -PropertyType String -Force | Out-Null
        $i += 1
    }
    $names = @($before.Keys) + @((Get-Item -LiteralPath $path).GetValueNames()) | Sort-Object -Unique
    foreach ($n in $names) { Add-RegistryUndo -Path $path -Name $n -Before $before[$n] }
    Write-Host "  [$Browser] $Name = [$($Values -join ', ')]  # $Description" -ForegroundColor Green
}

# Adblock Plus's managed settings, which Chrome and Edge hand to the
# extension (its "3rdparty" policy, which they read on any PC):
# additional_subscriptions, the filter lists it's subscribed to, here the
# allowlist ($AdblockPlusAllowlistUrl). See chrome://policy (or
# edge://policy) > Adblock Plus.
function Set-AdblockPlusPolicy {
    param([ValidateSet('Chrome', 'Edge')][string]$Browser = 'Chrome')
    $id = if ($Browser -eq 'Edge') { 'gmgoamodcdcjnbaobigkjelfplakmdhh' } else { 'cfhdojbkjhnklbpkdaibdccddilifddb' }
    $urls = @()
    $url = "$AdblockPlusAllowlistUrl".Trim()
    if ($url -match '^https://\S+$') {
        $urls = @($url)
    } elseif ($url) {
        Write-Fail "[$Browser] Adblock Plus allowlist '$url' isn't an https:// address; left out"
    }
    Set-ChromePolicyList -Browser $Browser -Name "3rdparty\extensions\$id\policy\additional_subscriptions" -Values $urls `
        -Description 'Adblock Plus filter lists: the allowlist (adblockplus.allowlist.txt)'
}

# The websites of the remote access programs the remotetools step removes,
# blocked in Chrome and Edge (URLBlocklist) so a scammer can't talk someone
# into downloading one again. A site also blocks its subdomains; a path
# blocks that part of a site. Not blocked for a program in
# $ApprovedRemoteAccessApps.
$RemoteAccessSites = [ordered]@{
    'AnyDesk'       = @('anydesk.com')
    'TeamViewer'    = @('teamviewer.com')
    'RustDesk'      = @('rustdesk.com', 'github.com/rustdesk')
    'UltraViewer'   = @('ultraviewer.net')
    'Splashtop'     = @('splashtop.com')
    'Supremo'       = @('supremocontrol.com')
    'AeroAdmin'     = @('aeroadmin.com')
    'RemotePC'      = @('remotepc.com')
    'LogMeIn'       = @('logmein.com', 'logmein123.com')
    'ScreenConnect' = @('screenconnect.com')
    'Zoho Assist'   = @('assist.zoho.com', 'join.zoho.com')
    'DWService'     = @('dwservice.net')
    'MeshAgent'     = @('meshcentral.com')
    'TightVNC'      = @('tightvnc.com')
    'RealVNC'       = @('realvnc.com')
    'NetSupport'    = @('netsupportmanager.com', 'netsupportsoftware.com')
}
function Get-BlockedRemoteAccessSite {
    foreach ($app in $RemoteAccessSites.Keys) {
        if ($ApprovedRemoteAccessApps -notcontains $app) { $RemoteAccessSites[$app] }
    }
}

# The extensions installed in every user's Chrome (or Edge) profiles, one
# object per extension per profile. Most built-in extensions (PDF viewer etc.)
# aren't in these folders, and none are affected by the allowlist.
function Get-InstalledBrowserExtension {
    param([ValidateSet('Chrome', 'Edge')][string]$Browser = 'Chrome')
    $userData = if ($Browser -eq 'Edge') { 'Microsoft\Edge\User Data' } else { 'Google\Chrome\User Data' }
    $pattern = "$env:SystemDrive\Users\*\AppData\Local\$userData\*\Extensions\*"
    foreach ($dir in Get-ChildItem -Path $pattern -Directory -ErrorAction SilentlyContinue) {
        # <id>\<version>\manifest.json; any version's manifest gives the name
        $manifestPath = Get-ChildItem -Path $dir.FullName -Directory -ErrorAction SilentlyContinue |
            ForEach-Object { Join-Path $_.FullName 'manifest.json' } |
            Where-Object { Test-Path $_ } | Select-Object -First 1
        $name = '(unknown name)'
        if ($manifestPath) {
            try {
                $manifest = Get-Content -Path $manifestPath -Raw | ConvertFrom-Json
                $name = $manifest.name
                # A name like __MSG_appName__ is looked up in the extension's translations
                if ($name -match '^__MSG_(.+)__$') {
                    $key = $Matches[1]
                    $locales = @('en', 'en_US')
                    if ($manifest.PSObject.Properties['default_locale']) {
                        $locales += $manifest.default_locale
                    }
                    foreach ($locale in $locales) {
                        $msgPath = Join-Path (Split-Path $manifestPath) "_locales\$locale\messages.json"
                        if (-not (Test-Path $msgPath)) { continue }
                        $msgs = Get-Content -Path $msgPath -Raw | ConvertFrom-Json
                        # Message keys are case-insensitive; -eq matches them that way
                        $entry = $msgs.PSObject.Properties | Where-Object { $_.Name -eq $key } | Select-Object -First 1
                        if ($entry) {
                            $name = $entry.Value.message
                            break
                        }
                    }
                }
            } catch {
                $name = '(unreadable manifest)'
            }
        }
        # ...\Users\<user>\AppData\Local\Google\Chrome\User Data\<profile>\Extensions\<id>
        # (Edge: ...\Local\Microsoft\Edge\User Data\..., the same depth)
        $profileDir = $dir.Parent.Parent
        [pscustomobject]@{
            Id      = $dir.Name
            Name    = $name
            Path    = $dir.FullName
            User    = $profileDir.Parent.Parent.Parent.Parent.Parent.Parent.Name
            Profile = $profileDir.Name
        }
    }
}

function Disable-ServiceIfExists {
    param(
        [Parameter(Mandatory)][string]$Name,
        [string]$Description
    )
    # Get-Service -Name falls back to display names, so 'Browser' finds the
    # bowser driver (display name "Browser") on Windows 11, where the Computer
    # Browser service no longer exists. Only an exact service name counts.
    $svc = Get-Service -Name $Name -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -eq $Name } | Select-Object -First 1
    if ($svc) {
        # Some services refuse a startup-type change even for admins; say so
        # rather than reporting them disabled
        # The startup type is the service key's Start value, so it can go in the
        # undo file (Windows reads it at the next restart)
        # Already disabled: don't ask for a restart every run just because it
        # is still running. A restart reason is only for a change made now.
        $wasDisabled = "$($svc.StartType)" -eq 'Disabled'
        $svcKey = "HKLM:\SYSTEM\CurrentControlSet\Services\$($svc.Name)"
        $before = Get-RegistryValueState -Path $svcKey -Name 'Start'
        try {
            Set-Service -Name $Name -StartupType Disabled -ErrorAction Stop
        } catch {
            Write-Fail "[Service] Couldn't disable ${Name}: $($_.Exception.Message)"
            return
        }
        Add-RegistryUndo -Path $svcKey -Name 'Start' -Before $before
        # A service that won't stop now is still disabled, so it won't start after a restart
        Stop-Service -Name $Name -Force -ErrorAction SilentlyContinue
        if ((Get-Service -Name $Name).Status -ne 'Stopped') {
            Write-Host "  [Service] Disabled $Name, but it's still running until restart  # $Description" -ForegroundColor Yellow
            if (-not $wasDisabled) {
                Add-RestartReason "$Name ($Description) was disabled and is still running"
            }
        } else {
            Write-Host "  [Service] Disabled $Name  # $Description" -ForegroundColor Green
        }
    } else {
        Write-Host "  [Service] $Name not present (already remediated or not installed)" -ForegroundColor DarkGray
    }
}

# Create the key if needed, set one value, and report it
function Set-RegistryValue {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)]$Value,
        [string]$Type = 'DWord',
        [string]$Description
    )
    Set-TrackedValue -Path $Path -Name $Name -Value $Value -Type $Type
    Write-Host "  [Registry] $Name = $Value  # $Description" -ForegroundColor Green
}

# Each user's registry: signed-in users' is already loaded; others' is loaded
# from NTUSER.DAT for the moment, under HKU\CIS_<sid>, and unloaded again.
# Runs $Action with the hive's root path and a name for messages. Used here
# and in Section 8.
function Invoke-InEachUserHive {
    param([Parameter(Mandatory)][scriptblock]$Action)
    # Local and Microsoft accounts are S-1-5-21-*, Entra ID (work) accounts S-1-12-1-*
    $profiles = @(Get-ChildItem 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList' |
        Where-Object { $_.PSChildName -match '^S-1-(5-21|12-1)-' } |
        ForEach-Object { [pscustomobject]@{ Sid = $_.PSChildName; Path = (Get-ItemProperty -Path $_.PSPath).ProfileImagePath } })
    $profiles += [pscustomobject]@{ Sid = ''; Path = "$env:SystemDrive\Users\Default" }
    foreach ($p in $profiles) {
        $label = if ($p.Sid) { Split-Path $p.Path -Leaf } else { 'Default profile (new accounts)' }
        if ($p.Sid -and (Test-Path "Registry::HKEY_USERS\$($p.Sid)")) {
            & $Action "Registry::HKEY_USERS\$($p.Sid)" $label
            continue
        }
        $hive = Join-Path $p.Path 'NTUSER.DAT'
        if (-not (Test-Path $hive)) {
            Write-Host "  [Users] $label has no registry file yet (never signed in); skipped" -ForegroundColor DarkGray
            continue
        }
        $mount = if ($p.Sid) { "CIS_$($p.Sid)" } else { 'CIS_Default' }
        # Still loaded from an earlier step whose unload failed: use it as it is
        if (-not (Test-Path "Registry::HKEY_USERS\$mount")) {
            reg.exe load "HKU\$mount" $hive | Out-Null
            if ($LASTEXITCODE -ne 0) {
                Write-Fail "[Users] Couldn't load $label's registry ($hive); its settings weren't applied"
                continue
            }
        }
        try {
            & $Action "Registry::HKEY_USERS\$mount" $label
        } finally {
            # PowerShell's open registry keys must be closed before unloading
            # (finalizers close them), and another program, such as antivirus
            # scanning the newly loaded hive, can hold it for a moment: try a
            # few times. Through cmd, so a failed try's "ERROR: Access is
            # denied." stays off the screen (2>&1 on reg.exe would throw in a
            # step that sets $ErrorActionPreference to Stop)
            $unloaded = $false
            for ($try = 1; $try -le 5 -and -not $unloaded; $try++) {
                if ($try -gt 1) { Start-Sleep -Seconds 1 }
                [gc]::Collect()
                [gc]::WaitForPendingFinalizers()
                [gc]::Collect()
                cmd.exe /d /c "reg.exe unload `"HKU\$mount`" >nul 2>&1"
                $unloaded = ($LASTEXITCODE -eq 0)
            }
            if (-not $unloaded) {
                Write-Fail "[Users] Couldn't unload $label's registry (HKU\$mount); Windows unloads it at restart"
            }
        }
    }
}

# Defender's running mode: 'Normal' when it's the active antivirus, 'Passive
# Mode' and so on when another antivirus is, 'not running' if it can't be asked
function Get-DefenderMode {
    $status = $null
    try { $status = Get-MpComputerStatus -ErrorAction Stop } catch { $status = $null }
    if ($status -and $status.PSObject.Properties['AMRunningMode']) { return "$($status.AMRunningMode)" }
    'not running'
}

# Defender attack surface reduction (ASR) rules - Block
# Obfuscated scripts: these attacks scramble their commands (string tricks,
#   character codes, layers of encoding) to slip past scanners. Defender
#   blocks scripts that look deliberately scrambled. Plain scripts are
#   unaffected, including ones run with -EncodedCommand, which Defender
#   sees decoded.
# Prevalence: a program Defender's cloud service hasn't seen widely, and that
#   isn't old or signed by a trusted publisher, can't run. Malware downloaded
#   by a pasted command is usually brand new, so it's blocked. So, sometimes,
#   is a new or rare legitimate program. Needs cloud-delivered protection,
#   which is on by default.
# Blocks show in Windows Security > Protection history. To allow a program:
#   Add-MpPreference -AttackSurfaceReductionOnlyExclusions 'C:\path\program.exe'
# ASR only works while Defender is the active antivirus; another antivirus
# product turns Defender (and these rules) off.
# Office rules: these stop what a booby-trapped document or email does once
#   it's open (start PowerShell or other programs, drop or inject malware,
#   call Windows from a macro), whatever trick got it opened. Rarely, an
#   add-in that starts other programs is blocked; it shows in Protection
#   history. Section 7 has the rest of the Office settings.
# USB: programs on a USB drive can't run unless they're signed or widely seen.
#   Aimed at USB worms such as Raspberry Robin, whose shortcuts on a stick
#   look like its folders. Signed installers and well-known tools on USB
#   still run; copy anything else to the PC first.
# LSASS: programs can't read the memory of lsass.exe, which holds signed-in
#   users' credentials (what Mimikatz and procdump-style dumps do). A backup
#   for LSA protection (coreisolation), which does the same while it's
#   running; this covers a start when it isn't. It shows no pop-up when it
#   blocks; blocks are in Protection history.
# Scripts launching downloads: a .js or .vbs script can't download a program
#   and start it (the email-attachment dropper). A backup for Windows Script
#   Host being off (Section 6) and those files opening in Notepad (Section 8).
# WMI persistence: programs can't create WMI event subscriptions, which
#   fileless malware uses to start again after a restart without anything in
#   the usual startup places. winstartupcheck looks for existing ones. This
#   rule can't be given exceptions.
# Vulnerable drivers: programs can't save a known-vulnerable signed driver
#   to disk; attackers load one to switch off security, LSA protection
#   included. The vulnerable driver blocklist (coreisolation) stops one
#   loading; this stops it arriving.
# Copied system tools: copies or impostors of Windows programs (certutil
#   copied to a temp folder or renamed) can't run, so they can't get round
#   rules aimed at the real ones, such as Section 8's firewall rules.
#   mywinprocsigs looks for them afterwards. Newer than the others; needs a
#   current Defender platform (patchmssigs). A portable tool that brings its
#   own copy of a Windows program could be blocked; it shows in Protection
#   history.
# Adobe Reader: Adobe Reader and Acrobat can't start other programs, which a
#   booby-trapped PDF does to run its payload. Does nothing if neither is
#   installed. A link in a PDF may fail to open when the browser isn't
#   already running (the browser would be Reader's child); it shows in
#   Protection history.
# Ransomware: before a program runs, Defender's cloud checks whether it
#   looks like ransomware, and blocks it unless it's on Microsoft's trusted
#   list or widely seen. The prevalence rule above already blocks most of
#   these; this one judges behaviour, so it also catches a signed one (a
#   stolen certificate). Controlled folder access (Section 10) is the next
#   line, while a program runs. Rarely, a tool that rewrites many files
#   (encryption, backup, bulk renaming) is blocked; it shows in Protection
#   history. Needs cloud-delivered protection.
$asrRules = [ordered]@{
    '5beb7efe-fd9a-4556-801d-275e5ffc04cc' = 'Block execution of potentially obfuscated scripts'
    '01443614-cd74-433a-b99e-2ecdc07bfc25' = 'Block executables unless they meet prevalence, age or trusted list criteria'
    'd4f940ab-401b-4efc-aadc-ad5f3c50688a' = 'Block all Office applications from creating child processes'
    '3b576869-a4ec-4529-8536-b80a7769e899' = 'Block Office applications from creating executable content'
    '75668c1f-73b5-4cf0-bb93-3ecf5cb7cc84' = 'Block Office applications from injecting code into other processes'
    '92e97fa1-2edf-4476-bdd6-9dd0b4dddc7b' = 'Block Win32 API calls from Office macros'
    '26190899-1602-49e8-8b27-eb1d0a1ce869' = 'Block Office communication application (Outlook) from creating child processes'
    'be9ba2d9-53ea-4cdc-84e5-9b1eeee46550' = 'Block executable content from email client and webmail'
    'b2b3f03d-6a65-4f7b-a9c7-1c7ef74a9ba4' = 'Block untrusted and unsigned processes that run from USB'
    '9e6c4e1f-7d60-472f-ba1a-a39ef669e4b2' = 'Block credential stealing from the Windows local security authority subsystem (lsass.exe)'
    'd3e037e1-3eb8-44c8-a917-57927947596d' = 'Block JavaScript or VBScript from launching downloaded executable content'
    'e6db77e5-3df2-4cf1-b95a-636979351e5b' = 'Block persistence through WMI event subscription'
    '56a863a9-875e-4185-98a7-b882c64b5ce5' = 'Block abuse of exploited vulnerable signed drivers'
    'c0033c00-d16d-4114-a5a0-dc9b3a7d2ceb' = 'Block use of copied or impersonated system tools'
    '7674ba52-37eb-4a4f-a9a1-f0f9a1619a2c' = 'Block Adobe Reader from creating child processes'
    'c1db55ab-c21a-4637-bb3f-a12568109d35' = 'Use advanced protection against ransomware'
}

# ---------------------------------------------------------------
# Hardening steps
# Each runs strict, so any error ends just that step, which is reported
# as a failure, and the next step carries on.
# ---------------------------------------------------------------

# ---------------------------------------------------------------
# SECTION 1: Google Chrome Policies (CIS Chrome Benchmark v3.0.0)
# Most of these map directly to registry values under
# HKLM\SOFTWARE\Policies\Google\Chrome
#
# Values set here are mandatory: chrome://settings shows a "Managed by your
# organization" note and the user can't change them. Deleting a value from
# that key (then restarting Chrome) hands the setting back to the user.
# chrome://policy lists every policy Chrome read, and flags any it didn't
# recognise or that has a bad value.
# ---------------------------------------------------------------
function Set-ChromeHardening {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner "Applying Google Chrome CIS Recommendations" '.'

    # 1.1.1 Cross-origin HTTP Authentication prompts - Disabled
    # Prevents third-party content from triggering HTTP auth dialogs (phishing mitigation).
    # An image or iframe from another site on a page could otherwise pop up a
    # username/password box that looks like it belongs to the page you're on.
    # Login prompts from the site in the address bar still work.
    Set-ChromePolicy -Name 'AllowCrossOriginAuthPrompt' -Value 0 -Description 'Disable cross-origin HTTP authentication prompts (anti-phishing)'

    # 1.2.2 Safe Browsing Protection Level - Standard or higher
    # Enables Safe Browsing in standard mode (or enhanced). Protects against malicious sites/downloads.
    # Values: 0 = off (fails CIS), 1 = Standard, 2 = Enhanced. Both 1 and 2 pass.
    # Standard checks sites and downloads against Google's list of known-bad sites,
    # sending only partial, anonymised URL fingerprints through a relay.
    # Enhanced also checks every URL with Google in real time, can upload suspicious
    # downloads for scanning, and warns about breached passwords. It catches new
    # phishing sites sooner, but Google sees far more of your browsing.
    # Being mandatory, 2 keeps Enhanced on, including for anyone who had chosen Standard.
    Set-ChromePolicy -Name 'SafeBrowsingProtectionLevel' -Value 2 -Description 'Enable Safe Browsing (enhanced mode)'

    # 1.3 Allow Google Cast to connect to Cast devices on all IP addresses - Disabled
    # Restricts Cast to private IP addresses only (reduces exposure of media).
    # Only matters if Cast is turned on: 3.2.1 below turns Cast off entirely. Kept
    # so that Cast stays limited to the local network if 3.2.1 is ever removed.
    Set-ChromePolicy -Name 'MediaRouterCastAllowAllIPs' -Value 0 -Description 'Restrict Google Cast to private IPs only'

    # 1.4 Allow queries to a Google time service - Enabled
    # Helps with accurate certificate validation via network time.
    # A wrong system clock makes valid certificates look expired or not yet valid.
    # With the network time, Chrome can say "your clock is wrong" instead of showing
    # a generic certificate error. This is Chrome's default; the policy locks it on.
    Set-ChromePolicy -Name 'BrowserNetworkTimeQueriesEnabled' -Value 1 -Description 'Enable network time queries for certificate validation'

    # 1.5 Allow the audio sandbox to run - Enabled
    # Sandboxes audio processes to limit exploit impact.
    # Audio decoding handles untrusted data from web pages; a bug there stays inside
    # the sandbox instead of reaching the rest of the system. On by default; the
    # policy stops it being turned off. Rarely, audio software that hooks into
    # Chrome's audio process stops working.
    Set-ChromePolicy -Name 'AudioSandboxEnabled' -Value 1 -Description 'Enable audio process sandboxing'

    # 1.6 Ask where to save each file before downloading - Enabled
    # Forces user confirmation before downloads (reduces drive-by malware).
    # Every download opens a Save As dialog, so a page can't quietly drop files into
    # Downloads. The price is one extra click per download.
    Set-ChromePolicy -Name 'PromptForDownloadLocation' -Value 1 -Description 'Prompt for download location'

    # 1.7 Continue running background apps when Google Chrome is closed - Disabled
    # Prevents background processes after browser close (reduces persistence/attack surface).
    # Closing the last window really quits Chrome: no tray icon, and extensions stop
    # running. Site notifications (e.g. web mail or chat) only arrive while Chrome is open.
    Set-ChromePolicy -Name 'BackgroundModeEnabled' -Value 0 -Description 'Disable background apps when Chrome is closed'

    # Extra: relaunch after an update ($BrowserRelaunchNotification at the top)
    # Without it, a downloaded update only shows as an "Update" button in
    # Chrome's toolbar, and the old version keeps running until Chrome is
    # closed. The period is in milliseconds.
    Set-ChromePolicy -Name 'RelaunchNotification' -Value $BrowserRelaunchNotification -Description 'Prompt to relaunch after an update (1 = ask, 2 = ask, then relaunch)'
    Set-ChromePolicy -Name 'RelaunchNotificationPeriod' -Value ([int]$BrowserRelaunchHours * 3600000) -Description "Relaunch within $BrowserRelaunchHours hours of an update"

    # Extra: how often Google's updater checks for a new Chrome
    # ($ChromeUpdateCheckMinutes at the top). A policy of the updater, not of
    # Chrome, so it's under Google\Update. Like the search engine policies
    # below, the updater ignores it unless the PC is managed (checked below).
    Set-TrackedValue -Path 'HKLM:\SOFTWARE\Policies\Google\Update' -Name 'AutoUpdateCheckPeriodMinutes' -Value ([int]$ChromeUpdateCheckMinutes)
    Write-Host "  [Chrome] Google's updater policy set: check for updates every $ChromeUpdateCheckMinutes minutes (in practice, every hour)" -ForegroundColor Green

    # 1.13 Disable saving browser history - Disabled (i.e. allow history)
    # Note: the policy "Disable saving browser history" set to Disabled means history IS saved.
    # Keeping history aids forensics.
    # Users can still delete their own history; preventing that is a separate
    # policy (AllowDeletingBrowserHistory), which isn't set here.
    Set-ChromePolicy -Name 'SavingBrowserHistoryDisabled' -Value 0 -Description 'Allow browser history (aids forensics)'

    # 1.14 DNS interception checks enabled - Enabled
    # Detects DNS interception (common in some enterprise proxies or malware).
    # Chrome looks up a few made-up host names. If they resolve, the network is
    # answering for names that don't exist (an ISP "search assist" page, a captive
    # portal, or something worse), and Chrome stops trusting such answers when
    # deciding whether a single word typed in the address bar is a local host name.
    # On by default; the policy keeps it on.
    Set-ChromePolicy -Name 'DnsInterceptionChecksEnabled' -Value 1 -Description 'Enable DNS interception checks'

    # Secure DNS - automatic (prefer DNS over HTTPS, fall back to plain DNS)
    # Values: off, automatic, secure (DoH only, no fallback). In automatic mode
    # Chrome uses DoH whenever the system DNS server offers it. Quad9 and OpenDNS
    # (Section 5) both do, so Chrome encrypts its lookups to the same servers
    # Windows uses. "Use secure DNS" in chrome://settings/security shows as managed.
    # Encrypted Client Hello (2.22) relies on DNS answers Chrome gets this way.
    Set-ChromePolicy -Name 'DnsOverHttpsMode' -Value 'automatic' -Type String -Description 'Prefer DNS over HTTPS'

    # 1.15 Enable component updates in Google Chrome - Enabled
    # Ensures component updates (e.g. Widevine, recovery) stay current.
    # Components are updated separately from Chrome itself. They include security
    # data, such as the list of revoked certificates (CRLSet), as well as the
    # Widevine video DRM module. Turning them off would leave that data stale
    # between Chrome releases.
    Set-ChromePolicy -Name 'ComponentUpdatesEnabled' -Value 1 -Description 'Enable component updates'

    # 1.16 Enable globally scoped HTTP auth cache - Disabled
    # Limits HTTP auth credential scope (reduces credential reuse risk).
    # A username and password typed into a site's login box are only reused for
    # that site, not sent when some other site embeds it. This is Chrome's
    # default; the policy locks it.
    Set-ChromePolicy -Name 'GloballyScopeHTTPAuthCacheEnabled' -Value 0 -Description 'Disable globally scoped HTTP auth cache'

    # 1.18 Enable security warnings for command-line flags - Enabled
    # Warns users when potentially dangerous flags are used.
    # If Chrome is started with a flag that weakens security (e.g. --no-sandbox or
    # --disable-web-security), a bar across the top says so. Malware sometimes
    # starts Chrome with such flags; the bar makes that visible.
    Set-ChromePolicy -Name 'CommandLineFlagSecurityWarningsEnabled' -Value 1 -Description 'Enable security warnings for command-line flags'

    # 1.19 Enable third party software injection blocking - Enabled
    # Blocks third-party DLL injection into Chrome processes.
    # Software that isn't Microsoft-signed can't load its code into Chrome. This
    # stops crashes and spying from injected DLLs. Older antivirus, screen readers or
    # keyboard tools that inject into Chrome may stop working inside the browser.
    Set-ChromePolicy -Name 'ThirdPartyBlockingEnabled' -Value 1 -Description 'Block third-party software injection'

    # 2.3.1 Blocks external extensions from being installed - Enabled
    # Prevents sideloading of extensions outside the Chrome Web Store / enterprise policy.
    # "External" extensions are ones other programs on the PC register for Chrome
    # to pick up, a common route for adware. Extensions you install from the Web
    # Store yourself still work, as do ones pushed by policy.
    Set-ChromePolicy -Name 'BlockExternalExtensions' -Value 1 -Description 'Block external (sideloaded) extensions'

    # 2.3 Extension allowlist - block every extension except $ApprovedChromeExtensions
    # CIS recommends blocklisting * and allowing only approved extension IDs.
    # Installed extensions not on the list are removed from each Chrome profile,
    # including their local settings, and any external-install registration for
    # that ID is removed. The allowlist still blocks them if a copy is put back.
    # Adding an ID later does not restore a removed extension; it has to be
    # installed again. Themes count as extensions, so a theme needs to be listed
    # too. This only allows the listed extensions; it doesn't install them
    # (that's ExtensionInstallForcelist).
    # Chrome normally picks up the change within a minute or so; restart it, or use
    # "Reload policies" in chrome://policy, to apply it straight away.
    # Chrome's IDs are lowercase and won't match in any other case
    $ids = @($ApprovedChromeExtensions | ForEach-Object { "$_".Trim().ToLowerInvariant() })
    foreach ($id in $ids | Where-Object { $_ -cnotmatch '^[a-p]{32}$' }) {
        Write-Fail "[Chrome] '$id' isn't an extension ID (32 letters a-p); left out of the allowlist"
    }
    $allowIds = @($ids | Where-Object { $_ -cmatch '^[a-p]{32}$' } | Sort-Object -Unique)

    # Show what the allowlist will leave on and turn off, so new IDs can be copied
    # into $ApprovedChromeExtensions
    $installed = @(Get-InstalledBrowserExtension -Browser Chrome)
    if ($installed.Count -eq 0) {
        Write-Host "  [Extension] No extensions found in any user's Chrome profiles" -ForegroundColor DarkGray
    }
    # One line per extension, naming every user\profile that has it
    foreach ($group in $installed | Group-Object Id | Sort-Object { $_.Group[0].Name }) {
        $id = $group.Name
        $name = $group.Group[0].Name
        $where = ($group.Group | ForEach-Object { "$($_.User)\$($_.Profile)" }) -join ', '
        if ($allowIds -contains $id) {
            Write-Host "  [Extension] Approved: $name ($id)  # $where" -ForegroundColor Green
        } else {
            $blocked = @()
            foreach ($ext in $group.Group) {
                $profileRoot = Split-Path (Split-Path $ext.Path)
                $dirs = @($ext.Path)
                foreach ($leaf in 'Local Extension Settings', 'Sync Extension Settings') {
                    $extra = Join-Path $profileRoot "$leaf\$id"
                    if (Test-Path -LiteralPath $extra) { $dirs += $extra }
                }
                foreach ($dir in $dirs) {
                    try {
                        Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction Stop
                    } catch {
                        $blocked += "$dir ($($_.Exception.Message))"
                    }
                }
            }
            foreach ($root in @(
                    'HKLM:\SOFTWARE\Google\Chrome\Extensions'
                    'HKLM:\SOFTWARE\WOW6432Node\Google\Chrome\Extensions'
                )) {
                $key = Join-Path $root $id
                if (-not (Test-Path -LiteralPath $key)) { continue }
                try {
                    Remove-Item -LiteralPath $key -Recurse -Force -ErrorAction Stop
                } catch {
                    $blocked += "$key ($($_.Exception.Message))"
                }
            }
            Get-ChildItem Registry::HKEY_USERS -ErrorAction SilentlyContinue |
                Where-Object { $_.PSChildName -match '^S-1-\d' -and $_.PSChildName -notlike '*_Classes' } |
                ForEach-Object {
                    $key = "Registry::$($_.Name)\Software\Google\Chrome\Extensions\$id"
                    if (-not (Test-Path -LiteralPath $key)) { return }
                    try {
                        Remove-Item -LiteralPath $key -Recurse -Force -ErrorAction Stop
                    } catch {
                        $blocked += "$key ($($_.Exception.Message))"
                    }
                }
            if ($blocked) {
                Write-Fail "[Extension] $name ($id) is not approved ($where) and couldn't be removed: $($blocked -join '; '). Close Chrome and run this again, or add the ID to `$ApprovedChromeExtensions"
            } else {
                $msg = "[Extension] Removed unapproved $name ($id) from $where"
                Write-Host "  $msg" -ForegroundColor Yellow
                $script:Notes.Add($msg)
            }
        }
    }
    if ($allowIds.Count -eq 0) {
        Write-Host "  [Extension] No approved extensions listed, so every extension will be disabled" -ForegroundColor Yellow
    }

    Set-ChromePolicyList -Name 'ExtensionInstallAllowlist' -Values $allowIds -Description 'Approved extensions'
    Set-ChromePolicyList -Name 'ExtensionInstallBlocklist' -Values @('*') -Description 'Block every extension not on the allowlist'
    Set-AdblockPlusPolicy -Browser Chrome

    # 2.11 Allow download restrictions - Block malicious downloads
    # Values: 0 = no restrictions, 1 = block dangerous files, 2 = block potentially
    # dangerous files, 3 = block all downloads, 4 = block malicious downloads.
    # 4 (CIS accepts it) blocks only files Safe Browsing knows are malware, with
    # no way to keep them. Everything else downloads, so a brand-new scam
    # installer still downloads; SmartScreen (Section 10b) still stops an
    # unrecognised program from running. 2 also blocked files of dangerous
    # types (programs .exe/.msi, scripts .js/.bat, disk images .iso) that
    # aren't widely known to be safe, but blocked legitimate uncommon
    # programs too, with no way past it, even through "Save link as".
    # Depends on Safe Browsing (1.2.2) being on.
    Set-ChromePolicy -Name 'DownloadRestrictions' -Value 4 -Description 'Block malicious downloads'

    # Extra (not CIS): PDFs open in Chrome's own viewer
    # Chrome's PDF viewer runs in Chrome's sandbox and is patched with Chrome
    # every few weeks, so a PDF from a web page (or a scam page) doesn't open
    # in Acrobat (Section 7b). 0 = view in Chrome, 1 = download and open
    # outside Chrome. A saved PDF opened from a folder uses the default PDF
    # app as usual.
    Set-ChromePolicy -Name 'AlwaysOpenPdfExternally' -Value 0 -Description "Open PDFs in Chrome's own viewer"

    # 2.12 Allow proceeding from the SSL warning page - Disabled
    # Prevents users from bypassing SSL/TLS certificate warnings.
    # The "Advanced > Proceed anyway" link disappears from certificate error pages.
    # This stops a man-in-the-middle attack from working through a click, but it
    # also locks you out of devices with self-signed certificates, such as router,
    # NAS, printer or server management pages. Use another browser for those, or list
    # them in the SSLErrorOverrideAllowedForOrigins policy.
    #Set-ChromePolicy -Name 'SSLErrorOverrideAllowed' -Value 0 -Description 'Disallow proceeding past SSL warnings'
    #------------------
    # The CIS benchmark says to disable this, but it makes Chrome unusable for
    # many home and small-business devices. The policy is left enabled, but the
    # allowlist below lets you add any self-signed sites you need to visit.
    Set-ChromePolicy -Name 'SSLErrorOverrideAllowed' -Value 1 -Description 'Allow proceeding past SSL warnings'

    # 2.13 Disable proceeding from the Safe Browsing warning page - Enabled
    # Prevents users from bypassing Safe Browsing interstitial warnings.
    # The red "Deceptive site ahead" / "Dangerous site" pages can't be clicked
    # through. If Safe Browsing flags a site wrongly, it can't be visited in Chrome
    # until Google removes it from the list.
    Set-ChromePolicy -Name 'DisableSafeBrowsingProceedAnyway' -Value 1 -Description 'Prevent bypassing Safe Browsing warnings'

    # 2.14 Require Site Isolation for every site - Enabled
    # Isolates each site into its own process (Spectre mitigation / stronger isolation).
    # A compromised or malicious page can't read memory belonging to another
    # site's page, such as your bank in another tab. Desktop Chrome already does
    # this by default; the policy stops it being turned off. It uses more memory.
    Set-ChromePolicy -Name 'SitePerProcess' -Value 1 -Description 'Enable Site Isolation for every site'

    # 2.22 Enable TLS Encrypted ClientHello - Enabled
    # Enables Encrypted Client Hello (ECH) for better privacy against network observers.
    # Normally the name of the site you're connecting to travels unencrypted at the
    # start of each HTTPS connection. ECH encrypts it for sites that support it
    # (e.g. many behind Cloudflare). Network filters that block sites by that name
    # can no longer see it, though DNS-based filtering still works.
    Set-ChromePolicy -Name 'EncryptedClientHelloEnabled' -Value 1 -Description 'Enable TLS Encrypted ClientHello (ECH)'

    # 2.28 Enable automatic HTTPS upgrades - Enabled
    # Automatically upgrades HTTP navigations to HTTPS when possible.
    # An http:// link is tried over https:// first, falling back to http:// if the
    # site doesn't support it. This is not HTTPS-only mode: plain HTTP sites still
    # load, without a warning page (that's the separate HttpsOnlyMode policy).
    Set-ChromePolicy -Name 'HttpsUpgradesEnabled' -Value 1 -Description 'Enable automatic HTTPS upgrades'

    # 2.30 Enable Renderer App Container - Enabled
    # Runs renderer processes in an App Container for stronger sandboxing.
    # Renderers (the processes that run web pages) get a tighter Windows sandbox,
    # so an exploited page has even less access to files and the system. Security
    # or DLP software that injects into renderers may stop working there.
    Set-ChromePolicy -Name 'RendererAppContainerEnabled' -Value 1 -Description 'Enable Renderer App Container'

    # Extra (not CIS): JavaScript optimizer - Blocked, except $JsOptimizerAllowedSites
    # Chrome's JavaScript engine (V8) has optimizing compilers that turn
    # frequently run code into fast machine code on the fly. Bugs in them are the
    # most common way real attacks break into Chrome. Blocking them removes that
    # route for every site not on the list.
    # Values: 1 = allow (Chrome's default), 2 = block. Shown in
    # chrome://settings/content/v8 ("JavaScript optimization & security") as
    # managed, and users can't add their own exceptions.
    # Everyday sites feel much the same; heavy web apps (online editors, design
    # tools, web games, big spreadsheets) get noticeably slower, so add any you rely
    # on to $JsOptimizerAllowedSites. If chrome://policy lists this policy as
    # unknown, Chrome is too old for it; update Chrome.
    Set-ChromePolicy -Name 'DefaultJavaScriptOptimizerSetting' -Value 2 -Description 'Block the JavaScript optimizer by default'
    Set-ChromePolicyList -Name 'JavaScriptOptimizerAllowedForSites' -Values $JsOptimizerAllowedSites -Description 'Sites allowed to use the JavaScript optimizer'

    # Extra (not CIS): Chrome Remote Desktop - Blocked
    # Chrome Remote Desktop lets someone with your Google account and PIN (remote
    # access), or anyone given a one-time code (remote support), see and control
    # this PC. Remote support codes are a common tech-support scam.
    # The remote-desktop program on the PC reads these two policies itself, so they
    # also block a copy installed after this script runs. Its service is disabled
    # in Section 3, and its helper extension stays disabled by the extension
    # allowlist above unless its ID is added there.
    Set-ChromePolicy -Name 'RemoteAccessHostAllowRemoteAccessConnections' -Value 0 -Description 'Refuse incoming Chrome Remote Desktop connections'
    Set-ChromePolicy -Name 'RemoteAccessHostAllowRemoteSupportConnections' -Value 0 -Description 'Refuse Chrome Remote Desktop remote support sessions'
    # Blocking the website also stops this PC from connecting out to other
    # computers, which the policies above don't cover. Chrome shows "blocked by
    # your organization" there. This policy blocks any site; add more patterns here
    # (e.g. 'example.com' blocks that domain and its subdomains).
    # Also blocked: the sites of the remote access programs the remotetools
    # step removes ($RemoteAccessSites), so they can't be downloaded again.
    Set-ChromePolicyList -Name 'URLBlocklist' -Values (@('remotedesktop.google.com') + @(Get-BlockedRemoteAccessSite)) -Description 'Block Chrome Remote Desktop and remote access program sites'

    # 3.1.2 Default geolocation setting - Do not allow
    # Blocks sites from accessing physical location by default.
    # Values: 1 = allow, 2 = block, 3 = ask each time. With 2, sites aren't even
    # allowed to ask, so "near me" searches and map sites fall back to rough,
    # IP-based location or a typed address.
    Set-ChromePolicy -Name 'DefaultGeolocationSetting' -Value 2 -Description 'Block geolocation by default'

    # Extra (not CIS): Notifications - Blocked for every site
    # A site allowed to show notifications can pop up "Your PC is infected,
    # call Microsoft support" in the corner of the screen at any time, even
    # with the site closed. That is how most tech-support scams reach people
    # now. Values: 1 = allow, 2 = block, 3 = ask. With 2 sites can't even ask,
    # and permission given before is ignored. Web mail and chat sites lose
    # their pop-up alerts; their apps still have them.
    Set-ChromePolicy -Name 'DefaultNotificationsSetting' -Value 2 -Description 'No site may show notifications'

    # Extra (not CIS): Pop-ups - Blocked, the person may allow a site
    # Chrome blocks pop-ups by default. Links that open a new window still
    # work when clicked; only windows a page opens by itself are blocked, with
    # an icon in the address bar, where the person can allow that site. The
    # DefaultPopupsSetting policy (1 = allow, 2 = block) would lock that
    # setting, and Chrome has no recommended (changeable) form of it, so it
    # isn't set; one set by an earlier run is removed. $PopupsAllowedSites
    # (at the top) are allowed without asking.
    Remove-TrackedValue -Path 'HKLM:\SOFTWARE\Policies\Google\Chrome' -Name 'DefaultPopupsSetting'
    Write-Host "  [Chrome] DefaultPopupsSetting not set  # pop-ups blocked by default; the person may allow a site" -ForegroundColor Green
    Set-ChromePolicyList -Name 'PopupsAllowedForUrls' -Values $PopupsAllowedSites -Description 'Sites allowed to open pop-ups'

    # 3.2.1 Enable Google Cast - Disabled
    # Disables Cast entirely (reduces attack surface and data exposure).
    # The Cast option disappears from Chrome's menu, and tabs, YouTube etc. can't be
    # sent to a Chromecast or Google TV from this browser. Remove this line if you
    # cast from this PC.
    Set-ChromePolicy -Name 'EnableMediaRouter' -Value 0 -Description 'Disable Google Cast'

    # 3.3 Allow websites to query for available payment methods - Disabled
    # Blocks Payment Request API (reduces fingerprinting / data exposure).
    # Sites can't ask Chrome whether you have a saved payment method. That yes/no
    # answer can help a site recognise you. Card payment forms still work.
    Set-ChromePolicy -Name 'PaymentMethodQueryEnabled' -Value 0 -Description 'Disable payment method queries'

    # 3.4 Block third party cookies - Enabled
    # Blocks third-party cookies (privacy / tracking protection).
    # Cookies set by sites embedded in a page (ad and tracking networks) are
    # refused. Some embedded content breaks: sign-in boxes for other sites,
    # comment widgets, and some single sign-on flows. Per-site exceptions can be
    # added in chrome://settings/cookies.
    Set-ChromePolicy -Name 'BlockThirdPartyCookies' -Value 1 -Description 'Block third-party cookies'

    # 3.7 Disable synchronization of data with Google - Enabled
    # Prevents syncing of data (bookmarks, passwords, etc.) to Google accounts.
    # Bookmarks, saved passwords, history, open tabs and extensions stay on this
    # PC only, and passwords saved on your phone won't appear here. You can still
    # sign in to Google websites. Remove this line if you rely on Chrome sync.
    #------------------
    # The CIS benchmark says to disable this, but it makes Chrome unusable for
    # anyone who signs in to Google websites. The policy is left enabled, so sync
    # works, but the value is set to 0 (enabled) instead of 1 (disabled). If you want to follow CIS, change the value below to 1.
    Set-ChromePolicy -Name 'SyncDisabled' -Value 0 -Description 'Enable (default) Google account sync'

    # 3.12 Enable reporting of usage and crash-related data - Disabled
    # Disables telemetry / crash reporting to Google.
    # Usage statistics and crash reports are no longer sent. Nothing changes for
    # you, except that Google won't see your crashes when fixing bugs.
    Set-ChromePolicy -Name 'MetricsReportingEnabled' -Value 0 -Description 'Disable usage and crash reporting'

    # 4.9 Enable AutoFill for credit cards - Disabled
    # Disables credit card autofill (reduces exposure of payment data).
    # Chrome stops offering to save cards and stops filling in saved ones, so a
    # malicious page or infostealer can't get them from Chrome. Cards you've
    # already saved aren't deleted; remove them in chrome://settings/payments.
    Set-ChromePolicy -Name 'AutofillCreditCardEnabled' -Value 0 -Description 'Disable credit card autofill'

    # 5.2 Incognito mode availability - left available
    # Values: 0 = available, 1 = disabled, 2 = forced (every window is Incognito).
    # CIS sets 1, which removes "New Incognito window". That is left at 0 here:
    # history (1.13) and sync (3.7) stay locked on, and Incognito remains usable.
    # To follow CIS, set the value below to 1.
    Set-ChromePolicy -Name 'IncognitoModeAvailability' -Value 0 -Description 'Leave Incognito mode available'

    # Extra (not CIS): search engine locked to Google, Chrome opens on a New Tab
    # Scareware installers change the search engine to a fake one full of scam
    # ads, or the start page to a fake "support" page. RestoreOnStartup 5 opens
    # a New Tab page, so the last session's tabs aren't reopened.
    # Chrome only obeys these on a PC in a domain, joined to Entra ID or
    # enrolled in Chrome Enterprise Core (free): on any other Windows PC it
    # ignores them, so malware can't hijack Chrome through them either.
    # chrome://policy then shows them with an error. They're set anyway, so
    # they take effect if the PC is enrolled.
    Set-ChromePolicy -Name 'DefaultSearchProviderEnabled' -Value 1 -Description 'Search from the address bar'
    Set-ChromePolicy -Name 'DefaultSearchProviderName' -Value 'Google' -Type String -Description 'Search engine name'
    Set-ChromePolicy -Name 'DefaultSearchProviderSearchURL' -Value 'https://www.google.com/search?q={searchTerms}' -Type String -Description 'Search with Google'
    Set-ChromePolicy -Name 'DefaultSearchProviderSuggestURL' -Value 'https://www.google.com/complete/search?client=chrome&q={searchTerms}' -Type String -Description "Google's search suggestions"
    Set-ChromePolicy -Name 'RestoreOnStartup' -Value 5 -Description 'Open a New Tab page on startup'
    $managed = $false
    try { $managed = [bool](Get-CimInstance Win32_ComputerSystem).PartOfDomain } catch { $managed = $false }
    if (-not $managed) {
        try { $managed = [bool](dsregcmd.exe /status 2>$null | Select-String -Pattern 'AzureAdJoined\s*:\s*YES') } catch { $managed = $false }
    }
    if (-not $managed) {
        $enrolled = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Google\Chrome\Enrollment' -ErrorAction SilentlyContinue
        $managed = [bool]($enrolled -and $enrolled.PSObject.Properties['dmtoken'])
    }
    if (-not $managed) {
        Write-Host "  [Chrome] This PC isn't in a domain, Entra ID or Chrome Enterprise Core, so Chrome ignores the search engine and startup policies, and Google's updater ignores the $ChromeUpdateCheckMinutes-minute update check (it checks every 4.5 hours)" -ForegroundColor Yellow
    }

    Write-Host "Chrome policies applied. Verify at chrome://policy/ after restarting Chrome." -ForegroundColor Cyan
}

# ---------------------------------------------------------------
# SECTION 1b: Microsoft Edge, the scam protections from Section 1 (not CIS)
# Windows still opens some links in Edge (Widgets, Search, some Settings
# pages) whatever the default browser is, so the policies that matter most
# against "your computer is infected, call this number" pages are set there
# too. Edge's SmartScreen policies are in Section 10b. Restart Edge to apply;
# edge://policy lists them.
# ---------------------------------------------------------------
function Set-EdgeHardening {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner 'Applying Microsoft Edge Scam Protections' '.'
    $edge = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge'
    $set = {
        param($name, $value, $description)
        Set-TrackedValue -Path $edge -Name $name -Value $value
        Write-Host "  [Edge] $name = $value  # $description" -ForegroundColor Green
    }

    # Scareware blocker: recognises a full-screen fake "Microsoft support" or
    # "virus found" page, leaves full screen, stops its sounds and shows a
    # warning instead. Edge only turns it on by itself on PCs with enough CPU
    # and memory; the policy keeps it on everywhere.
    & $set 'ScarewareBlockerProtectionEnabled' 1 'Scareware blocker on'
    # The same as Chrome (Section 1): no site may show notifications, and
    # downloads SmartScreen knows are malware are blocked (4 needs
    # Edge 100 or later). Pop-ups are blocked by Edge's default, which the
    # person may change for a site; DefaultPopupsSetting would lock it.
    & $set 'DefaultNotificationsSetting' 2 'No site may show notifications'
    Remove-TrackedValue -Path $edge -Name 'DefaultPopupsSetting'
    Write-Host "  [Edge] DefaultPopupsSetting not set  # pop-ups blocked by default; the person may allow a site" -ForegroundColor Green
    Set-ChromePolicyList -Browser Edge -Name 'PopupsAllowedForUrls' -Values $PopupsAllowedSites -Description 'Sites allowed to open pop-ups'
    & $set 'DownloadRestrictions' 4 'Block malicious downloads'
    & $set 'AlwaysOpenPdfExternally' 0 "Open PDFs in Edge's own viewer"
    # Relaunch after an update, as Chrome ($BrowserRelaunchNotification at the top)
    & $set 'RelaunchNotification' $BrowserRelaunchNotification 'Prompt to relaunch after an update (1 = ask, 2 = ask, then relaunch)'
    & $set 'RelaunchNotificationPeriod' ([int]$BrowserRelaunchHours * 3600000) "Relaunch within $BrowserRelaunchHours hours of an update"
    # The same sites as Chrome's URLBlocklist: Chrome Remote Desktop and the
    # remote access programs' sites
    Set-ChromePolicyList -Browser Edge -Name 'URLBlocklist' -Values (@('remotedesktop.google.com') + @(Get-BlockedRemoteAccessSite)) -Description 'Block Chrome Remote Desktop and remote access program sites'

    # Extension allowlist, like Chrome's (Section 1, 2.3): every extension
    # except $ApprovedEdgeExtensions is blocked. Unlike Chrome's, unapproved
    # extensions aren't deleted: Edge keeps some of its own built-in
    # extensions in the same folders, and deleting those would only make Edge
    # put them back. The policy exempts them, and Edge disables the rest
    # itself (edge://extensions shows them turned off, with no way to turn
    # them on). Programs can't add extensions outside the store either
    # (BlockExternalExtensions).
    & $set 'BlockExternalExtensions' 1 'Block external (sideloaded) extensions'
    # Edge's IDs are lowercase too
    $ids = @($ApprovedEdgeExtensions | ForEach-Object { "$_".Trim().ToLowerInvariant() })
    foreach ($id in $ids | Where-Object { $_ -cnotmatch '^[a-p]{32}$' }) {
        Write-Fail "[Edge] '$id' isn't an extension ID (32 letters a-p); left out of the allowlist"
    }
    $allowIds = @($ids | Where-Object { $_ -cmatch '^[a-p]{32}$' } | Sort-Object -Unique)

    # Show what the allowlist leaves on and turns off, so new IDs can be
    # copied into $ApprovedEdgeExtensions
    $installed = @(Get-InstalledBrowserExtension -Browser Edge)
    if ($installed.Count -eq 0) {
        Write-Host "  [Edge] No extensions found in any user's Edge profiles" -ForegroundColor DarkGray
    }
    foreach ($group in $installed | Group-Object Id | Sort-Object { $_.Group[0].Name }) {
        $where = ($group.Group | ForEach-Object { "$($_.User)\$($_.Profile)" }) -join ', '
        $label = "$($group.Group[0].Name) ($($group.Name))  # $where"
        if ($allowIds -contains $group.Name) {
            Write-Host "  [Edge] Approved extension: $label" -ForegroundColor Green
        } else {
            Write-Host "  [Edge] Extension turned off unless built in: $label" -ForegroundColor Yellow
        }
    }
    if ($allowIds.Count -eq 0) {
        Write-Host '  [Edge] No approved extensions listed, so every extension will be disabled' -ForegroundColor Yellow
    }
    Set-ChromePolicyList -Browser Edge -Name 'ExtensionInstallAllowlist' -Values $allowIds -Description 'Approved extensions'
    Set-ChromePolicyList -Browser Edge -Name 'ExtensionInstallBlocklist' -Values @('*') -Description 'Block every extension not on the allowlist'
    Set-AdblockPlusPolicy -Browser Edge
}

# ---------------------------------------------------------------
# SECTION 3: Windows 11 System Services to Disable
# CIS Windows 11 Benchmark v5.0.0 - Section 5 (selected high-value items)
#
# L1 / L2 are CIS profile levels. Level 1 is meant to be safe almost
# everywhere; Level 2 trades away features for security. Several L2 items
# below remove features a home PC may use, so comment out any you need.
# To undo one: Set-Service <name> -StartupType Manual, then Start-Service <name>.
# ---------------------------------------------------------------
function Disable-UnneededService {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner "Disabling Unnecessary Windows Services" '.'

    # Old SMB1 network-neighbourhood browsing. Not installed on Windows 11 unless
    # SMB1 was added back, so this usually reports "not present". The SMB1Protocol
    # Windows feature itself is removed by the smb1 step.
    Disable-ServiceIfExists -Name 'Browser' -Description 'Computer Browser (legacy NetBIOS service - L1)'
    # Downloads and updates offline maps for the Maps app. Nothing else needs it.
    Disable-ServiceIfExists -Name 'MapsBroker' -Description 'Downloaded Maps Manager (L2 - reduces location data exposure)'
    # Game controller input for games that use Microsoft's GameInput API. Some
    # games may stop seeing controllers.
    Disable-ServiceIfExists -Name 'GameInputSvc' -Description 'GameInput Service (L2 - reduces DMA input capture risk)'
    # Lets other computers read and change this PC's registry over the network.
    # Already disabled by default on Windows 11; this makes sure it stays off.
    Disable-ServiceIfExists -Name 'RemoteRegistry' -Description 'Remote Registry (L1 - reduces remote attack surface)'
    # Lets the PC act as a router or VPN server. Not needed to connect to a VPN,
    # only to host one. Disabled by default on Windows 11.
    Disable-ServiceIfExists -Name 'RemoteAccess' -Description 'Routing and Remote Access (L1)'
    # Not CIS: Chrome Remote Desktop's background program, which accepts incoming
    # connections. Only present if Chrome Remote Desktop was set up on this PC.
    # (Unrelated to RemoteAccess above, despite the names.)
    Disable-ServiceIfExists -Name 'chromoting' -Description 'Chrome Remote Desktop Service (blocks remote control of this PC)'
    # The three Xbox services: sign-in, cloud saves and multiplayer networking.
    # Without them, the Xbox app, Game Pass and Xbox Live features in PC games
    # stop working.
    Disable-ServiceIfExists -Name 'XblAuthManager' -Description 'Xbox Live Auth Manager (L2)'
    Disable-ServiceIfExists -Name 'XblGameSave' -Description 'Xbox Live Game Save (L2)'
    Disable-ServiceIfExists -Name 'XboxNetApiSvc' -Description 'Xbox Live Networking (L2)'
}

# ---------------------------------------------------------------
# SECTION 4: Additional High-Value Windows Registry Settings
# (selected from Administrative Templates / Security Options)
# ---------------------------------------------------------------
function Set-SecurityRegistry {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner "Applying Additional Windows Security Registry Settings" '.'

    # Disable AutoAdminLogon (MSS)
    # With automatic logon on, Windows signs in by itself at boot using a password
    # stored in the registry (DefaultPassword), readable by admins and some tools.
    # Setting 0 turns automatic logon off. A password left behind is deleted here.
    # Remove-ItemProperty, not Remove-TrackedValue: the undo file must not contain it.
    $mssPath = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon'
    Set-TrackedValue -Path $mssPath -Name 'AutoAdminLogon' -Value 0
    Write-Host "  [Registry] AutoAdminLogon = 0  # Disable automatic logon (MSS)" -ForegroundColor Green
    $savedPassword = Get-RegistryValueState -Path $mssPath -Name 'DefaultPassword'
    if ($null -ne $savedPassword) {
        Remove-ItemProperty -Path $mssPath -Name 'DefaultPassword' -Force
        Write-Fail '[Registry] A saved automatic-logon password (DefaultPassword) was removed. It was not copied into the registry undo file. Set a normal password sign-in if that account was signing in by itself'
    }

    # WDigest Authentication - Disabled (reduces credential theft risk)
    # When on, Windows keeps a reversible copy of each signed-in user's password in
    # memory (LSASS), which credential dumpers such as Mimikatz read. Windows 10/11
    # already leave it off when the value is absent. Attackers with admin rights set
    # it to 1 and wait for the next sign-in, so setting 0 records the intended
    # state. If you ever find it at 1, treat that as a sign of compromise.
    $wdigestPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecurityProviders\WDigest'
    Set-TrackedValue -Path $wdigestPath -Name 'UseLogonCredential' -Value 0
    Write-Host "  [Registry] WDigest UseLogonCredential = 0  # Disable WDigest (reduces credential exposure in memory)" -ForegroundColor Green
}

# ---------------------------------------------------------------
# SECTION 5: DNS servers and DNS over HTTPS (DoH)
# Uses $DnsServers from the top of the script.
#
# Every physical network adapter (wired, Wi-Fi) gets these DNS servers instead
# of the ones the router or network hands out. Names that only your router
# knows (e.g. nas.lan, or a device's name on the local network) stop resolving.
# A few hotel/airport Wi-Fi sign-in pages and work networks that need their own
# DNS may also have trouble. VPN adapters aren't changed, so a VPN's own DNS
# still works. To undo on one adapter:
#   Set-DnsClientServerAddress -InterfaceIndex <n> -ResetServerAddresses
# Check DoH: Settings > Network & internet > (adapter) > DNS server assignment
# shows "DNS over HTTPS: On" for each server; while browsing,
#   Get-NetTCPConnection -RemoteAddress 9.9.9.9 -RemotePort 443
# shows Windows' encrypted connection to Quad9.
# ---------------------------------------------------------------
function Set-SecureDns {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner "Setting DNS Servers and DNS over HTTPS" '.'

    # Tell Windows each server's DoH address. AutoUpgrade: use DoH whenever an
    # adapter points at this server. AllowFallbackToUdp: if DoH fails, use plain
    # DNS rather than none ("prefer", not "require"). Windows 11 already knows
    # Quad9; OpenDNS has to be added.
    foreach ($server in $DnsServers) {
        try {
            if (Get-DnsClientDohServerAddress -ServerAddress $server.Address -ErrorAction SilentlyContinue) {
                Set-DnsClientDohServerAddress -ServerAddress $server.Address -DohTemplate $server.Template `
                    -AllowFallbackToUdp $true -AutoUpgrade $true -ErrorAction Stop | Out-Null
            } else {
                Add-DnsClientDohServerAddress -ServerAddress $server.Address -DohTemplate $server.Template `
                    -AllowFallbackToUdp $true -AutoUpgrade $true -ErrorAction Stop | Out-Null
            }
            Write-Host "  [DoH] $($server.Address) -> $($server.Template)  # encrypted when possible, plain DNS as fallback" -ForegroundColor Green
        } catch {
            Write-Fail "[DoH] Couldn't set the DoH address for $($server.Address): $($_.Exception.Message)"
        }
    }

    # Turn DoH on system-wide. Values: 1 = prohibit DoH, 2 = allow DoH (use it for
    # servers that support it, fall back otherwise), 3 = require DoH (no fallback;
    # DNS fails if DoH can't be reached). This is the "Configure DNS over HTTPS
    # (DoH) name resolution" Group Policy, which CIS asks to be at least "Allow".
    $dohPolicyPath = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient'
    Set-TrackedValue -Path $dohPolicyPath -Name 'DoHPolicy' -Value 2
    Write-Host "  [Registry] DoHPolicy = 2  # Allow DoH: prefer encrypted DNS, plain DNS as fallback" -ForegroundColor Green

    # Point every physical adapter at the servers. Windows keeps IPv4 and IPv6
    # servers in separate lists, each in the order given.
    $dnsAddresses = @($DnsServers | ForEach-Object { $_.Address })
    $adapters = @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue)
    if ($adapters.Count -eq 0) {
        Write-Fail "[DNS] No physical network adapters found; DNS servers not set"
    }
    $dohChanged = $false
    foreach ($adapter in $adapters) {
        # DoH for each of this adapter's servers: what Settings > Network >
        # (adapter) > DNS server assignment shows as "DNS over HTTPS: On
        # (automatic template)" with "Fallback to plaintext" on. Without it
        # Settings shows Off, and DoH relies on the AutoUpgrade above.
        # DohFlags: 1 = template from the list above, 4 = fallback to plain DNS.
        # Set before the servers, so setting them makes Windows read it; a
        # restart makes sure.
        $dohFlags = 1 -bor 4
        $ifKey = "Registry::HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Services\Dnscache\InterfaceSpecificParameters\$($adapter.InterfaceGuid)\DohInterfaceSettings"
        foreach ($server in $DnsServers) {
            $family = if ($server.Address -like '*:*') { 'Doh6' } else { 'Doh' }
            $dohKey = "$ifKey\$family\$($server.Address)"
            try {
                $was = Get-RegistryValueState -Path $dohKey -Name 'DohFlags'
                Set-TrackedValue -Path $dohKey -Name 'DohFlags' -Value $dohFlags -Type QWord
                if ($null -eq $was -or "$($was.Data)" -ne "$dohFlags") { $dohChanged = $true }
            } catch {
                Write-Fail "[DoH] Couldn't turn on DNS over HTTPS for $($server.Address) on $($adapter.Name): $($_.Exception.Message)"
            }
        }
        try {
            Set-DnsClientServerAddress -InterfaceIndex $adapter.ifIndex -ServerAddresses $dnsAddresses -ErrorAction Stop
            Write-Host "  [DNS] $($adapter.Name): $($dnsAddresses -join ', ') (DNS over HTTPS on, plain DNS as fallback)" -ForegroundColor Green
        } catch {
            Write-Fail "[DNS] Couldn't set DNS servers on $($adapter.Name): $($_.Exception.Message)"
        }
    }
    if ($dohChanged) { Add-RestartReason 'DNS over HTTPS was turned on for the network adapters' }
    # Forget answers from the old servers so the new ones are used straight away
    Clear-DnsClientCache -ErrorAction SilentlyContinue
}

# ---------------------------------------------------------------
# SECTION 5b: Hosts file restored to the default (not CIS)
# Windows looks names up in the hosts file before asking DNS, so a line in it
# overrides DNS over HTTPS and everything in Section 5. Malware adds lines
# that send a bank, email or update site to its own server, or point
# security sites at nothing so updates fail.
# Each run compares the file's entries (comments and spacing aside) with
# Windows' default plus $ApprovedHostsEntries at the top. If they differ, the
# file is backed up to the log folder, rewritten, and the change reported
# as a failure with the lines removed, so it shows in the summary.
# Also put back if changed:
#   - DataBasePath: the registry setting for the folder Windows reads the
#     hosts file from. Malware can point it at a folder of its own, which
#     leaves the real hosts file looking untouched.
#   - Permissions: only administrators and SYSTEM should be able to change
#     the file. If anyone else can, they're reset to the folder's defaults.
# ---------------------------------------------------------------
function Repair-HostsFile {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner 'Checking the Hosts File' '.'

    # Where Windows reads hosts from
    $tcpip = 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters'
    $defaultDir = '%SystemRoot%\System32\drivers\etc'
    $tcpipValues = Get-ItemProperty -Path $tcpip -ErrorAction SilentlyContinue
    $dbPath = if ($tcpipValues -and $tcpipValues.PSObject.Properties['DataBasePath']) { $tcpipValues.DataBasePath } else { $null }
    # Compare expanded, since the value is usually stored unexpanded
    if ($dbPath -and [Environment]::ExpandEnvironmentVariables($dbPath) -ne [Environment]::ExpandEnvironmentVariables($defaultDir)) {
        Set-TrackedValue -Path $tcpip -Name 'DataBasePath' -Value $defaultDir -Type ExpandString
        Write-Fail "[Hosts] Windows was reading the hosts file from $dbPath; set back to $defaultDir"
    }
    $hosts = Join-Path ([Environment]::ExpandEnvironmentVariables($defaultDir)) 'hosts'

    # Windows' default file: all comments, so every name goes to DNS
    $default = @(
        '# Copyright (c) 1993-2009 Microsoft Corp.'
        '#'
        '# This is a sample HOSTS file used by Microsoft TCP/IP for Windows.'
        '#'
        '# This file contains the mappings of IP addresses to host names. Each'
        '# entry should be kept on an individual line. The IP address should'
        '# be placed in the first column followed by the corresponding host name.'
        '# The IP address and the host name should be separated by at least one'
        '# space.'
        '#'
        '# Additionally, comments (such as these) may be inserted on individual'
        "# lines or following the machine name denoted by a '#' symbol."
        '#'
        '# For example:'
        '#'
        '#      102.54.94.97     rhino.acme.com          # source server'
        '#       38.25.63.10     x.acme.com              # x client host'
        ''
        '# localhost name resolution is handled within DNS itself.'
        "#`t127.0.0.1       localhost"
        "#`t::1             localhost"
    )

    # An entry as "ip name name...": comments dropped, spacing and case evened out
    function ConvertTo-HostsEntry([string]$line) {
        $words = @(($line -replace '#.*$', '').Trim() -split '\s+' | Where-Object { $_ })
        if ($words.Count -lt 2) { return }
        (@($words[0]) + @($words[1..($words.Count - 1)] | ForEach-Object { $_.ToLowerInvariant() })) -join ' '
    }
    $approved = @($ApprovedHostsEntries | ForEach-Object { ConvertTo-HostsEntry $_ } | Where-Object { $_ })
    foreach ($line in $ApprovedHostsEntries) {
        if (-not (ConvertTo-HostsEntry $line)) {
            Write-Fail "[Hosts] '$line' in `$ApprovedHostsEntries isn't an IP address followed by a name; left out"
        }
    }

    $current = @()
    $exists = Test-Path -LiteralPath $hosts
    if ($exists) {
        $current = @(Get-Content -LiteralPath $hosts | ForEach-Object { ConvertTo-HostsEntry $_ } | Where-Object { $_ })
    }
    $extra = @($current | Where-Object { $approved -notcontains $_ })
    $missing = @($approved | Where-Object { $current -notcontains $_ })

    if ($exists -and $extra.Count -eq 0 -and $missing.Count -eq 0) {
        Write-Host "  [Hosts] Unchanged (approved entries: $($current.Count), nothing else)" -ForegroundColor Green
    } else {
        if ($exists) {
            $backup = Join-Path $LogDir "hosts-$(Get-Date -Format yyyyMMdd-HHmmss-fff).txt"
            Copy-Item -LiteralPath $hosts -Destination $backup -Force
        }
        $content = $default
        if ($approved) { $content += @('', '# Approved entries (win11.restrict.and.scan.ps1 $ApprovedHostsEntries)') + $approved }
        # A read-only hosts file has to be made writable, then put back as it was
        $readOnly = $exists -and (Get-Item -LiteralPath $hosts).IsReadOnly
        try {
            if ($readOnly) { Set-ItemProperty -LiteralPath $hosts -Name IsReadOnly -Value $false }
            Set-Content -LiteralPath $hosts -Value $content -Encoding ASCII -Force
        } finally {
            # Put the flag back even when the write fails, or a locked file stays writable
            if ($readOnly) {
                try { Set-ItemProperty -LiteralPath $hosts -Name IsReadOnly -Value $true } catch {
                    Write-Fail "[Hosts] Couldn't put the read-only flag back: $($_.Exception.Message)"
                }
            }
        }
        Clear-DnsClientCache -ErrorAction SilentlyContinue

        if (-not $exists) {
            Write-Fail "[Hosts] The hosts file was missing; recreated it"
        } elseif ($extra) {
            Write-Fail "[Hosts] Removed $($extra.Count) unapproved entries (backup: $backup): $($extra -join '; ')"
        } else {
            Write-Host "  [Hosts] Added $($missing.Count) approved entries (backup: $backup)" -ForegroundColor Green
        }
    }

    # Permissions: anyone other than administrators, SYSTEM and TrustedInstaller
    # able to write it means they've been loosened. Only the rights that allow a
    # change count (Modify and FullControl also contain the read rights every
    # user has): write and append data, write attributes, delete, change
    # permissions, take ownership, and the generic write and all rights.
    $writeRights = 0x2 -bor 0x4 -bor 0x10 -bor 0x100 -bor 0x10000 -bor 0x40000 -bor 0x80000 -bor 0x40000000 -bor 0x10000000
    $trusted = 'S-1-5-32-544', 'S-1-5-18', 'S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464'
    $loose = @((Get-Acl -LiteralPath $hosts).Access | Where-Object {
        $_.AccessControlType -eq 'Allow' -and ([int]$_.FileSystemRights -band $writeRights) -and
        $(try { $_.IdentityReference.Translate([System.Security.Principal.SecurityIdentifier]).Value } catch { '' }) -notin $trusted
    })
    if ($loose) {
        icacls.exe $hosts /reset | Out-Null
        if ($LASTEXITCODE -ne 0) {
            Write-Fail "[Hosts] $(($loose.IdentityReference) -join ', ') can change the hosts file, and resetting its permissions failed (icacls exit $LASTEXITCODE)"
        } else {
            Write-Fail "[Hosts] $(($loose.IdentityReference) -join ', ') could change the hosts file; permissions reset to the folder's defaults"
        }
    } else {
        Write-Host "  [Hosts] Permissions: only administrators and SYSTEM can change it" -ForegroundColor Green
    }
}

# ---------------------------------------------------------------
# SECTION 5c: Proxy settings removed (not CIS)
# A proxy sees, and can change, everything a program sends through it.
# Malware and adware set one to watch or rewrite browsing, often as a setup
# script (PAC) URL, which picks a proxy for each site. A home PC doesn't need
# one, so every run removes them and reports each as a failure, with the
# address, so it shows in the summary:
#   - Windows' proxy (Settings > Network & internet > Proxy: "Use a proxy
#     server" and "Use setup script") for each user, the Default profile and
#     the PC (which a policy can make apply to everyone). Windows also keeps
#     them in the binary values under Internet Settings\Connections: one per
#     connection, plus the last settings in use.
#   - WinHTTP's proxy (netsh winhttp show proxy), which Windows services such
#     as Windows Update and Defender's updates use.
#   - Policies that set a proxy, or that stop the proxy settings being changed
#     so the user can't turn it off, and Chrome and Edge proxy policies.
#   - HTTP_PROXY, HTTPS_PROXY, FTP_PROXY and ALL_PROXY environment variables,
#     which git, curl, Python, winget and Cygwin use, for each user and the PC.
# "Automatically detect settings" (WPAD) and the bypass list are left as they
# are. The old values go in the undo file. A proxy you do want, such as a work
# one, would be removed every run.
# Programs already open (browsers) keep using the old proxy until they're
# restarted, and environment variables change at the next sign-in, so it asks
# for a restart.
# ---------------------------------------------------------------
function Remove-ProxySetting {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    $count = @{ n = 0 }
    function Report([string]$m) { Write-Fail "[Proxy] $m"; $count.n += 1 }

    # Windows' proxy settings, as one binary value per connection: version,
    # a counter of changes, flags, then the proxy server, the bypass list and
    # the setup script URL (each a length and its text), then what
    # "Automatically detect settings" found. Flags: 1 direct, 2 proxy server,
    # 4 setup script, 8 automatically detect. WinHttpSettings starts the same,
    # with no setup script. $null if it isn't laid out like that.
    function Read-ConnectionBlob([byte[]]$b) {
        if ($b.Length -lt 12) { return $null }
        $strings = [System.Collections.Generic.List[string]]::new()
        $i = 12
        while ($strings.Count -lt 3 -and $i + 4 -le $b.Length) {
            $len = [BitConverter]::ToInt32($b, $i)
            if ($len -lt 0 -or $i + 4 + $len -gt $b.Length) { break }
            $strings.Add([Text.Encoding]::ASCII.GetString($b, $i + 4, $len).TrimEnd([char]0))
            $i += 4 + $len
        }
        [pscustomobject]@{ Flags = [BitConverter]::ToInt32($b, 8); Strings = $strings.ToArray(); End = $i }
    }

    # The same value with the proxy server and setup script off and their text
    # removed, "direct" on, and the counter moved on so Windows sees a change
    function Clear-ConnectionBlob([byte[]]$b, $info) {
        $out = [System.Collections.Generic.List[byte]]::new()
        $out.AddRange([byte[]]$b[0..3])
        $out.AddRange([BitConverter]::GetBytes([int](([long][BitConverter]::ToInt32($b, 4) + 1) -band 0x7FFFFFFF)))
        $out.AddRange([BitConverter]::GetBytes([int](($info.Flags -band (-bnot 6)) -bor 1)))
        foreach ($s in $info.Strings) { $out.AddRange([BitConverter]::GetBytes([int]0)) }
        if ($info.End -lt $b.Length) { $out.AddRange([byte[]]$b[$info.End..($b.Length - 1)]) }
        , $out.ToArray()
    }

    # An Internet Settings key: ProxyEnable/ProxyServer, AutoConfigURL, and
    # the Connections values. One report per key, however many places hold it.
    function Repair-InternetSetting([string]$key, [string]$label) {
        if (-not (Test-Path -LiteralPath $key)) { return }
        $v = Get-ItemProperty -LiteralPath $key
        $what = [System.Collections.Generic.List[string]]::new()
        $winhttp = $null
        if ($v.PSObject.Properties['ProxyEnable'] -and "$($v.ProxyEnable)" -notin '', '0') {
            $server = if ($v.PSObject.Properties['ProxyServer']) { "$($v.ProxyServer)" } else { '(none given)' }
            $what.Add("proxy server $server")
            Set-TrackedValue -Path $key -Name 'ProxyEnable' -Value 0
            Remove-TrackedValue -Path $key -Name 'ProxyServer'
        }
        if ($v.PSObject.Properties['AutoConfigURL'] -and "$($v.AutoConfigURL)") {
            $what.Add("setup script $($v.AutoConfigURL)")
            Remove-TrackedValue -Path $key -Name 'AutoConfigURL'
        }
        $conn = "$key\Connections"
        if (Test-Path -LiteralPath $conn) {
            $ck = Get-Item -LiteralPath $conn
            foreach ($n in $ck.GetValueNames()) {
                if ("$($ck.GetValueKind($n))" -ne 'Binary') { continue }
                $b = [byte[]]$ck.GetValue($n)
                $info = Read-ConnectionBlob $b
                if (-not $info -or ($info.Flags -band 6) -eq 0) { continue }
                $d = @()
                if ($info.Flags -band 2) {
                    $d += if ($info.Strings.Count -ge 1 -and $info.Strings[0]) { "proxy server $($info.Strings[0])" } else { 'a proxy server' }
                }
                if ($info.Flags -band 4) {
                    $d += if ($info.Strings.Count -ge 3 -and $info.Strings[2]) { "setup script $($info.Strings[2])" } else { 'a setup script' }
                }
                if ($n -eq 'WinHttpSettings') {
                    $winhttp = $d -join ', '
                } else {
                    # The same proxy is usually in ProxyServer and two of these
                    foreach ($x in $d) { if (-not $what.Contains($x)) { $what.Add($x) } }
                }
                Set-TrackedValue -Path $conn -Name $n -Value (Clear-ConnectionBlob $b $info) -Type Binary
            }
        }
        if ($what.Count) { Report "${label}: Windows proxy settings used $($what -join ', '); removed" }
        if ($winhttp) { Report "WinHTTP (Windows services) used $winhttp; removed" }
    }

    # Policies that grey out the proxy settings so they can't be turned off
    function Repair-ProxyLock([string]$key, [string]$label) {
        if (-not (Test-Path -LiteralPath $key)) { return }
        $v = Get-ItemProperty -LiteralPath $key
        foreach ($n in 'Proxy', 'Autoconfig') {
            if ($v.PSObject.Properties[$n] -and "$($v.$n)" -ne '0') {
                Report "${label}: a policy stopped the proxy settings being changed ($n); removed"
                Remove-TrackedValue -Path $key -Name $n
            }
        }
    }

    # Chrome and Edge proxy policies. Only "direct" or "use Windows' settings"
    # on its own is left: it isn't a proxy.
    function Repair-BrowserProxyPolicy([string]$key, [string]$label) {
        if (-not (Test-Path -LiteralPath $key)) { return }
        $v = Get-ItemProperty -LiteralPath $key
        $set = @('ProxyMode', 'ProxyServerMode', 'ProxyServer', 'ProxyPacUrl', 'ProxyBypassList', 'ProxySettings' |
            Where-Object { $v.PSObject.Properties[$_] })
        if ($set.Count -eq 0) { return }
        if ($set.Count -eq 1 -and (($set[0] -eq 'ProxyMode' -and "$($v.ProxyMode)" -in 'direct', 'system') -or
                ($set[0] -eq 'ProxyServerMode' -and "$($v.ProxyServerMode)" -in '0', '3'))) { return }
        Report "${label}: $(($set | ForEach-Object { "$_=$($v.$_)" }) -join ', '); removed"
        foreach ($n in $set) { Remove-TrackedValue -Path $key -Name $n }
    }

    # Environment variables (value names aren't case-sensitive, nor is -in)
    function Repair-ProxyVariable([string]$key, [string]$label) {
        if (-not (Test-Path -LiteralPath $key)) { return }
        $k = Get-Item -LiteralPath $key
        foreach ($n in $k.GetValueNames()) {
            if ($n -notin 'HTTP_PROXY', 'HTTPS_PROXY', 'FTP_PROXY', 'ALL_PROXY') { continue }
            Report "${label}: environment variable $n=$($k.GetValue($n, $null, 'DoNotExpandEnvironmentNames')); removed"
            Remove-TrackedValue -Path $key -Name $n
        }
    }

    $is = 'Software\Microsoft\Windows\CurrentVersion\Internet Settings'
    $policyIs = 'Software\Policies\Microsoft\Windows\CurrentVersion\Internet Settings'
    $lock = 'Software\Policies\Microsoft\Internet Explorer\Control Panel'

    # The PC (and WinHTTP, whose value is in the PC's Connections key)
    Repair-InternetSetting "HKLM:\$is" 'The PC'
    Repair-InternetSetting "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Internet Settings" 'The PC (32-bit programs)'
    Repair-InternetSetting "HKLM:\$policyIs" 'A PC policy'
    Repair-ProxyLock "HKLM:\$lock" 'The PC'
    Repair-BrowserProxyPolicy 'HKLM:\SOFTWARE\Policies\Google\Chrome' 'A Chrome policy'
    Repair-BrowserProxyPolicy 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' 'An Edge policy'
    Repair-ProxyVariable 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment' 'The PC'

    Invoke-InEachUserHive {
        param($root, $label)
        Repair-InternetSetting "$root\$is" $label
        Repair-InternetSetting "$root\$policyIs" "$label (policy)"
        Repair-ProxyLock "$root\$lock" $label
        Repair-BrowserProxyPolicy "$root\Software\Policies\Google\Chrome" "$label (Chrome policy)"
        Repair-BrowserProxyPolicy "$root\Software\Policies\Microsoft\Edge" "$label (Edge policy)"
        Repair-ProxyVariable "$root\Environment" $label
    }

    if ($count.n -eq 0) {
        Write-Host "  [Proxy] No proxy set: Windows (each user and the PC), WinHTTP, policies, Chrome, Edge and environment variables" -ForegroundColor Green
    } else {
        Add-RestartReason 'A proxy was removed; programs already running may still use it'
    }
}

# ---------------------------------------------------------------
# SECTION 6: PowerShell and script protections
# Aimed at "ClickFix" tricks: a fake CAPTCHA or error page copies a command
# to the clipboard and tells the user to press Win+R (or open Terminal),
# paste and press Enter. Typically: powershell -w hidden -c "iwr <url> | iex".
# None of this stops a determined user, but it breaks the usual commands, stops
# what they download from running, and records what ran.
# Execution policy isn't used: it only covers .ps1 files, not pasted
# commands, and -ExecutionPolicy Bypass skips it.
# ---------------------------------------------------------------
function Set-ScriptProtection {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner "Applying PowerShell and Script Protections" '.'

    $mpMode = Get-DefenderMode
    if ($mpMode -ne 'Normal') {
        Write-Fail "[ASR] Defender isn't the active antivirus (mode: $mpMode); ASR rules not set"
    } else {
        # Actions already stored for one rule, in order. Defender uses the first.
        # $null when the preference isn't set, so a missing list isn't one empty entry.
        function Get-AsrActions {
            param([Parameter(Mandatory)][string]$RuleId)
            $pref = Get-MpPreference
            $rawIds = $pref.AttackSurfaceReductionRules_Ids
            $rawActions = $pref.AttackSurfaceReductionRules_Actions
            if ($null -eq $rawIds) { return @() }
            $ids = @($rawIds)
            $actions = @($rawActions)
            $found = @()
            for ($n = 0; $n -lt $ids.Count; $n++) {
                if ("$($ids[$n])".ToLowerInvariant() -eq $RuleId -and $n -lt $actions.Count) {
                    $found += ,$actions[$n]
                }
            }
            return $found
        }
        foreach ($id in $asrRules.Keys) {
            $actionsNow = @(Get-AsrActions $id)
            # One Block entry is the state we want. Anything else (missing, Audit,
            # Warn, or a copy appended by an earlier run) is cleared and set again.
            # Add-MpPreference only appends, and Defender keeps the first copy.
            $already = ($actionsNow.Count -eq 1 -and [int]$actionsNow[0] -eq 1)
            if (-not $already) {
                try {
                    $guard = 0
                    while (($actionsNow = @(Get-AsrActions $id)).Count -gt 0 -and $guard -lt 30) {
                        $guard += 1
                        Remove-MpPreference -AttackSurfaceReductionRules_Ids $id `
                            -AttackSurfaceReductionRules_Actions ([int]$actionsNow[0]) -ErrorAction Stop
                    }
                    if (@(Get-AsrActions $id).Count -gt 0) {
                        Write-Fail "[ASR] Couldn't clear the old copies of '$($asrRules[$id])'"
                        continue
                    }
                    Add-MpPreference -AttackSurfaceReductionRules_Ids $id `
                        -AttackSurfaceReductionRules_Actions Enabled -ErrorAction Stop
                } catch {
                    Write-Fail "[ASR] Couldn't set '$($asrRules[$id])': $($_.Exception.Message)"
                    continue
                }
            }
            # 1 = block (0 = off, 2 = audit only, 6 = warn)
            $after = @(Get-AsrActions $id)
            if ($after.Count -ge 1 -and [int]$after[0] -eq 1) {
                Write-Host "  [ASR] Block: $($asrRules[$id])" -ForegroundColor Green
            } else {
                Write-Fail "[ASR] '$($asrRules[$id])' didn't take effect (check Tamper Protection or other management)"
            }
        }
    }

    # The Run dialog (Win+R) is left on. Earlier versions of this script turned
    # it off with the NoRun policy, which also stops File Explorer opening a
    # typed path such as C:\ProgramData ("restrictions in effect on this
    # computer"). That policy is removed here; the ASR rules above and script
    # block logging below cover the same tricks.
    $explorerPolicy = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer'
    if (Get-RegistryValueState -Path $explorerPolicy -Name 'NoRun') {
        Remove-TrackedValue -Path $explorerPolicy -Name 'NoRun'
        Write-Host '  [Registry] NoRun removed: the Run dialog and typed paths in File Explorer work again (after sign-out or an Explorer restart)' -ForegroundColor Green
    }

    # PowerShell Script Block Logging - Enabled (CIS)
    # Records the full text of every PowerShell command and script that runs,
    # after decoding, so obfuscated or encoded commands are logged readable. It
    # detects rather than prevents. Logs land in Event Viewer: Applications and
    # Services Logs > Microsoft > Windows > PowerShell > Operational, event 4104.
    # PowerShell 7 (pwsh) has its own policy key and logs to PowerShellCore >
    # Operational. Secrets typed into commands are logged too.
    Set-RegistryValue -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging' `
        -Name 'EnableScriptBlockLogging' -Value 1 -Description 'Log every PowerShell command (Windows PowerShell)'
    Set-RegistryValue -Path 'HKLM:\SOFTWARE\Policies\Microsoft\PowerShellCore\ScriptBlockLogging' `
        -Name 'EnableScriptBlockLogging' -Value 1 -Description 'Log every PowerShell command (PowerShell 7)'
    # The log's default 15 MB fills in days with full command text; at 100 MB it
    # keeps weeks, and the oldest entries are overwritten first.
    wevtutil sl 'Microsoft-Windows-PowerShell/Operational' /ms:104857600
    if ($LASTEXITCODE -ne 0) {
        Write-Fail "[Logging] Couldn't enlarge the PowerShell log (wevtutil exit $LASTEXITCODE)"
    } else {
        Write-Host "  [Logging] PowerShell Operational log max size = 100 MB" -ForegroundColor Green
    }

    # Remove PowerShell 2.0
    # PowerShell 2.0 predates script block logging and Defender's script scanning
    # (AMSI), so attacks run "powershell -version 2" to avoid both. Recent
    # Windows 11 updates remove it entirely; this makes sure. Nothing current
    # needs it. Listing every Windows feature takes a few seconds.
    try {
        $ps2 = Get-WindowsOptionalFeature -Online -ErrorAction Stop |
            Where-Object { $_.FeatureName -eq 'MicrosoftWindowsPowerShellV2Root' }
        $ps2State = if ($ps2) { "$($ps2.State)" } else { 'Disabled' }
        if ($ps2State -eq 'DisablePending') {
            Write-Host '  [Feature] PowerShell 2.0 removal finishes at the next restart' -ForegroundColor Yellow
            Add-RestartReason 'Removing PowerShell 2.0 finishes at the next restart'
        } elseif ($ps2State -notlike 'Enable*') {
            Write-Host "  [Feature] PowerShell 2.0 already removed" -ForegroundColor Green
        } else {
            $result = Disable-WindowsOptionalFeature -Online -FeatureName 'MicrosoftWindowsPowerShellV2Root' -NoRestart -ErrorAction Stop
            if ($result.RestartNeeded) {
                Add-RestartReason 'Removing PowerShell 2.0 finishes at the next restart'
            }
            $note = if ($result.RestartNeeded) { ' (finishes at the next restart)' } else { '' }
            Write-Host "  [Feature] PowerShell 2.0 removed$note" -ForegroundColor Green
        }
    } catch {
        Write-Fail "[Feature] Couldn't check or remove PowerShell 2.0: $($_.Exception.Message)"
    }

    # Windows Script Host - Disabled
    # Windows Script Host runs .js, .jse, .vbs, .vbe and .wsf files (wscript.exe,
    # cscript.exe). Malicious email attachments and downloads use these, and the
    # same pasted-command tricks use them as an alternative to PowerShell. Once
    # off, running one shows "Windows Script Host access is disabled on this
    # machine".
    # IgnoreUserSettings stops a per-user setting (which any program can write
    # without admin rights) from turning it back on. The WOW6432Node key covers
    # the 32-bit copies of wscript and cscript.
    # Breaks: Windows' slmgr.vbs (activation) and Office's ospp.vbs, plus any old
    # .vbs scripts you use; set Enabled back to 1 to run them. The setting is
    # checked by wscript.exe and cscript.exe, so PowerShell's WScript.Shell object
    # (used to read shortcuts) should keep working. mshta (.hta files) is a
    # separate program and isn't affected.
    foreach ($wshPath in 'HKLM:\SOFTWARE\Microsoft\Windows Script Host\Settings',
                         'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows Script Host\Settings') {
        Set-RegistryValue -Path $wshPath -Name 'Enabled' -Value 0 -Description "Disable Windows Script Host ($(if ($wshPath -like '*WOW6432Node*') { '32-bit' } else { '64-bit' }))"
        Set-RegistryValue -Path $wshPath -Name 'IgnoreUserSettings' -Value 1 -Description 'Users can''t turn Windows Script Host back on'
    }
}

# ---------------------------------------------------------------
# SECTION 6b: Scheduled task history (not CIS)
# Task Scheduler's history (each task's History tab, and "Enable All Tasks
# History") is one event log for all tasks, and Windows ships with it off.
# On, it records every time a task starts, finishes (with its exit code),
# is skipped or fails, so you can see whether the daily run happened. It
# also records every task that is created, changed or deleted (events 106,
# 140, 141), which is how a lot of malware makes itself start again.
# Event Viewer: Applications and Services Logs > Microsoft > Windows >
# TaskScheduler > Operational. Its default 10 MB is a few days on a busy PC;
# at 100 MB it keeps weeks, the oldest overwritten first. A bigger size that
# was set some other way is left alone.
# Malware that wants to hide its task turns the log off, so if an earlier
# run turned it on (noted in the log folder) and it's off again, that's a
# failure. Turn it off in Task Scheduler > Action > Disable All Tasks
# History, after taking this step out of the script.
# ---------------------------------------------------------------
function Enable-TaskHistory {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner 'Turning On Scheduled Task History' '.'

    $logName = 'Microsoft-Windows-TaskScheduler/Operational'
    $size = 100MB
    $marker = Join-Path $LogDir 'taskhistory-on.txt'
    try {
        $cfg = New-Object System.Diagnostics.Eventing.Reader.EventLogConfiguration $logName
    } catch {
        Write-Fail "[Logging] Couldn't read the Task Scheduler log settings: $($_.Exception.Message)"
        return
    }
    $wasOn = [bool]$cfg.IsEnabled
    $oldSize = [long]$cfg.MaximumSizeInBytes
    if (-not $wasOn -or $oldSize -lt $size) {
        try {
            if (-not $wasOn) { $cfg.IsEnabled = $true }
            if ($oldSize -lt $size) { $cfg.MaximumSizeInBytes = $size }
            $cfg.SaveChanges()
        } catch {
            Write-Fail "[Logging] Couldn't turn on scheduled task history: $($_.Exception.Message)"
            return
        }
    }

    # Read back what Windows is using
    $now = New-Object System.Diagnostics.Eventing.Reader.EventLogConfiguration $logName
    if (-not $now.IsEnabled) {
        Write-Fail "[Logging] Scheduled task history didn't turn on (a policy may be holding it off)"
        return
    }
    if ($wasOn) {
        Write-Host '  [Logging] Scheduled task history: on' -ForegroundColor Green
    } elseif (Test-Path -LiteralPath $marker) {
        Write-Fail '[Logging] Scheduled task history had been turned off since an earlier run turned it on; turned back on. Unless you did that, something may have been hiding what a task does'
    } else {
        Write-Host '  [Logging] Scheduled task history: turned on' -ForegroundColor Green
    }
    $mb = [Math]::Round($now.MaximumSizeInBytes / 1MB)
    if ($oldSize -lt $size) {
        Write-Host "  [Logging] Task Scheduler log max size = $mb MB (was $([Math]::Round($oldSize / 1MB)) MB)" -ForegroundColor Green
    } else {
        Write-Host "  [Logging] Task Scheduler log max size = $mb MB" -ForegroundColor Green
    }
    Set-Content -LiteralPath $marker -Encoding ASCII -Value "Scheduled task history turned on by win11.restrict.and.scan.ps1; last checked $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
}

# ---------------------------------------------------------------
# SECTION 7: Microsoft Office
# CIS Microsoft Office Enterprise Benchmark v1.2.0, Level 1. It covers the
# desktop Office apps installed on the PC (Microsoft 365 Apps, Office
# 2016/2019/2021/2024, which all use the "16.0" policy keys): Access,
# Excel, Outlook, PowerPoint, Publisher and Word. (CIS's "Microsoft 365
# Foundations" benchmark is a different one, for the cloud tenant.)
#
# Most Office policies are per user, so they're written into every user
# account's registry, plus the Default profile that new accounts are copied
# from. Accounts that aren't signed in have their registry loaded briefly.
#
# Changed from CIS for a stand-alone home PC (CIS says the benchmark is
# written for domain-joined PCs and may need tailoring):
#   2.3.22.2 'Block signing into Office: Org ID only' - skipped. It blocks
#     personal Microsoft accounts, which a home Microsoft 365 subscription
#     needs in order to activate.
#   2.5.1.2.1 'Authentication with Exchange server: Kerberos' - skipped.
#     Kerberos needs a company domain; it would break home email accounts.
# Fixed where the benchmark points at the wrong key or value:
#   1.1.4.1.14 uses FEATURE_WINDOW_RESTRICTIONS (CIS repeats 1.1.4.1.13's key)
#   2.2.4.7.2.3.4/5 use Excel's file validation key (CIS gives Word's)
#   2.6.6.6.2.1.1 uses powerpoint\security\fileblock (CIS has excel\powerpoint)
#   2.5.14.3.3.2/3 use promptoomaddressbookaccess and promptoomformulaaccess
#     (CIS repeats other items' value names); CIS's names are set as well
# Level 2 items aren't applied: they turn off all trusted locations, Office's
# online content and services, and show all email as plain text.
#
# Expect after running:
#   - Macros only run if signed by a publisher you've chosen to trust. Others
#     are blocked without a prompt, so there's no "Enable Content" button.
#   - Add-ins must be signed by a trusted publisher. Unsigned ones are
#     disabled without a prompt.
#   - Old binary files (.doc, .xls, .ppt) and older formats open in
#     Protected View; "Enable Editing" lets them be edited and saved as
#     .docx/.xlsx/.pptx (see $OfficeBlockedFileBehavior at the top).
#   - Other programs can't send mail or read the address book through
#     Outlook (some scanners and accounting apps do this).
#   - Junk mail filtering is set to High; check the Junk folder at first.
# Settings take effect the next time each Office app starts.
# ---------------------------------------------------------------
function Set-OfficeHardening {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner "Applying Microsoft Office Protections" '.'

    if (-not ((Test-Path 'HKLM:\SOFTWARE\Microsoft\Office\ClickToRun\Configuration') -or
              (Test-Path 'HKLM:\SOFTWARE\Microsoft\Office\16.0'))) {
        Write-Host "  [Office] Office isn't installed; the settings are applied anyway, ready for when it is" -ForegroundColor DarkGray
    }

    # --- Machine-wide settings ---

    $officeExes = 'excel.exe', 'msaccess.exe', 'mspub.exe', 'onenote.exe', 'outlook.exe',
                  'powerpnt.exe', 'visio.exe', 'winproj.exe', 'winword.exe'

    # 1.1.4.1.1-14 IE Security - Enabled for every Office app
    # Office uses Internet Explorer's engine for web content inside documents
    # (web pages, embedded HTML). These turn on IE's own safety restrictions
    # for the Office programs: no add-ons or ActiveX installs, no silent
    # downloads, no zone elevation, stricter file type checks, and so on. The
    # WOW6432Node copy covers 32-bit Office.
    $ieFeatures = [ordered]@{
        FEATURE_ADDON_MANAGEMENT                = 'Add-on Management'
        FEATURE_SAFE_BINDTOOBJECT               = 'Bind to object'
        FEATURE_MIME_HANDLING                   = 'Consistent Mime Handling'
        FEATURE_HTTP_USERNAME_PASSWORD_DISABLE  = 'Disable user name and password'
        FEATURE_SECURITYBAND                    = 'Information Bar'
        FEATURE_LOCALMACHINE_LOCKDOWN           = 'Local Machine Zone Lockdown Security'
        FEATURE_MIME_SNIFFING                   = 'Mime Sniffing Safety Feature'
        FEATURE_VALIDATE_NAVIGATE_URL           = 'Navigate URL'
        FEATURE_OBJECT_CACHING                  = 'Object Caching Protection'
        FEATURE_ZONE_ELEVATION                  = 'Protection From Zone Elevation'
        FEATURE_RESTRICT_ACTIVEXINSTALL         = 'Restrict ActiveX Install'
        FEATURE_RESTRICT_FILEDOWNLOAD           = 'Restrict File Download'
        FEATURE_UNC_SAVEDFILECHECK              = 'Saved from URL'
        FEATURE_WINDOW_RESTRICTIONS             = 'Scripted Window Security Restrictions'
    }
    foreach ($root in 'HKLM:\SOFTWARE\Microsoft\Internet Explorer\Main\FeatureControl',
                      'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Internet Explorer\Main\FeatureControl') {
        foreach ($feature in $ieFeatures.Keys) {
            $key = "$root\$feature"
            foreach ($exe in $officeExes) {
                Set-TrackedValue -Path $key -Name $exe -Value 1
            }
        }
    }
    Write-Host "  [Office] IE security restrictions on for Office's web content ($($ieFeatures.Count) features, CIS 1.1.4.1.1-14)" -ForegroundColor Green

    # 1.1.5.1 Enable Automatic Updates - Enabled
    # 1.1.5.2 Hide option to enable or disable updates - Enabled
    # Most real attacks on Office use bugs that are already patched. Office keeps
    # updating itself, and the option to turn updates off is hidden.
    $officeUpdatePath = 'HKLM:\SOFTWARE\Policies\Microsoft\Office\16.0\Common\OfficeUpdate'
    Set-RegistryValue -Path $officeUpdatePath -Name 'enableautomaticupdates' -Value 1 -Description 'Office updates itself (CIS 1.1.5.1)'
    Set-RegistryValue -Path $officeUpdatePath -Name 'hideenabledisableupdates' -Value 1 -Description 'Users can''t turn Office updates off (CIS 1.1.5.2)'

    # 1.3.1 Block Flash activation in Office documents - Block all activation
    # 0x400 is Office's COM kill bit for the Shockwave Flash control. Flash was
    # removed from Windows in 2021; this still stops a document loading it if a
    # copy remained. The Policies key is what CIS checks. The Office and
    # WOW6432Node keys are what 64-bit and 32-bit Office read directly.
    # A previous version of this script wrote a Comment string on the parent
    # key, which Office ignores; that value is removed.
    $flashClsid = '{D27CDB6E-AE6D-11cf-96B8-444553540000}'
    Remove-TrackedValue -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Office\Common\COM Compatibility' -Name 'Comment'
    foreach ($flashRoot in @(
        'HKLM:\SOFTWARE\Policies\Microsoft\Office\Common\COM Compatibility'
        'HKLM:\SOFTWARE\Microsoft\Office\Common\COM Compatibility'
        'HKLM:\SOFTWARE\Microsoft\Office\16.0\Common\COM Compatibility'
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Office\Common\COM Compatibility'
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Office\16.0\Common\COM Compatibility'
    )) {
        Set-TrackedValue -Path "$flashRoot\$flashClsid" -Name 'Compatibility Flags' -Value 0x400
    }
    Write-Host '  [Office] Flash activation blocked (Compatibility Flags = 0x400, CIS 1.3.1)' -ForegroundColor Green

    # 1.3.2 Restrict legacy JScript execution for Office - Enabled
    # Stops Office's web content from running the old JScript engine
    # (jscript.dll) that attackers exploit; 69632 (0x11000) blocks it in the
    # Internet and Restricted Sites zones.
    $jscriptPath = 'HKLM:\SOFTWARE\Policies\Microsoft\Internet Explorer\Main\FeatureControl\FEATURE_RESTRICT_LEGACY_JSCRIPT_PER_SECURITY_ZONE'
    foreach ($exe in $officeExes) {
        Set-TrackedValue -Path $jscriptPath -Name $exe -Value 69632
    }
    Write-Host "  [Office] Legacy JScript blocked in Office (CIS 1.3.2)" -ForegroundColor Green

    # --- Per-user settings ---
    # Each entry: key under Software\Policies\Microsoft, value name, value.
    # Numbers are written as DWORD, text as REG_SZ, and $null deletes the value
    # (CIS wants some settings absent).
    $o = 'office\16.0'
    $officeUserSettings = [System.Collections.Generic.List[object]]::new()
    function Add-OfficeSetting { param([string]$Key, [string]$Name, $Value) $officeUserSettings.Add(@($Key, $Name, $Value)) }

    # Settings CIS repeats for each app ---------------------------------
    foreach ($app in 'access', 'excel', 'powerpoint', 'publisher', 'word') {
        # Block macros in files from the internet (email attachments, downloads)
        Add-OfficeSetting "$o\$app\security" 'blockcontentexecutionfrominternet' 1
        # Add-ins must be signed by a trusted publisher; unsigned ones are
        # disabled without asking the user
        Add-OfficeSetting "$o\$app\security" 'requireaddinsig' 1
        Add-OfficeSetting "$o\$app\security" 'notbpromptunsignedaddin' 1
    }
    foreach ($app in 'excel', 'powerpoint', 'publisher', 'word') {
        # Macros: disabled unless signed by a publisher in Trusted Publishers;
        # no prompt, so no "Enable Content" button to be tricked into clicking
        Add-OfficeSetting "$o\$app\security" 'vbawarnings' 3
        Add-OfficeSetting "$o\$app\security" 'vbadigsigtrustedpublishers' 1
    }
    foreach ($app in 'excel', 'powerpoint', 'word') {
        # Macros can't modify other macros or Office's own code
        Add-OfficeSetting "$o\$app\security" 'accessvbom' 0
        # Protected View (read-only, sandboxed) for files from the internet,
        # Outlook attachments and unsafe locations such as Temp
        Add-OfficeSetting "$o\$app\security\protectedview" 'disableinternetfilesinpv' 0
        Add-OfficeSetting "$o\$app\security\protectedview" 'disableattachmentsinpv' 0
        Add-OfficeSetting "$o\$app\security\protectedview" 'disableunsafelocationsinpv' 0
        # File validation checks files for signs of tampering; ones that fail
        # open in Protected View and can't be edited
        Add-OfficeSetting "$o\$app\security\filevalidation" 'enableonload' 1
        Add-OfficeSetting "$o\$app\security\filevalidation" 'openinprotectedview' 1
        Add-OfficeSetting "$o\$app\security\filevalidation" 'disableeditfrompv' 1
        # What happens to blocked file types (see $OfficeBlockedFileBehavior)
        Add-OfficeSetting "$o\$app\security\fileblock" 'openinprotectedview' $OfficeBlockedFileBehavior
        # Not CIS: embedded packages (an .exe or script disguised as an icon or
        # picture in a document) can't be opened
        Add-OfficeSetting "$o\$app\security" 'packagerprompt' 2
        # Not CIS: no Trusted Documents, so one click on "Enable Content" can't
        # permanently trust a file
        Add-OfficeSetting "$o\$app\security\trusted documents" 'disabletrusteddocuments' 1
    }
    foreach ($app in 'access', 'excel', 'powerpoint', 'word') {
        # Network shares can't be trusted locations, where macros run freely
        Add-OfficeSetting "$o\$app\security\trusted locations" 'allownetworklocations' 0
    }
    # Office toolbars and menus can't be changed by code in a document (2.3.12.1.2)
    foreach ($app in 'access', 'excel', 'infopath', 'outlook', 'powerpoint', 'project', 'publisher', 'visio', 'word') {
        Add-OfficeSetting "$o\common\toolbars\$app" 'noextensibilitycustomizationfromdocument' 1
    }

    # Access (2.1) -------------------------------------------------------
    Add-OfficeSetting "$o\access\internet" 'donotunderlinehyperlinks' 0     # links are visibly underlined
    Add-OfficeSetting "$o\access\settings" 'defaultfileformat' 12           # new databases in .accdb format
    Add-OfficeSetting "$o\access\settings" 'noconvertdialog' 0              # offer to convert old databases
    Add-OfficeSetting "$o\access\security" 'modaltrustdecisiononly' 0       # trust prompts use the message bar

    # Excel (2.2) --------------------------------------------------------
    Add-OfficeSetting "$o\excel\options" 'extractdatadisableui' 1           # no data recovery from corrupt workbooks (a parsing risk)
    Add-OfficeSetting "$o\excel\internet" 'donotloadpictures' 1             # no pictures from web pages not made in Excel
    Add-OfficeSetting "$o\excel\options\binaryoptions" 'fupdateext_78_1' 0  # ask before updating links to other files
    Add-OfficeSetting "$o\excel\options" 'autohyperlink' 0                  # typed paths and URLs don't become links
    Add-OfficeSetting "$o\excel\options" 'defaultformat' 51                 # save as .xlsx
    Add-OfficeSetting "$o\excel\options" 'disableautorepublish' 1           # no automatic republishing to the web
    Add-OfficeSetting "$o\excel\options" 'disableautorepublishwarning' 0
    Add-OfficeSetting "$o\excel\options\binaryoptions" 'fglobalsheet_37_1' 1  # recorded macros go to the Personal workbook
    # Untrusted Microsoft Query files can't open; no DDE (an old way for a
    # workbook to start other programs without macros)
    Add-OfficeSetting "$o\excel\security\external content" 'enableblockunsecurequeryfiles' 1
    Add-OfficeSetting "$o\excel\security\external content" 'disableddeserverlaunch' 1
    Add-OfficeSetting "$o\excel\security\external content" 'disableddeserverlookup' 1
    # File Block: old and rarely used formats that attackers favour. 2 = can't
    # be opened or saved, following $OfficeBlockedFileBehavior
    foreach ($name in 'dbasefiles', 'difandsylkfiles', 'xl2macros', 'xl2worksheets', 'xl3macros', 'xl3worksheets',
                      'xl4macros', 'xl4workbooks', 'xl4worksheets', 'xl95workbooks', 'xl9597workbooksandtemplates',
                      'xl97workbooksandtemplates', 'htmlandxmlssfiles') {
        Add-OfficeSetting "$o\excel\security\fileblock" $name 2
    }
    Add-OfficeSetting "$o\excel\security\fileblock" 'excel12betafilesfromconverters' 1  # pre-release 2007 formats (2.3.23.1)
    Add-OfficeSetting "$o\excel\security\protectedview" 'enabledatabasefileprotectedview' 1
    Add-OfficeSetting "$o\excel\security" 'blockxllfrominternet' 1          # no XLL add-ins from the internet
    Add-OfficeSetting "$o\excel\security" 'xl4macrooff' 1                   # no Excel 4.0 (XLM) macros
    Add-OfficeSetting "$o\excel\security" 'extensionhardening' 2            # a file's extension must match its contents
    Add-OfficeSetting "$o\excel\security" 'excelbypassencryptedmacroscan' 0 # scan macros in encrypted workbooks
    Add-OfficeSetting "$o\excel\security" 'webservicefunctionwarnings' 1    # WEBSERVICE() off (CIS accepts 1 or 2)

    # PowerPoint (2.6) ---------------------------------------------------
    Add-OfficeSetting "$o\powerpoint\options" 'defaultformat' 27            # save as .pptx
    Add-OfficeSetting "$o\powerpoint\options" 'markupopensave' 1            # show hidden comments and changes
    Add-OfficeSetting "$o\powerpoint\security\fileblock" 'binaryfiles' 2    # .ppt and other 97-2003 files
    Add-OfficeSetting "$o\powerpoint\security\fileblock" 'powerpoint12betafilesfromconverters' 1  # (2.3.23.2)
    Add-OfficeSetting "$o\powerpoint\security" 'runprograms' 0              # slides can't start programs
    Add-OfficeSetting "$o\powerpoint\security" 'powerpointbypassencryptedmacroscan' 0
    Add-OfficeSetting "$o\powerpoint\security" 'downloadimages' 0           # no automatic download of linked images

    # Publisher (2.8) ----------------------------------------------------
    Add-OfficeSetting 'office\common\security' 'automationsecuritypublisher' 2  # macros in files opened by other programs follow the UI setting

    # Word (2.11) --------------------------------------------------------
    Add-OfficeSetting "$o\word\options" 'dontupdatelinks' 1                 # don't update links to other files on open
    #Add-OfficeSetting "$o\word\options" 'showhiddentext' 1                  # hidden text is shown, so nothing hides in it
    Add-OfficeSetting "$o\word\options" 'defaultformat' ''                  # save as .docx (empty text = .docx)
    #Add-OfficeSetting "$o\word\options" 'showmarkupopensave' 1              # show hidden comments and tracked changes
    foreach ($name in 'word2files', 'word60files', 'word95files', 'word97files', 'word2000files', 'wordxpfiles',
                      'word2003files', 'word2007files') {
        # Binary .doc files saved by each Word version
        Add-OfficeSetting "$o\word\security\fileblock" $name 2
    }
    Add-OfficeSetting "$o\word\security" 'allowdde' $null                   # DDE stays off (Word's default)
    Add-OfficeSetting "$o\word\security" 'wordbypassencryptedmacroscan' 0

    # Office-wide (2.3) --------------------------------------------------
    Add-OfficeSetting "$o\common\documentinformationpanel" 'msoridcuxdocspropertypanelbeaconing' 1  # warn about web-beacon document properties
    # Rights-managed (IRM) documents: stricter permission handling
    Add-OfficeSetting "$o\common\drm" 'includehtml' 0
    Add-OfficeSetting "$o\common\drm\autoexpanddls" 'autoexpanddlsenable' 1
    Add-OfficeSetting "$o\common\drm" 'requireconnection' 1
    Add-OfficeSetting "$o\common\drm" 'neverallowdls' 1
    Add-OfficeSetting "$o\common\drm" 'disablecreation' 0
    Add-OfficeSetting "$o\common\drm" 'compatibleencryption' 1
    Add-OfficeSetting 'office\common\blog' 'disableblog' 2                  # no publishing to blogs from Word
    # Privacy: no feedback, usage data or personal details sent to Microsoft
    Add-OfficeSetting "$o\common\feedback" 'enabled' 0
    Add-OfficeSetting "$o\common" 'updatereliabilitydata' 0
    Add-OfficeSetting "$o\common\general" 'shownfirstrunoptin' 1
    Add-OfficeSetting "$o\common" 'qmenable' 0
    Add-OfficeSetting "$o\common" 'sendcustomerdata' 0
    Add-OfficeSetting "$o\common\security\trusted locations" 'allowuserlocations' 0  # users can't add trusted locations
    # ActiveX: controls in documents get the strictest initialization (6), and
    # not CIS, all ActiveX controls in documents are off
    Add-OfficeSetting 'office\common\security' 'uficontrols' 6
    Add-OfficeSetting 'office\common\security' 'disableallactivex' 1
    Add-OfficeSetting "$o\common\identity" 'basicauthproxybehavior' 0       # no password prompts from network proxies
    Add-OfficeSetting 'vba\security' 'allowvbaintranetreferences' 0
    # Files opened by another program (a script driving Word) have macros off
    Add-OfficeSetting 'office\common\security' 'automationsecurity' 3
    Add-OfficeSetting "$o\common" 'fbabehavior' 1                           # block web-form sign-in prompts (phishing)
    Add-OfficeSetting 'vba\security' 'disablestrictvbarefssecurity' 0
    Add-OfficeSetting "$o\common\trustcenter" 'trustbar' 0                  # security warnings stay visible
    Add-OfficeSetting "$o\common\security" 'disablepasswordui' 0
    # Password-protected files use AES-256
    Add-OfficeSetting "$o\common\security" 'defaultencryption12' 'Microsoft Enhanced RSA and AES Cryptographic Provider,AES 256,256'
    Add-OfficeSetting "$o\common\security" 'openxmlencryption' 'Microsoft Enhanced RSA and AES Cryptographic Provider,AES 256,256'
    Add-OfficeSetting 'vba\security' 'loadcontrolsinforms' 4
    Add-OfficeSetting "$o\common\security" 'macroruntimescanscope' 2        # Defender scans every macro as it runs
    Add-OfficeSetting "$o\common\security" 'openxmlencryptproperty' 1
    Add-OfficeSetting "$o\common\security" 'drmencryptproperty' 1
    Add-OfficeSetting "$o\common\security" 'disablehyperlinkwarning' 0      # warn before following unsafe links
    Add-OfficeSetting "$o\common\portal" 'linkpublishingdisabled' 1
    Add-OfficeSetting "$o\common\services\fax" 'nofax' 1
    Add-OfficeSetting "$o\common\signatures" 'enablecreationofweakxpsignatures' 0
    Add-OfficeSetting "$o\common\signatures" 'suppressextsigningsvcs' 1
    Add-OfficeSetting 'office\common\smart tag' 'neverloadmanifests' 1
    Add-OfficeSetting "$o\common\internet" 'opendocumentsreadwritewhilebrowsing' 0

    # Outlook (2.5) ------------------------------------------------------
    $ol = "$o\outlook"
    Add-OfficeSetting "$ol\options\folders" 'disableeditpermissions' 1
    Add-OfficeSetting "$ol\rpc" 'enablerpcencryption' 1
    # Internet calendars and RSS feeds: off, with no automatic attachments
    Add-OfficeSetting "$ol\options\webcal" 'enableattachments' 0
    Add-OfficeSetting "$ol\options\webcal" 'disable' 1
    Add-OfficeSetting "$ol\options\rss" 'enablefulltexthtml' 0
    Add-OfficeSetting "$ol\options\rss" 'synctosyscfl' 0
    Add-OfficeSetting "$ol\options\rss" 'disable' 1
    Add-OfficeSetting "$ol\webview" 'disable' 1                             # folders can't have web home pages (an old attack)
    Add-OfficeSetting "$o\meetings\profile" 'serverui' 2
    Add-OfficeSetting "$ol\pst" 'pstnullfreeondelete' 1                     # deleted mail is wiped from .pst files
    Add-OfficeSetting "$ol\options\mail" 'message plain format mime' 1
    # Outlook scripts: no folder home pages, public/shared folder scripts or
    # scripts in one-off forms
    Add-OfficeSetting "$ol\security" 'nondefaultstorescript' 0
    Add-OfficeSetting "$ol\security" 'publicfolderscript' 0
    Add-OfficeSetting "$ol\security" 'sharedfolderscript' 0
    Add-OfficeSetting "$ol\security" 'enableoneoffformscripts' 0
    Add-OfficeSetting "$ol\options\general" 'msgformat' 0
    Add-OfficeSetting "$ol\options\general" 'checkdefaultclient' 1
    # Published calendars: restricted access, limited details
    Add-OfficeSetting "$ol\options\pubcal" 'restrictedaccessonly' 1
    Add-OfficeSetting "$ol\options\pubcal" 'disabledav' 1
    Add-OfficeSetting "$ol\options\pubcal" 'disableofficeonline' 1
    Add-OfficeSetting "$ol\options\pubcal" 'publishcalendardetailspolicy' 16384
    Add-OfficeSetting "$ol\options\pubcal" 'singleuploadonly' 1
    # Junk mail: on, High, and contacts/recipients aren't automatically trusted;
    # links in suspected phishing are disabled
    Add-OfficeSetting "$ol\options\mail" 'junkmailtrustoutgoingrecipients' 0
    Add-OfficeSetting $ol 'disableantispam' 0
    Add-OfficeSetting "$ol\options\mail" 'junkmailprotection' 3
    Add-OfficeSetting "$ol\options\mail" 'junkmailtrustcontacts' 0
    Add-OfficeSetting "$ol\options\mail" 'junkmailenablelinks' 0
    Add-OfficeSetting 'office\outlook\socialconnector' 'runosc' 0           # path as CIS gives it
    Add-OfficeSetting "$ol\socialconnector" 'runosc' 0                      # and the usual 16.0 path
    # Pictures and external content in email aren't downloaded automatically
    # (they tell senders you opened the mail)
    Add-OfficeSetting "$ol\options\mail" 'unblockspecificsenders' 0
    Add-OfficeSetting "$ol\options\mail" 'trustedzone' 0
    Add-OfficeSetting "$ol\options\mail" 'blockextcontent' 1
    Add-OfficeSetting "$ol\options\mail" 'unblocksafezone' 1
    Add-OfficeSetting "$ol\options\mail" 'internet' 0
    # Signed and encrypted (S/MIME) mail: strict certificate checking, AES-256
    Add-OfficeSetting "$ol\security" 'outlooksecuretempfolder' $null
    Add-OfficeSetting "$ol\security" 'sigstatusnocrl' 1
    Add-OfficeSetting "$ol\security" 'sigstatusnotrustdecision' 2
    Add-OfficeSetting "$ol\security" 'promoteerrorsaswarnings' 0
    Add-OfficeSetting "$ol\security" 'usecrlchasing' 1
    Add-OfficeSetting "$ol\security" 'publishtogaldisabled' 1
    Add-OfficeSetting "$ol\security" 'disablecontinueencryption' 1
    Add-OfficeSetting "$ol\security" 'msgformats' 1
    Add-OfficeSetting "$ol\security" 'minenckey' 256
    Add-OfficeSetting "$ol\security" 'externalsmime' 0
    Add-OfficeSetting "$ol\security" 'warnaboutinvalid' 1
    Add-OfficeSetting "$ol\security" 'nosignonreply' 0
    # Dangerous attachments (.exe, .js, etc.) stay blocked, and users can't
    # unblock them
    Add-OfficeSetting "$ol\security" 'allowuserstolowerattachments' 0
    Add-OfficeSetting "$ol\security" 'showlevel1attach' 0
    Add-OfficeSetting "$ol\security" 'dontpromptlevel1attachclose' 0
    Add-OfficeSetting "$ol\security" 'dontpromptlevel1attachsend' 0
    Add-OfficeSetting "$ol\security" 'fileextensionsremovelevel1' $null
    Add-OfficeSetting "$ol\security" 'fileextensionsremovelevel2' $null
    Add-OfficeSetting $ol 'disallowattachmentcustomization' 1
    # Other programs using Outlook (to send mail, read contacts, save items) are
    # refused without a prompt; adminsecuritymode makes Outlook use these policies
    Add-OfficeSetting "$ol\security" 'adminsecuritymode' 3
    foreach ($name in 'promptoomcustomaction', 'promptoomaddressbookaccess', 'promptoomformulaaccess',
                      'promptoomsaveas', 'promptoomaddressinformationaccess', 'promptoommeetingtaskrequestresponse',
                      'promptoomsend') {
        Add-OfficeSetting "$ol\security" $name 0
    }
    Add-OfficeSetting "$ol\security" 'level' 3                              # Outlook macros: signed only, warn
    Add-OfficeSetting "$ol\security" 'allowactivexoneoffforms' 0            # forms load only Outlook's own controls
    Add-OfficeSetting "$ol\security" 'enablerememberpwd' 1                  # allow saved passwords for POP/IMAP accounts
    Add-OfficeSetting "$ol\security" 'forcedefaultprofile' 0

    Invoke-InEachUserHive {
        param($root, $label)
        $done = 0
        $errors = [System.Collections.Generic.List[string]]::new()
        foreach ($s in $officeUserSettings) {
            $key = "$root\Software\Policies\Microsoft\$($s[0])"
            try {
                if ($null -eq $s[2]) {
                    Remove-TrackedValue -Path $key -Name $s[1]
                } else {
                    $type = if ($s[2] -is [string]) { 'String' } else { 'DWord' }
                    Set-TrackedValue -Path $key -Name $s[1] -Value $s[2] -Type $type
                }
                $done += 1
            } catch {
                $errors.Add("$($s[0])\$($s[1]): $($_.Exception.Message)")
            }
        }
        if ($errors.Count -eq 0) {
            Write-Host "  [Office] $label`: $done settings applied" -ForegroundColor Green
        } else {
            Write-Fail "[Office] ${label}: $($errors.Count) of $($officeUserSettings.Count) settings failed, first: $($errors[0])"
        }
    }
}

# ---------------------------------------------------------------
# SECTION 7b: Adobe Acrobat and Acrobat Reader (not CIS; from Adobe's
# lockable preferences and the DISA Acrobat Reader DC STIG)
# Set under FeatureLockDown, which locks them: the matching options in
# Edit > Preferences are greyed out. Set whether or not Acrobat is
# installed, so a copy installed later is covered from its first start.
# Restart Acrobat to apply.
#   Protected Mode (bProtectedMode): PDFs open in a sandbox, so an exploit
#     in a PDF can't reach the rest of the PC. On by default; locked on.
#   AppContainer (bEnableProtectedModeAppContainer): a tighter Windows
#     sandbox around Protected Mode.
#   Protected View for all files (iProtectedView 2): every PDF opens
#     read-only, in the sandbox, until "Enable All Features" is clicked.
#   Enhanced Security (bEnhancedSecurityStandalone, ...InBrowser): blocks a
#     PDF reaching other files, the network or other sites' data.
#   No privileged locations (bDisableTrustedFolders, bDisableTrustedSites):
#     no folder or site can be added that skips the protections above.
#   Updates (bUpdater 1): Acrobat's own updates can't be turned off. A 0
#     found there is reported. winget (patchwinget) also updates it.
#   JavaScript off (bDisableJavaScript), if $AdobeDisableJavaScript at the
#     top is $true: the usual way malicious PDFs attack Acrobat.
# Section 6's ASR rule stops Acrobat starting other programs, and Section 1
# keeps PDFs from the web in the browser's own PDF viewer.
# The registry values are in the undo file.
# ---------------------------------------------------------------
function Set-AcrobatHardening {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner 'Applying Adobe Acrobat Protections' '.'

    $installed = @(foreach ($root in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall',
            'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall') {
            Get-ChildItem -LiteralPath $root -ErrorAction SilentlyContinue | ForEach-Object {
                $v = Get-ItemProperty -LiteralPath $_.PSPath -ErrorAction SilentlyContinue
                if ($v -and $v.PSObject.Properties['DisplayName'] -and "$($v.DisplayName)" -match '^Adobe Acrobat') { "$($v.DisplayName)" }
            }
        }) | Sort-Object -Unique
    if ($installed) {
        Write-Host "  [Acrobat] Installed: $($installed -join ', ')" -ForegroundColor Cyan
    } else {
        Write-Host '  [Acrobat] Not installed; the settings are set for when it is' -ForegroundColor DarkGray
    }

    $settings = [ordered]@{
        'bProtectedMode'                   = 1
        'bEnableProtectedModeAppContainer' = 1
        'iProtectedView'                   = 2
        'bEnhancedSecurityStandalone'      = 1
        'bEnhancedSecurityInBrowser'       = 1
        'bDisableTrustedFolders'           = 1
        'bDisableTrustedSites'             = 1
        'bUpdater'                         = 1
    }
    # Reader and Acrobat (Standard/Pro) read different keys, and the 32-bit
    # versions read the WOW6432Node copy (where Adobe's documentation puts
    # them). Writing all four covers whichever is installed.
    $keys = foreach ($policies in 'HKLM:\SOFTWARE\Policies\Adobe', 'HKLM:\SOFTWARE\WOW6432Node\Policies\Adobe') {
        foreach ($product in 'Acrobat Reader', 'Adobe Acrobat') { "$policies\$product\DC\FeatureLockDown" }
    }
    $errors = [System.Collections.Generic.List[string]]::new()
    foreach ($key in $keys) {
        try {
            $updater = Get-RegistryValueState -Path $key -Name 'bUpdater'
            if ($updater -and "$($updater.Data)" -eq '0') {
                Write-Fail "[Acrobat] Updates were turned off by policy ($key bUpdater = 0); turned back on. If you didn't turn them off, find out what did"
            }
            foreach ($name in $settings.Keys) { Set-TrackedValue -Path $key -Name $name -Value $settings[$name] }
            if ($AdobeDisableJavaScript) {
                Set-TrackedValue -Path $key -Name 'bDisableJavaScript' -Value 1
            } else {
                Remove-TrackedValue -Path $key -Name 'bDisableJavaScript'
            }
        } catch {
            $errors.Add("${key}: $($_.Exception.Message)")
        }
    }
    if ($errors.Count) {
        Write-Fail "[Acrobat] $($errors.Count) of $(@($keys).Count) policy keys failed, first: $($errors[0])"
        return
    }
    Write-Host '  [Acrobat] Protected Mode with AppContainer, Protected View for all files, Enhanced Security, no privileged locations, updates on' -ForegroundColor Green
    if ($AdobeDisableJavaScript) {
        Write-Host '  [Acrobat] JavaScript off (forms that calculate or check what is typed stop doing so; $AdobeDisableJavaScript at the top)' -ForegroundColor Green
    } else {
        Write-Host '  [Acrobat] JavaScript left on ($AdobeDisableJavaScript at the top)' -ForegroundColor Yellow
    }
}

# ---------------------------------------------------------------
# SECTION 8: Shortcut (.lnk) and HTML application protections (not CIS)
# Malicious shortcuts arrive by email or download, often in a ZIP or ISO,
# with a PDF or Word icon. Opening one runs mshta, PowerShell, cmd and so on
# with a hidden command that downloads the real malware. Section 6's ASR
# rules block most of what they download; these make the disguise visible
# and cut off the download step for the programs they use most.
# The winstartupcheck step (and .bashrc's winstartupcheck) checks every
# shortcut on Desktops, Start menus and the taskbar for hijacking.
# ---------------------------------------------------------------
function Set-ShortcutProtection {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner "Applying Shortcut and HTML Application Protections" '.'

    # Show the .lnk extension
    # Windows hides the extension of shortcuts (.lnk), internet shortcuts (.url)
    # and old DOS shortcuts (.pif) even when "File name extensions" is on, so
    # "Invoice.pdf.lnk" shows as "Invoice.pdf". Removing NeverShowExt and adding
    # AlwaysShowExt shows it whatever the Explorer setting. Shortcut names get
    # longer, e.g. "Google Chrome.lnk" in the Start menu folder. Shows after the
    # next sign-in or Explorer restart.
    foreach ($type in 'lnkfile', 'InternetShortcut', 'piffile') {
        $key = "HKLM:\SOFTWARE\Classes\$type"
        if (-not (Test-Path $key)) { continue }
        Remove-TrackedValue -Path $key -Name 'NeverShowExt'
        Set-TrackedValue -Path $key -Name 'AlwaysShowExt' -Value '' -Type String
    }
    Write-Host "  [Explorer] .lnk, .url and .pif extensions always shown" -ForegroundColor Green

    # Show every file's extension, for every user (Explorer's "File name
    # extensions"), so "Invoice.pdf.exe" can't pass as a PDF either.
    Invoke-InEachUserHive {
        param($root, $label)
        try {
            $key = "$root\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
            Set-TrackedValue -Path $key -Name 'HideFileExt' -Value 0
            Write-Host "  [Explorer] $label`: file name extensions shown" -ForegroundColor Green
        } catch {
            Write-Fail "[Explorer] ${label}: couldn't turn on file name extensions: $($_.Exception.Message)"
        }
    }

    # Block mshta, regsvr32 and certutil from the internet
    # Outbound Windows Firewall rules for the 64-bit and 32-bit copies. These are
    # what shortcut and pasted-command attacks use to fetch their payload
    # (mshta https://..., regsvr32 /i:https://... scrobj.dll, certutil
    # -urlcache -f https://...). Nothing in normal use needs them online; they
    # still run, just without network access (local networks included).
    # The rules are rebuilt each run; to undo:
    #   Remove-NetFirewallRule -Group 'MY_ADDED_FW_RULES: block internet for LOLBins'
    # Another firewall product that replaces Windows Firewall ignores them.
    $fwGroup = 'MY_ADDED_FW_RULES: block internet for LOLBins'
    try {
        Get-NetFirewallRule -Group $fwGroup -ErrorAction SilentlyContinue | Remove-NetFirewallRule -ErrorAction Stop
        $blocked = @()
        foreach ($exe in 'mshta.exe', 'regsvr32.exe', 'certutil.exe') {
            foreach ($dir in 'System32', 'SysWOW64') {
                $program = "$env:SystemRoot\$dir\$exe"
                if (-not (Test-Path $program)) { continue }
                New-NetFirewallRule -DisplayName "Block $exe internet access ($dir)" -Group $fwGroup -Direction Outbound `
                    -Program $program -Action Block -Profile Any -ErrorAction Stop | Out-Null
                $blocked += "$dir\$exe"
            }
        }
        Write-Host "  [Firewall] Internet blocked for $($blocked -join ', ')" -ForegroundColor Green
        # The firewall step turns a profile back on. This is only a backstop, in
        # case that step failed and these rules would then do nothing.
        $offProfiles = @(Get-NetFirewallProfile -ErrorAction SilentlyContinue | Where-Object { -not $_.Enabled })
        if ($offProfiles) {
            Write-Host "  [Firewall] Windows Firewall is off for the $(($offProfiles.Name) -join ', ') profile(s), where these rules do nothing" -ForegroundColor Yellow
        }
    } catch {
        Write-Fail "[Firewall] Couldn't create the LOLBin firewall rules: $($_.Exception.Message)"
    }

    # .hta files open in Notepad
    # Double-clicking an HTML application (.hta) runs it with mshta, with full
    # access to the PC; attachments and downloads use this. Now it opens as text
    # instead. A real .hta can still be run with: mshta.exe C:\path\file.hta
    $htaCommand = 'HKLM:\SOFTWARE\Classes\htafile\shell\open\command'
    if (Test-Path $htaCommand) {
        Set-TrackedValue -Path $htaCommand -Name '(default)' -Value '"%SystemRoot%\System32\notepad.exe" "%1"' -Type ExpandString
        Write-Host "  [Explorer] .hta files open in Notepad instead of running" -ForegroundColor Green
    }

    # Risky file types open in Notepad, or don't open, on double-click
    # Attachments and downloads use these to run something with one
    # double-click. Only the "open" action changes: right-click > Run as
    # administrator still runs a .bat or .cmd, and programs that run them
    # directly (cmd /c, cscript, reg import, Mount-DiskImage) still work.
    #   .bat .cmd    batch files. To run one: right-click > Run as
    #                administrator, or type its name in a Command Prompt.
    #   .reg         registry files, which change settings when merged. To
    #                merge one: reg import "<file>" as administrator.
    #   .scr         screen savers, which are programs. Screen saver settings
    #                still work; double-clicking shows the file as text.
    #   .pif         DOS program shortcuts, which can hold a program of their
    #                own. Nothing current uses them.
    #   .ps1         PowerShell scripts. Windows already opens them in Notepad;
    #                setting it here keeps it that way and reports a user's
    #                own choice of program for them. To run one: right-click >
    #                Run with PowerShell, or powershell -File <path>.
    #   .com         DOS-style programs, used to disguise malware
    #                ("photo.com"). Windows' own (tree.com etc.) still run
    #                from a Command Prompt.
    #   .rdp         Remote Desktop files: an emailed one connects to the
    #                sender's PC, sharing this PC's drives. To connect with
    #                one: right-click > Connect.
    #   .jar         Java programs, behind many remote access trojans; only
    #                if Java is installed. To run one: java -jar <path>.
    #   .js .vbs .wsf .jse .vbe .wsh  Windows Script Host scripts (also
    #                turned off in Section 6). .jse and .vbe are encoded, so
    #                Notepad shows them scrambled; .wsh is a script's settings.
    #   .application .appref-ms  ClickOnce apps, which install and run from a
    #                web link. An installed ClickOnce app's Start menu entry
    #                is an .appref-ms, so it stops starting from there.
    #   .iso .img .vhd .vhdx  disk images: no longer mounted by double-click
    #                (Mount is removed from the menu). Malware comes in them
    #                because files inside lose the "downloaded from the
    #                internet" mark. To mount one: Mount-DiskImage <path>.
    # A different program set for one of these by a user (Settings > Apps >
    # Default apps) still applies to them, so that is reported.
    $toNotepad = [ordered]@{
        '.bat'         = 'batfile'
        '.cmd'         = 'cmdfile'
        '.reg'         = 'regfile'
        '.scr'         = 'scrfile'
        '.pif'         = 'piffile'
        '.ps1'         = 'Microsoft.PowerShellScript.1'
        '.com'         = 'comfile'
        '.rdp'         = 'RDP.File'
        '.jar'         = 'jarfile'
        '.js'          = 'JSFile'
        '.vbs'         = 'VBSFile'
        '.wsf'         = 'WSFFile'
        '.jse'         = 'JSEFile'
        '.vbe'         = 'VBEFile'
        '.wsh'         = 'WSHFile'
        '.application' = 'Application.Manifest'
        '.appref-ms'   = 'Application.Reference'
    }
    $noMount = [ordered]@{
        '.iso'  = 'Windows.IsoFile'
        '.img'  = 'Windows.IsoFile'
        '.vhd'  = 'Windows.VhdFile'
        '.vhdx' = 'Windows.VhdFile'
    }
    $notepadCommand = '"%SystemRoot%\System32\notepad.exe" "%1"'
    $changed = [System.Collections.Generic.List[string]]::new()
    foreach ($ext in $toNotepad.Keys) {
        $progId = $toNotepad[$ext]
        if (-not (Test-Path "HKLM:\SOFTWARE\Classes\$progId")) {
            Write-Host "  [Explorer] $ext isn't set up on this PC ($progId); nothing to change" -ForegroundColor DarkGray
            continue
        }
        $cmdKey = "HKLM:\SOFTWARE\Classes\$progId\shell\open\command"
        try {
            Set-TrackedValue -Path $cmdKey -Name '(default)' -Value $notepadCommand -Type ExpandString
            # A COM handler here would be used instead of the command line
            Remove-TrackedValue -Path $cmdKey -Name 'DelegateExecute'
            $changed.Add($ext)
            # Double-click uses the type's default action, which is "open"
            # unless another is named here (.rdp's is "Connect"). That
            # action stays on the right-click menu.
            $shellKey = "HKLM:\SOFTWARE\Classes\$progId\shell"
            $verb = Get-RegistryValueState -Path $shellKey -Name '(default)'
            if ($verb -and "$($verb.Data)" -and "$($verb.Data)" -ne 'open') {
                Set-TrackedValue -Path $shellKey -Name '(default)' -Value 'open' -Type String
            }
        } catch {
            Write-Fail "[Explorer] Couldn't make $ext open in Notepad: $($_.Exception.Message)"
        }
    }
    if ($changed.Count) {
        Write-Host "  [Explorer] $($changed -join ' ') open in Notepad instead of running" -ForegroundColor Green
    }
    $changed.Clear()
    foreach ($progId in @($noMount.Values | Select-Object -Unique)) {
        $key = "HKLM:\SOFTWARE\Classes\$progId\shell\mount"
        if (-not (Test-Path $key)) { continue }
        try {
            # Hides the action from double-click and the menu; programs can still use it
            Set-TrackedValue -Path $key -Name 'ProgrammaticAccessOnly' -Value '' -Type String
            $changed.AddRange([string[]]@($noMount.Keys | Where-Object { $noMount[$_] -eq $progId }))
        } catch {
            Write-Fail "[Explorer] Couldn't stop $progId files mounting on double-click: $($_.Exception.Message)"
        }
    }
    if ($changed.Count) {
        Write-Host "  [Explorer] $($changed -join ' ') no longer mount on double-click (Mount-DiskImage still works)" -ForegroundColor Green
    }
    # The PC's choice of program for the extension, and each user's
    $expected = @{}
    foreach ($ext in $toNotepad.Keys) { $expected[$ext] = $toNotepad[$ext] }
    foreach ($ext in $noMount.Keys) { $expected[$ext] = $noMount[$ext] }
    foreach ($ext in $expected.Keys) {
        $s = Get-RegistryValueState -Path "HKLM:\SOFTWARE\Classes\$ext" -Name '(default)'
        if ($s -and "$($s.Data)" -and "$($s.Data)" -ne $expected[$ext]) {
            Write-Host "  [Explorer] $ext files open with $($s.Data) on this PC, not $($expected[$ext]); that program decides what double-click does" -ForegroundColor Yellow
        }
    }
    Invoke-InEachUserHive {
        param($root, $label)
        foreach ($ext in $expected.Keys) {
            $choice = Get-RegistryValueState -Path "$root\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\$ext\UserChoice" -Name 'ProgId'
            $class = Get-RegistryValueState -Path "$root\Software\Classes\$ext" -Name '(default)'
            foreach ($s in $choice, $class) {
                if ($s -and "$($s.Data)" -and "$($s.Data)" -ne $expected[$ext] -and "$($s.Data)" -notmatch 'notepad') {
                    Write-Host "  [Explorer] ${label}: $ext files open with $($s.Data), which double-click still uses. Change it in Settings > Apps > Default apps" -ForegroundColor Yellow
                    break
                }
            }
        }
    }
}

# ---------------------------------------------------------------
# SECTION 8b: File Explorer view settings (not CIS)
# File Explorer > View > Show, and Folder Options > View, for every user
# account and the Default profile new accounts are copied from:
#   Show file extensions (HideFileExt = 0), so "Invoice.pdf.exe" can't pass as
#     a PDF. Section 8 sets this too.
#   Show hidden files (Hidden = 1; 2 hides them), so malware that marks its
#     files hidden can't hide from you in Explorer.
#   Protected operating system files stay hidden (ShowSuperHidden = 0):
#     files marked both hidden and system. Showing them (1) would also show
#     Windows' own, faded, e.g. a desktop.ini on the Desktop and in many
#     folders. Malware uses that combination too, so to look for it, set 1
#     on the commented-out line below, or untick "Hide protected operating
#     system files" in Folder Options > View for a while.
#   Full path in the title bar (CabinetState\FullPath = 1). On Windows 11
#     the path shows in the tab's name.
#   End task on the taskbar (Advanced\TaskbarDeveloperSettings\
#     TaskbarEndTask = 1): right-click an app on the taskbar > End task
#     force-closes it, like Task Manager, for a frozen app. Settings >
#     System > For developers > End task; separate from Developer Mode,
#     which Section 9c keeps off. Shows straight away.
# The others take effect when Explorer next starts: sign out and in, or
# restart "Windows Explorer" in Task Manager.
# ---------------------------------------------------------------
function Set-ExplorerView {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner 'Setting File Explorer View Options' '.'

    # Hashtables, not nested arrays, which @( ) would flatten into one list
    $settings = @(
        @{ Key = 'Advanced'; Name = 'HideFileExt'; Value = 0; What = 'file extensions shown' }
        @{ Key = 'Advanced'; Name = 'Hidden'; Value = 1; What = 'hidden files shown' }
        #@{ Key = 'Advanced'; Name = 'ShowSuperHidden'; Value = 1; What = 'protected operating system files shown' }
        @{ Key = 'Advanced'; Name = 'ShowSuperHidden'; Value = 0; What = 'protected operating system files NOT shown' }
        @{ Key = 'CabinetState'; Name = 'FullPath'; Value = 1; What = 'full path in the title bar' }
        @{ Key = 'Advanced\TaskbarDeveloperSettings'; Name = 'TaskbarEndTask'; Value = 1; What = 'End task on the taskbar' }
    )
    Invoke-InEachUserHive {
        param($root, $label)
        $errors = @()
        foreach ($s in $settings) {
            $key = "$root\Software\Microsoft\Windows\CurrentVersion\Explorer\$($s.Key)"
            try {
                Set-TrackedValue -Path $key -Name $s.Name -Value $s.Value
            } catch {
                $errors += "$($s.What): $($_.Exception.Message)"
            }
        }
        if ($errors) {
            Write-Fail "[Explorer] ${label}: $($errors -join '; ')"
        } else {
            Write-Host "  [Explorer] $label`: $(($settings | ForEach-Object { $_.What }) -join ', ')" -ForegroundColor Green
        }
    }
}

# ---------------------------------------------------------------
# SECTION 9: Data Execution Prevention (DEP) for all programs (not CIS;
# DISA's Windows STIG asks for at least OptOut)
# DEP stops code running from memory that's meant to hold only data, which
# is how many exploits run what they've injected. 64-bit programs always
# have it; this setting decides which 32-bit programs do.
#   OptIn    - Windows' own programs only (the Windows default)
#   OptOut   - every program, except ones listed in System Properties >
#              Advanced > Performance Settings > Data Execution Prevention
#              ("Turn on DEP for all programs and services except those I
#              select")
#   AlwaysOn - every program, no exceptions possible
# This sets OptOut, and leaves AlwaysOn alone. A very old 32-bit program that
# generates its own code may crash; add it to the exceptions in that dialog.
# Takes effect after a restart.
# ---------------------------------------------------------------
function Enable-Dep {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner "Turning On Data Execution Prevention" '.'

    $bcd = bcdedit /enum '{current}'
    if ($LASTEXITCODE -ne 0) {
        Write-Fail "[DEP] Couldn't read the boot settings (bcdedit exit $LASTEXITCODE); DEP not changed"
    } else {
        # No nx line means the default, OptIn
        $nxLine = $bcd | Select-String -Pattern '^nx\s+(\S+)' | Select-Object -First 1
        $nxNow = if ($nxLine) { $nxLine.Matches[0].Groups[1].Value } else { 'OptIn' }
        if ($nxNow -in 'OptOut', 'AlwaysOn') {
            Write-Host "  [DEP] Already $nxNow (on for all programs)" -ForegroundColor Green
        } else {
            # BitLocker checks this boot setting at startup; a change it wasn't told
            # about makes it ask for the recovery key. Suspending it for one restart
            # avoids that, and it turns itself back on afterwards.
            $bitlockerOn = $false
            try {
                $bitlockerOn = "$((Get-BitLockerVolume -MountPoint $env:SystemDrive -ErrorAction Stop).ProtectionStatus)" -eq 'On'
            } catch {
                # No BitLocker on this edition, or the drive isn't encrypted
            }
            $canChange = $true
            if ($bitlockerOn) {
                try {
                    Suspend-BitLocker -MountPoint $env:SystemDrive -RebootCount 1 -ErrorAction Stop | Out-Null
                    Write-Host "  [DEP] BitLocker suspended until the next restart, so the change doesn't ask for the recovery key" -ForegroundColor Yellow
                } catch {
                    Write-Fail "[DEP] Couldn't suspend BitLocker ($($_.Exception.Message)); DEP not changed, to avoid a recovery key prompt"
                    $canChange = $false
                }
            }
            if ($canChange) {
                bcdedit /set '{current}' nx OptOut | Out-Null
                if ($LASTEXITCODE -ne 0) {
                    # Suspend-BitLocker -RebootCount 1 would otherwise stay off until the
                    # next restart even though the boot setting did not change.
                    # Resume-BitLocker turns protection back on now.
                    if ($bitlockerOn) {
                        try {
                            Resume-BitLocker -MountPoint $env:SystemDrive -ErrorAction Stop | Out-Null
                            Write-Fail "[DEP] bcdedit couldn't change DEP (exit $LASTEXITCODE); still $nxNow. BitLocker protection is back on"
                        } catch {
                            Write-Fail "[DEP] bcdedit couldn't change DEP (exit $LASTEXITCODE); still $nxNow. BitLocker is still suspended until the next restart: $($_.Exception.Message)"
                        }
                    } else {
                        Write-Fail "[DEP] bcdedit couldn't change DEP (exit $LASTEXITCODE); still $nxNow"
                    }
                } else {
                    Write-Host "  [DEP] $nxNow -> OptOut: on for all programs after the next restart" -ForegroundColor Green
                    Add-RestartReason 'Data Execution Prevention now covers all programs'
                    # The BCD store changes immediately. BitLocker must stay suspended
                    # until Windows is actually running this policy. Resume-BitLocker
                    # itself does not need a restart, and the bitlocker step calls it
                    # once that is true.
                    $script:DepChangePending = $true
                }
            }
        }
        # The line above is what the next boot will use. If it already says OptOut
        # but the running policy does not, the PC has not rebooted since the change.
        # 1 = AlwaysOn, 3 = OptOut.
        if ($nxNow -in 'OptOut', 'AlwaysOn') {
            $runningDep = $null
            try {
                $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop
                if ($os.PSObject.Properties['DataExecutionPrevention_SupportPolicy']) {
                    $runningDep = [int]$os.DataExecutionPrevention_SupportPolicy
                }
            } catch {
                $runningDep = $null
            }
            if ($null -ne $runningDep -and $runningDep -notin 1, 3) {
                $script:DepChangePending = $true
                Add-RestartReason 'Data Execution Prevention was set for all programs and is waiting for a restart'
            }
        }
    }
}

# ---------------------------------------------------------------
# SECTION 9b: Core isolation (not CIS)
# Windows Security > Device security > Core isolation:
#   Memory integrity (HVCI): Windows checks kernel code in a separate,
#     hypervisor-protected space, so malware that reaches the kernel can't
#     load unsigned code or change protected memory. Needs virtualization
#     turned on in the PC's firmware (Intel VT-x / AMD SVM).
#   Kernel-mode Hardware-enforced Stack Protection: the CPU keeps a shadow
#     copy of each kernel return address, which stops exploits that rewrite
#     them. Needs memory integrity, and an Intel 11th gen or AMD Zen 3 or
#     newer CPU; on older CPUs it's set but never runs, which is only noted.
#   Local Security Authority protection: lsass.exe, which holds signed-in
#     users' credentials, runs as a protected process that tools like
#     Mimikatz can't read. Set to 2 (on, without a UEFI lock) so it can still
#     be turned off in Windows Security; a 1 (UEFI-locked) is left alone.
#   Microsoft Vulnerable Driver Blocklist: stops known-vulnerable drivers
#     loading, which malware brings along to get into the kernel ("bring your
#     own vulnerable driver"). winmodcheck checks loaded drivers against the
#     larger loldrivers.io list.
# All but the blocklist start after a restart; a setting changed here adds a
# restart note to the summary. Otherwise Windows is asked whether each is
# actually running, and one that isn't is a failure (stack protection, only
# a note).
# Watch for after the first restart:
#   - Windows Security won't turn memory integrity on while an incompatible
#     driver is installed, but this sets it directly. That driver then won't
#     load, so its device (often an old printer, audio, VPN or anti-cheat
#     driver) may stop working. Windows Security > Device security > Core
#     isolation details lists them; update or remove the driver, or turn
#     memory integrity off there.
#   - LSA protection blocks unsigned add-ins to Windows sign-in, such as some
#     smart card or older VPN tools.
# ---------------------------------------------------------------
# Why memory integrity isn't running, from Win32_DeviceGuard ($Info). Used by
# coreisolation and winmodcheck. VirtualizationBasedSecurityStatus: 0 = VBS
# isn't enabled, 1 = enabled but not running (so neither is memory integrity,
# which runs in it), 2 = running. Required/AvailableSecurityProperties number
# what VBS needs and what the PC has, as below.
function Get-HvciReason {
    param([Parameter(Mandatory)]$Info)
    # bcdedit's 2>$null would throw where the caller set Stop
    $ErrorActionPreference = 'SilentlyContinue'
    $vbs = [int]$Info.VirtualizationBasedSecurityStatus
    if ($vbs -eq 0) {
        $policy = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeviceGuard'
        if ($policy -and $policy.PSObject.Properties['EnableVirtualizationBasedSecurity'] -and
                "$($policy.EnableVirtualizationBasedSecurity)" -eq '0') {
            return 'virtualization-based security (VBS), which it runs in, is turned off by a policy (HKLM\SOFTWARE\Policies\Microsoft\Windows\DeviceGuard, EnableVirtualizationBasedSecurity = 0)'
        }
        return 'virtualization-based security (VBS), which it runs in, is off; if it was turned on since the last restart, it starts at the next one'
    }
    if ($vbs -eq 1) {
        $notStarted = 'virtualization-based security (VBS), which it runs in, is on but didn''t start'
        $names = @{ 1 = 'hypervisor support'; 2 = 'Secure Boot'; 3 = 'DMA protection'; 4 = 'Secure Memory Overwrite'
            5 = 'NX protection'; 6 = 'SMM mitigations'; 7 = 'MBEC/GMET' }
        $avail = @($Info.AvailableSecurityProperties | ForEach-Object { [int]$_ })
        $missing = @($Info.RequiredSecurityProperties | ForEach-Object { [int]$_ } |
            Where-Object { $_ -gt 0 -and $avail -notcontains $_ } | ForEach-Object { $names[$_] })
        if ($missing.Count) {
            return "${notStarted}: it's set to need $($missing -join ', '), which this PC doesn't have (DeviceGuard's RequirePlatformSecurityFeatures, or a policy)"
        }
        $cs = Get-CimInstance -ClassName Win32_ComputerSystem
        if ($cs -and $cs.PSObject.Properties['HypervisorPresent'] -and -not $cs.HypervisorPresent) {
            $bcd = bcdedit /enum '{current}' 2>$null
            if ($bcd -match '^hypervisorlaunchtype\s+Off') {
                return "${notStarted}: the Windows hypervisor is turned off in the boot settings (often by VirtualBox, VMware or an Android emulator's setup). As Administrator: bcdedit /set hypervisorlaunchtype auto, then restart"
            }
            # Only meaningful while the hypervisor isn't running, as here
            if (@(Get-CimInstance -ClassName Win32_Processor | Where-Object {
                        $_.PSObject.Properties['VirtualizationFirmwareEnabled'] -and -not $_.VirtualizationFirmwareEnabled }).Count) {
                return "${notStarted}: virtualization (Intel VT-x / AMD SVM) is off in the PC's firmware (BIOS/UEFI) settings"
            }
        }
        return "${notStarted}; msinfo32's System Summary shows what it's missing"
    }
    'an incompatible driver may be stopping it; see Windows Security > Device security > Core isolation details'
}

function Set-CoreIsolation {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner 'Turning On Core Isolation' '.'

    $dg = 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard'
    $lsa = 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa'
    # Ok: values that count as on. Feature: the name for the restart note.
    $settings = @(
        @{ Feature = 'Memory integrity'; Path = "$dg\Scenarios\HypervisorEnforcedCodeIntegrity"; Name = 'Enabled'; Value = 1; Ok = @(1) }
        @{ Feature = 'Memory integrity'; Path = $dg; Name = 'EnableVirtualizationBasedSecurity'; Value = 1; Ok = @(1) }
        @{ Feature = 'Kernel-mode Hardware-enforced Stack Protection'; Path = "$dg\Scenarios\KernelShadowStacks"; Name = 'Enabled'; Value = 1; Ok = @(1) }
        @{ Feature = 'Local Security Authority protection'; Path = $lsa; Name = 'RunAsPPL'; Value = 2; Ok = @(1, 2) }
        @{ Feature = 'Local Security Authority protection'; Path = $lsa; Name = 'RunAsPPLBoot'; Value = 2; Ok = @(1, 2) }
        @{ Feature = 'Microsoft Vulnerable Driver Blocklist'; Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Config'; Name = 'VulnerableDriverBlocklistEnable'; Value = 1; Ok = @(1) }
    )
    $changed = [System.Collections.Generic.List[string]]::new()
    foreach ($s in $settings) {
        $item = Get-ItemProperty -Path $s.Path -ErrorAction SilentlyContinue
        $now = if ($item -and $item.PSObject.Properties[$s.Name]) { $item.($s.Name) } else { $null }
        if ($null -ne $now -and $s.Ok -contains [int]$now) {
            Write-Host "  [Core isolation] $($s.Name) = $now  # $($s.Feature): already on" -ForegroundColor Green
            continue
        }
        Set-RegistryValue -Path $s.Path -Name $s.Name -Value $s.Value -Description "$($s.Feature): turned on (was $(if ($null -eq $now) { 'not set' } else { $now }))"
        if (-not $changed.Contains($s.Feature)) { $changed.Add($s.Feature) }
    }
    if ($changed.Count) {
        $restart = @($changed | Where-Object { $_ -ne 'Microsoft Vulnerable Driver Blocklist' })
        if ($restart) { Add-RestartReason "Turn on $($restart -join ', ')" }
    }

    # What's running now. Win32_DeviceGuard lists running services by number:
    # 2 = memory integrity, 5 = kernel-mode hardware-enforced stack protection.
    # VirtualizationBasedSecurityStatus: 0 = off, 1 = on but not running, 2 = running.
    $dgInfo = $null
    try {
        $dgInfo = Get-CimInstance -Namespace 'root\Microsoft\Windows\DeviceGuard' -ClassName 'Win32_DeviceGuard' -ErrorAction Stop
    } catch {
        Write-Fail "[Core isolation] Couldn't ask Windows what's running: $($_.Exception.Message)"
        return
    }
    $running = @($dgInfo.SecurityServicesRunning | ForEach-Object { [int]$_ })

    if ($running -contains 2) {
        Write-Host "  [Core isolation] Memory integrity: running" -ForegroundColor Green
    } elseif (-not $changed.Contains('Memory integrity')) {
        Write-Fail "[Core isolation] Memory integrity is set but not running: $(Get-HvciReason $dgInfo)"
        $script:HvciReported = $true
    }

    if ($running -contains 5) {
        Write-Host "  [Core isolation] Kernel-mode Hardware-enforced Stack Protection: running" -ForegroundColor Green
    } elseif (-not $changed.Contains('Kernel-mode Hardware-enforced Stack Protection')) {
        $msg = 'Kernel-mode Hardware-enforced Stack Protection is set but not running; it needs memory integrity running and an Intel 11th gen or AMD Zen 3 or newer CPU'
        Write-Host "  [Core isolation] $msg" -ForegroundColor Yellow
        $script:Notes.Add($msg)
    }

    # LSA protection: Wininit logs event 12, "LSASS.exe was started as a
    # protected process", at each startup where it's on
    if (-not $changed.Contains('Local Security Authority protection')) {
        $boot = (Get-CimInstance -ClassName Win32_OperatingSystem).LastBootUpTime
        $ppl = Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Wininit'; Id = 12; StartTime = $boot } `
            -MaxEvents 1 -ErrorAction SilentlyContinue
        if ($ppl) {
            Write-Host "  [Core isolation] Local Security Authority protection: running" -ForegroundColor Green
        } else {
            Write-Fail "[Core isolation] Local Security Authority protection is set but LSASS didn't start protected at the last restart (no Wininit event 12 since $boot)"
        }
    }
}

# ---------------------------------------------------------------
# SECTION 9c: Developer Mode off (not CIS)
# Settings > System > For developers > Developer Mode. While it's on, apps can
# be installed from loose, unsigned files (not just signed packages), any user
# can create symbolic links without admin rights, and the Device Portal and
# Device discovery options can expose services to the network. Malware and
# attackers use the first two. If it's on, this reports a failure (in case
# something other than you turned it on) and turns it off.
# To use it for a while, turn it on in Settings; the next run turns it off.
# Tools that make symlinks as a normal user (git with core.symlinks, npm,
# Cygwin with winsymlinks:native) fall back to copies or fail while it's off.
# ---------------------------------------------------------------
function Disable-DeveloperMode {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner 'Checking Developer Mode' '.'

    $key = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock'
    $name = 'AllowDevelopmentWithoutDevLicense'
    $read = {
        $item = Get-ItemProperty -Path $key -ErrorAction SilentlyContinue
        if ($item -and $item.PSObject.Properties[$name]) { [int]$item.$name } else { 0 }
    }
    if ((& $read) -eq 0) {
        Write-Host '  [Developer Mode] Off' -ForegroundColor Green
        return
    }
    Set-TrackedValue -Path $key -Name $name -Value 0
    if ((& $read) -eq 0) {
        Write-Fail '[Developer Mode] Was on; turned it off. If you (or a developer tool you installed) didn''t turn it on, find out what did'
    } else {
        Write-Fail '[Developer Mode] Is on, and turning it off didn''t stick (a policy may be holding it on)'
    }
}

# ---------------------------------------------------------------
# SECTION 9d: Exploit protection system settings at their defaults (not CIS)
# Windows Security > App & browser control > Exploit protection > System
# settings. Each shows "Use default", which is:
#   Control flow guard (CFG)                     on
#   Data Execution Prevention (DEP)              on
#   Force randomization for images (Mandatory ASLR)  off
#   Randomize memory allocations (Bottom-up ASLR)    on
#   High-entropy ASLR                            on
#   Validate exception chains (SEHOP)            on
#   Validate heap integrity                      on
# Turning one off weakens every program on the PC, which malware or a
# "game booster" may do. Turning Mandatory ASLR on breaks some older programs.
# If any system setting (including ones the page doesn't show, and audit
# settings) isn't "Use default", all are reset to it. One that was off is
# reported as a failure; one that was on is just reset. Needs a restart.
# Program settings (per-program overrides) aren't changed: Windows and some
# programs' installers add their own, and there's no list of Windows' own to
# reset them to.
# ---------------------------------------------------------------
function Reset-ExploitProtection {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner 'Checking Exploit Protection System Settings' '.'

    if (-not (Get-Command Get-ProcessMitigation -ErrorAction SilentlyContinue)) {
        Write-Fail '[Exploit protection] The ProcessMitigations PowerShell module is missing; settings not checked'
        return
    }
    $labels = @{
        'CFG.Enable'               = 'Control flow guard (CFG)'
        'DEP.Enable'               = 'Data Execution Prevention (DEP)'
        'ASLR.ForceRelocateImages' = 'Force randomization for images (Mandatory ASLR)'
        'ASLR.BottomUp'            = 'Randomize memory allocations (Bottom-up ASLR)'
        'ASLR.HighEntropy'         = 'High-entropy ASLR'
        'SEHOP.Enable'             = 'Validate exception chains (SEHOP)'
        'Heap.TerminateOnError'    = 'Validate heap integrity'
    }
    # Every system setting that's ON or OFF rather than NOTSET ("Use default"),
    # as Group.Setting
    $read = {
        $system = Get-ProcessMitigation -System
        foreach ($group in $system.PSObject.Properties) {
            $v = $group.Value
            if ($null -eq $v -or $v -is [string] -or $v.GetType().IsPrimitive -or $v.GetType().IsEnum) { continue }
            foreach ($p in $v.PSObject.Properties) {
                $state = "$($p.Value)"
                if ($state -eq 'ON' -or $state -eq 'OFF') {
                    $id = "$($group.Name).$($p.Name)"
                    $label = if ($labels.ContainsKey($id)) { $labels[$id] } else { $id }
                    [pscustomobject]@{ Label = $label; State = $state }
                }
            }
        }
    }

    $changed = @(& $read)
    if ($changed.Count -eq 0) {
        Write-Host '  [Exploit protection] All system settings: Use default' -ForegroundColor Green
        return
    }

    # Where Windows keeps them, for the undo file
    $kernel = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel'
    $before = @{}
    foreach ($n in 'MitigationOptions', 'MitigationAuditOptions') { $before[$n] = Get-RegistryValueState -Path $kernel -Name $n }
    Set-ProcessMitigation -System -Reset
    foreach ($n in $before.Keys) { Add-RegistryUndo -Path $kernel -Name $n -Before $before[$n] }

    $left = @(& $read | ForEach-Object { $_.Label })
    foreach ($c in $changed) {
        $was = if ($c.State -eq 'OFF') { 'was turned off' } else { 'was on' }
        if ($left -contains $c.Label) {
            Write-Fail "[Exploit protection] $($c.Label) $was, and resetting it to Use default didn't stick (a policy may be holding it)"
        } elseif ($c.State -eq 'OFF') {
            Write-Fail "[Exploit protection] $($c.Label) $was; set back to Use default. If you didn't turn it off, find out what did"
        } else {
            Write-Host "  [Exploit protection] $($c.Label) $was; set back to Use default" -ForegroundColor Yellow
        }
    }
    $script:Notes.Add('Restart Windows to apply the Exploit protection system settings')
}

# ---------------------------------------------------------------
# SECTION 10: Microsoft Defender Antivirus settings
# The switches in Windows Security > Virus & threat protection > Manage
# settings. Each is read back afterwards: a setting that didn't stick was
# usually blocked by Tamper protection or by a policy.
#   Real-time protection - scans files as they're opened, downloaded or run.
#   Cloud-delivered protection - asks Microsoft's cloud about files it hasn't
#     seen before, which catches brand-new malware in seconds. The ASR
#     prevalence rule (Section 6) depends on it. "Advanced" sends more detail
#     about suspicious files.
#   Automatic sample submission - "send safe samples": suspicious program
#     files are uploaded for analysis automatically. Files that may hold
#     personal data (documents, email) aren't sent without asking.
#   Potentially unwanted app protection - blocks adware and bundleware that
#     isn't quite malware, the "PUA" switch in Windows Security.
#   Network protection - blocks programs, not only browsers, from connecting
#     to sites Microsoft has marked malicious. Needs cloud-delivered protection.
#   Antivirus on Dev Drives - Dev Drives (a fast volume type for code) can
#     have antivirus excluded; this makes sure it's allowed. Needs Windows 11
#     23H2 or later. Defender's "Dev Drive protection" (performance mode) is
#     deliberately not turned on: it scans a Dev Drive's files after they're
#     opened instead of before, which is faster but weaker than regular
#     scanning, and this PC doesn't need the speed.
#   Controlled folder access - only trusted programs can change files in
#     Documents, Pictures, Videos, Music, Desktop and Favorites, which stops
#     ransomware encrypting them. Also added: each user's Desktop and
#     Downloads where they really are (in case they've been moved, e.g. into
#     OneDrive), each OneDrive folder, and $ExtraProtectedFolders from the
#     top. Copies of Windows' own entries are removed, so none shows twice. Unknown programs that save there
#     are blocked (Windows shows a notification); allow them with
#     $ControlledFolderAllowedApps at the top.
#   Tamper protection - stops anything, including malware with admin rights,
#     changing these settings. Windows deliberately has no way to turn it on
#     from a script, so it's checked and, if off, Windows Security opens at
#     the page to turn it on.
# ---------------------------------------------------------------
function Set-DefenderSetting {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner "Applying Microsoft Defender Antivirus Settings" '.'

    $mpMode = Get-DefenderMode
    if ($mpMode -ne 'Normal') {
        Write-Fail "[Defender] Defender isn't the active antivirus (mode: $mpMode); its settings weren't changed"
    } else {
        # Name -> Set-MpPreference parameters, and a test of Get-MpPreference that
        # it took. Get-MpPreference reports numbers, e.g. MAPSReporting 2 = Advanced.
        $defenderSettings = [ordered]@{
            'Real-time protection' = @{
                Set   = @{ DisableRealtimeMonitoring = $false }
                Check = { param($p) -not $p.DisableRealtimeMonitoring }
            }
            'Cloud-delivered protection' = @{
                Set   = @{ MAPSReporting = 'Advanced' }
                Check = { param($p) "$($p.MAPSReporting)" -in '2', 'Advanced' }
            }
            'Automatic sample submission' = @{
                Set   = @{ SubmitSamplesConsent = 'SendSafeSamples' }
                Check = { param($p) "$($p.SubmitSamplesConsent)" -in '1', 'SendSafeSamples' }
            }
            # 0 = off, 1 = on, 2 = audit. Audit is not enough: it only logs.
            'Potentially unwanted app protection' = @{
                Set   = @{ PUAProtection = 'Enabled' }
                Check = { param($p) "$($p.PUAProtection)" -in '1', 'Enabled' }
            }
            # 0 = off, 1 = block, 2 = audit. Enabled and Block are both the block mode.
            'Network protection' = @{
                Set   = @{ EnableNetworkProtection = 'Enabled' }
                Check = { param($p) "$($p.EnableNetworkProtection)" -in '1', 'Enabled', 'Block' }
            }
            'Controlled folder access' = @{
                Set   = @{ EnableControlledFolderAccess = 'Enabled' }
                Check = { param($p) "$($p.EnableControlledFolderAccess)" -in '1', 'Enabled' }
            }
        }
        $setFailed = @{}
        foreach ($name in $defenderSettings.Keys) {
            $splat = $defenderSettings[$name].Set
            try {
                Set-MpPreference @splat -ErrorAction Stop
            } catch [System.Management.Automation.ParameterBindingException] {
                Write-Fail "[Defender] $name isn't available on this version of Windows"
                $setFailed[$name] = $true
            } catch {
                Write-Fail "[Defender] Couldn't turn on ${name}: $($_.Exception.Message)"
                $setFailed[$name] = $true
            }
        }

        # Antivirus allowed on Dev Drives (it can be excluded when one is set up)
        fsutil devdrv enable /allowAv | Out-Null
        if ($LASTEXITCODE -ne 0) {
            Write-Host "  [Defender] Couldn't allow antivirus on Dev Drives (fsutil exit $LASTEXITCODE); Windows may be too old for Dev Drives" -ForegroundColor Yellow
        }

        $folderAllowed = @()
        try { $folderAllowed = @((Get-MpPreference).ControlledFolderAccessAllowedApplications) } catch { $folderAllowed = @() }
        foreach ($app in $ControlledFolderAllowedApps) {
            if ($folderAllowed -contains $app) {
                Write-Host "  [Defender] Controlled folder access already allows $app" -ForegroundColor Green
                continue
            }
            try {
                Add-MpPreference -ControlledFolderAccessAllowedApplications $app -ErrorAction Stop
                Write-Host "  [Defender] Controlled folder access allows $app" -ForegroundColor Green
            } catch {
                # A path stored with different casing still counts as present
                if ($_.Exception.Message -match 'already') {
                    Write-Host "  [Defender] Controlled folder access already allows $app" -ForegroundColor Green
                } else {
                    Write-Fail "[Defender] Couldn't allow $app in Controlled folder access: $($_.Exception.Message)"
                }
            }
        }

        # More protected folders. Windows already protects each user's
        # Documents, Pictures, Videos, Music and Favorites, and their Public
        # equivalents, following them if they've been moved (into OneDrive,
        # say). Those built-in entries aren't in Get-MpPreference, so adding
        # them again shows each one twice in Windows Security; they're left
        # to Windows, and copies an earlier run added are removed. Added here,
        # for each user, wherever they really are:
        #   - Desktop, if it's been moved: Windows protects it in its usual
        #     place but doesn't follow it
        #   - Downloads, which Windows doesn't protect
        #   - each OneDrive folder, which OneDrive would otherwise sync
        #     encrypted files from
        #   - $ExtraProtectedFolders from the top of the script
        # The Default profile is skipped: it has no files.
        $folders = [System.Collections.Generic.List[pscustomobject]]::new()
        $builtIn = [System.Collections.Generic.List[string]]::new()
        $addFolder = {
            param([string]$Path, [string]$What)
            if ($Path -notmatch '^[A-Za-z]:\\|^\\\\') {
                Write-Host "  [Defender] $What ($Path) isn't a full path; not protected" -ForegroundColor Yellow
                return
            }
            if ($Path -match '^[A-Za-z]:\\?$') {
                Write-Host "  [Defender] $What ($Path) is a whole drive, which Controlled folder access doesn't take; protect a folder on it" -ForegroundColor Yellow
                return
            }
            if (-not (Test-Path -LiteralPath $Path)) {
                Write-Host "  [Defender] $What ($Path) doesn't exist; not protected" -ForegroundColor DarkGray
                return
            }
            $norm = ConvertTo-NormalizedDefenderPath $Path
            if ($builtIn -contains $norm) { return }
            if (@($folders | Where-Object { $_.Norm -eq $norm }).Count -eq 0) {
                $folders.Add([pscustomobject]@{ Path = $Path; Norm = $norm; What = $What })
            }
        }
        # User Shell Folders value names, where each is if not moved, and
        # what Windows protects itself: Anywhere (where it is, moved or not),
        # Usual (only in its usual place) or None
        $knownFolders = [ordered]@{
            'Personal'                               = @{ What = 'Documents'; Default = 'Documents'; BuiltIn = 'Anywhere' }
            'My Pictures'                            = @{ What = 'Pictures'; Default = 'Pictures'; BuiltIn = 'Anywhere' }
            'My Video'                               = @{ What = 'Videos'; Default = 'Videos'; BuiltIn = 'Anywhere' }
            'My Music'                               = @{ What = 'Music'; Default = 'Music'; BuiltIn = 'Anywhere' }
            'Favorites'                              = @{ What = 'Favorites'; Default = 'Favorites'; BuiltIn = 'Anywhere' }
            'Desktop'                                = @{ What = 'Desktop'; Default = 'Desktop'; BuiltIn = 'Usual' }
            '{374DE290-123F-4565-9164-39C4925E467B}' = @{ What = 'Downloads'; Default = 'Downloads'; BuiltIn = 'None' }
        }
        $profileList = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList'
        $userFolders = [System.Collections.Generic.List[pscustomobject]]::new()
        Invoke-InEachUserHive {
            param($root, $label)
            $sid = ($root -split '\\')[-1] -replace '^CIS_', ''
            if ($sid -eq 'Default') { return }
            $profilePath = "$((Get-ItemProperty -Path "$profileList\$sid" -ErrorAction SilentlyContinue).ProfileImagePath)"
            if (-not $profilePath) { return }
            $usf = Get-ItemProperty -Path "$root\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders" -ErrorAction SilentlyContinue
            foreach ($name in $knownFolders.Keys) {
                $k = $knownFolders[$name]
                $default = Join-Path $profilePath $k.Default
                $raw = if ($usf -and $usf.PSObject.Properties[$name]) { "$($usf.$name)" } else { "%USERPROFILE%\$($k.Default)" }
                # %USERPROFILE% is that user's folder, not the one running this
                $path = [Environment]::ExpandEnvironmentVariables(($raw -ireplace '%USERPROFILE%', $profilePath.Replace('$', '$$')))
                if ($k.BuiltIn -ne 'None') { $builtIn.Add((ConvertTo-NormalizedDefenderPath $default)) }
                if ($k.BuiltIn -eq 'Anywhere') {
                    $builtIn.Add((ConvertTo-NormalizedDefenderPath $path))
                } else {
                    # Added unless it's the built-in entry (a Desktop that hasn't moved)
                    $userFolders.Add([pscustomobject]@{ Path = $path; What = "$label's $($k.What)" })
                }
            }
            # OneDrive: one folder per signed-in account (Personal, Business1...)
            foreach ($account in @(Get-ChildItem -Path "$root\Software\Microsoft\OneDrive\Accounts" -ErrorAction SilentlyContinue)) {
                $od = Get-ItemProperty -Path $account.PSPath -ErrorAction SilentlyContinue
                if ($od -and $od.PSObject.Properties['UserFolder'] -and "$($od.UserFolder)") {
                    $userFolders.Add([pscustomobject]@{ Path = "$($od.UserFolder)"; What = "$label's OneDrive ($($account.PSChildName))" })
                }
            }
        }
        foreach ($p in 'Documents', 'Pictures', 'Videos', 'Music') {
            $builtIn.Add((ConvertTo-NormalizedDefenderPath (Join-Path "$env:PUBLIC" $p)))
        }
        foreach ($u in $userFolders) { & $addFolder $u.Path $u.What }
        foreach ($extra in $ExtraProtectedFolders) {
            if ("$extra".Trim()) { & $addFolder "$extra".Trim() 'Extra folder' }
        }

        # What's on the list now, beyond Windows' built-in entries. A copy of
        # a built-in entry, or a second copy of anything, is removed.
        $current = @()
        try { $current = @((Get-MpPreference).ControlledFolderAccessProtectedFolders | Where-Object { $_ }) } catch { $current = @() }
        $seen = [System.Collections.Generic.List[string]]::new()
        $removedAny = $false
        foreach ($entry in $current) {
            $norm = ConvertTo-NormalizedDefenderPath "$entry"
            $why = if ($builtIn -contains $norm) { 'Windows protects it already' } elseif ($seen -contains $norm) { 'it was listed twice' } else { '' }
            if (-not $why) {
                $seen.Add($norm)
                continue
            }
            try {
                Remove-MpPreference -ControlledFolderAccessProtectedFolders "$entry" -ErrorAction Stop
                $removedAny = $true
                Write-Host "  [Defender] Removed duplicate protected folder $entry ($why)" -ForegroundColor Green
            } catch {
                Write-Fail "[Defender] Couldn't remove duplicate protected folder ${entry}: $($_.Exception.Message)"
            }
        }
        # Removing one copy may have taken the other with it (Defender may
        # ignore case), so what's left is read again before adding
        if ($removedAny) {
            $seen.Clear()
            try {
                foreach ($entry in @((Get-MpPreference).ControlledFolderAccessProtectedFolders | Where-Object { $_ })) {
                    $seen.Add((ConvertTo-NormalizedDefenderPath "$entry"))
                }
            } catch {
                Write-Verbose "couldn't re-read the protected folders: $($_.Exception.Message)"
            }
        }
        foreach ($f in $folders) {
            if ($seen -contains $f.Norm) {
                Write-Host "  [Defender] Controlled folder access already protects $($f.Path)  # $($f.What)" -ForegroundColor Green
                continue
            }
            try {
                Add-MpPreference -ControlledFolderAccessProtectedFolders $f.Path -ErrorAction Stop
                $seen.Add($f.Norm)
                Write-Host "  [Defender] Controlled folder access protects $($f.Path)  # $($f.What)" -ForegroundColor Green
            } catch {
                Write-Fail "[Defender] Couldn't add $($f.Path) ($($f.What)) to Controlled folder access's protected folders: $($_.Exception.Message)"
            }
        }

        # Read back what Defender is actually using
        $pref = Get-MpPreference
        foreach ($name in $defenderSettings.Keys) {
            if ($setFailed[$name]) { continue }
            $ok = $false
            try { $ok = [bool](& $defenderSettings[$name].Check $pref) } catch { }
            if ($ok) {
                Write-Host "  [Defender] $name`: on" -ForegroundColor Green
            } else {
                Write-Fail "[Defender] $name didn't turn on (Tamper protection or a policy may be holding it off)"
            }
        }

        $tamper = $null
        try { $tamper = (Get-MpComputerStatus -ErrorAction Stop).IsTamperProtected } catch { }
        if ($tamper -eq $true) {
            Write-Host "  [Defender] Tamper protection: on" -ForegroundColor Green
        } else {
            Write-Fail "[Defender] Tamper protection is off; turn it on in Windows Security > Virus & threat protection > Manage settings (opened for you)"
            Start-Process 'windowsdefender://threatsettings' -ErrorAction SilentlyContinue
        }
    }
}

# ---------------------------------------------------------------
# SECTION 10b: Reputation-based protection (CIS, where it has them)
# The switches in Windows Security > App & browser control > Reputation-based
# protection, set as policies so the switches are locked on ("managed by your
# organization"). Potentially unwanted app blocking's "Block apps" switch is
# Defender's PUA protection, set in Section 10.
#   Check apps and files - SmartScreen checks programs and files downloaded
#     from the internet against Microsoft's list of known good and bad
#     software. Set to "Warn and prevent bypass": a flagged or unknown
#     download has no "Run anyway" button. To run one you trust: right-click
#     it > Properties > tick Unblock > OK, or Unblock-File <path>.
#   SmartScreen for Microsoft Edge - the same checks for sites and downloads
#     in Edge, with no way to click past a warning. Windows still opens some
#     links in Edge whatever the default browser is.
#   Phishing protection - warns when your Windows password is typed into a
#     phishing site or app, reused on a website, or saved in Notepad, Word or
#     WordPad. Only works when you sign in to Windows with a password, not a
#     PIN or Windows Hello.
#   Potentially unwanted app blocking, Block downloads - Edge blocks
#     downloads of adware and bundleware.
#   SmartScreen for Microsoft Store apps - checks the web content Store apps
#     load. A per-user setting, so it's set for every account.
# A setting that was there but off is reported as a failure, in case
# something other than you turned it off; one that wasn't there yet (the
# Windows default) is just turned on.
# ---------------------------------------------------------------
function Set-ReputationProtection {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner 'Applying Reputation-based Protection' '.'

    # Sets one value, reports it, and says whether it was already right
    $apply = {
        param($label, $path, $name, $value, $type)
        $same = { param($s) $s -and $s.Kind -eq $type -and "$($s.Data)" -eq "$value" }
        $before = Get-RegistryValueState -Path $path -Name $name
        if (& $same $before) {
            Write-Host "  [Reputation] $label`: on" -ForegroundColor Green
            return
        }
        Set-TrackedValue -Path $path -Name $name -Value $value -Type $type
        if (-not (& $same (Get-RegistryValueState -Path $path -Name $name))) {
            Write-Fail "[Reputation] ${label}: couldn't turn it on ($path $name)"
        } elseif ($before) {
            Write-Fail "[Reputation] ${label}: was off ($name = $($before.Data)); turned back on. If you didn't turn it off, find out what did"
        } else {
            Write-Host "  [Reputation] $label`: turned on" -ForegroundColor Green
        }
    }

    # Check apps and files. ShellSmartScreenLevel Block = warn and prevent
    # bypass; Warn would keep "Run anyway".
    $system = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'
    & $apply 'Check apps and files' $system 'EnableSmartScreen' 1 'DWord'
    & $apply 'Check apps and files: warn and prevent bypass' $system 'ShellSmartScreenLevel' 'Block' 'String'

    # Microsoft Edge (restart Edge to apply). The two Prevent... policies
    # remove the option to continue past a warning for sites and downloads.
    $edge = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge'
    & $apply 'SmartScreen for Microsoft Edge' $edge 'SmartScreenEnabled' 1 'DWord'
    & $apply 'SmartScreen for Microsoft Edge: no bypass for sites' $edge 'PreventSmartScreenPromptOverride' 1 'DWord'
    & $apply 'SmartScreen for Microsoft Edge: no bypass for downloads' $edge 'PreventSmartScreenPromptOverrideForFiles' 1 'DWord'
    & $apply 'Potentially unwanted app blocking: block downloads' $edge 'SmartScreenPuaEnabled' 1 'DWord'

    # Phishing protection (Enhanced Phishing Protection, Windows 11 22H2 and
    # later). The "collect content for analysis" option isn't set: it sends
    # screenshots of the page or app to Microsoft.
    $wtds = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WTDS\Components'
    & $apply 'Phishing protection' $wtds 'ServiceEnabled' 1 'DWord'
    & $apply 'Phishing protection: warn about malicious apps and sites' $wtds 'NotifyMalicious' 1 'DWord'
    & $apply 'Phishing protection: warn about password reuse' $wtds 'NotifyPasswordReuse' 1 'DWord'
    & $apply 'Phishing protection: warn about unsafe password storage' $wtds 'NotifyUnsafeApp' 1 'DWord'

    # SmartScreen for Microsoft Store apps, per user
    Invoke-InEachUserHive {
        param($root, $label)
        try {
            & $apply "SmartScreen for Microsoft Store apps ($label)" "$root\Software\Microsoft\Windows\CurrentVersion\AppHost" 'EnableWebContentEvaluation' 1 'DWord'
        } catch {
            Write-Fail "[Reputation] ${label}: couldn't turn on SmartScreen for Microsoft Store apps: $($_.Exception.Message)"
        }
    }
}

# ---------------------------------------------------------------
# Defender Protection History - the last 7 days
# The same entries as Windows Security > Protection history, read from
# Defender's event log (Event Viewer: Applications and Services Logs >
# Microsoft > Windows > Windows Defender > Operational). Includes blocks by
# the ASR rules from Section 6, so a legitimate program they stopped shows up
# here with its path, ready for an exclusion.
# Written to a text file in the log folder (one per run), which the
# report (Save-RunStatus) includes.
# ---------------------------------------------------------------
function Save-ProtectionHistory {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    $historyDays = 7
    $historyMax = 1000
    # Kept in the log folder; the report (Save-RunStatus) includes it.
    # Earlier versions wrote it to the Desktop.
    $script:HistoryFile = Join-Path $LogDir "Defender Protection History-$runStamp.txt"
    # Only tried when it's there, since Controlled folder access blocks it
    $oldHistory = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Defender Protection History.txt'
    if (Test-Path -LiteralPath $oldHistory) { Remove-Item -LiteralPath $oldHistory -ErrorAction SilentlyContinue }
    $historyLog = 'Microsoft-Windows-Windows Defender/Operational'
    $historyEvents = @{
        1116 = 'Threat found'
        1117 = 'Threat action taken'
        1118 = 'Threat action failed'
        1119 = 'Threat action failed (critical)'
        1121 = 'ASR rule blocked'
        1122 = 'ASR rule audited'
        1123 = 'Folder access blocked'
        1124 = 'Folder access audited'
        1125 = 'Network protection audited'
        1126 = 'Network protection blocked'
    }

    Write-Banner "Defender Protection History (last $historyDays days)" '.'

    # The LSASS credential-stealing rule, and where Windows' own programs live
    $lsassRule = '9e6c4e1f-7d60-472f-ba1a-a39ef669e4b2'
    $windowsDirs = @("$env:SystemRoot\System32\*", "$env:SystemRoot\SysWOW64\*")

    $since = (Get-Date).AddDays(-$historyDays)
    $report =[System.Collections.Generic.List[string]]::new()
    $report.Add("Defender Protection History for $env:COMPUTERNAME")
    $report.Add("$($since.ToString('yyyy-MM-dd HH:mm')) to $((Get-Date).ToString('yyyy-MM-dd HH:mm')), newest first")
    $report.Add("Written by win11.restrict.and.scan.ps1. Source: Event Viewer > Applications and Services Logs >")
    $report.Add("Microsoft > Windows > Windows Defender > Operational")
    $report.Add('')
    $historySummary = ''
    $unknownLsass = 0

    if (-not (Get-WinEvent -ListLog $historyLog -ErrorAction SilentlyContinue)) {
        $historySummary = "Defender's event log isn't available on this PC"
        $report.Add($historySummary)
    } else {
        # Newest first. No matching events is reported as an error, hence SilentlyContinue.
        $events = @(Get-WinEvent -ErrorAction SilentlyContinue -FilterHashtable @{
            LogName   = $historyLog
            Id        = @($historyEvents.Keys)
            StartTime = $since
        })
        $historySummary = "$($events.Count) entries"
        if ($events.Count -eq 0) {
            $historySummary = "Nothing in the last $historyDays days"
            $report.Add($historySummary)
        } elseif ($events.Count -gt $historyMax) {
            $historySummary = "$($events.Count) entries, newest $historyMax listed"
            $report.Add("$($events.Count) entries; the newest $historyMax are listed (the rest are in Event Viewer)")
            $report.Add('')
        }
        foreach ($e in $events | Select-Object -First $historyMax) {
            # The event's named fields, e.g. 'Threat Name', 'ID', 'Path', 'Process Name'
            $data = @{}
            foreach ($d in ([xml]$e.ToXml()).GetElementsByTagName('Data')) {
                $data[$d.GetAttribute('Name')] = $d.InnerText
            }
            $title = $historyEvents[$e.Id]
            if ($data['Threat Name']) {
                $title += ": $($data['Threat Name'])"
                if ($data['Severity Name']) { $title += " ($($data['Severity Name']) severity)" }
            } elseif ($data['ID']) {
                # ASR events name the rule by ID; show the name for the rules this script sets
                $rule = "$($data['ID'])".ToLowerInvariant()
                $title += ": $(if ($asrRules.Contains($rule)) { $asrRules[$rule] } else { "rule $rule (not set by this script)" })"
            }
            if ($e.Id -eq 1117 -and $data['Action Name']) { $title += " -> $($data['Action Name'])" }

            # Threat paths come as e.g. "file:_C:\x.exe;process:_pid:123,ProcessStart:..."
            # Keep the files and drop the process entries; ASR paths are plain
            $path = (@("$($data['Path'])" -split ';' |
                Where-Object { $_ -and $_ -notlike 'process:_*' } |
                ForEach-Object { $_ -replace '^\w+:_', '' }) -join ', ')

            # The LSASS rule's events name the program that tried to read
            # lsass.exe as the Path and lsass.exe as the Process. Windows' own
            # programs (often svchost.exe) set it off all the time by asking
            # for more access than they need; the rule just removes the read
            # right. Anything else reading lsass.exe is worth a look.
            $isLsass = $e.Id -in 1121, 1122 -and "$($data['ID'])".ToLowerInvariant() -eq $lsassRule
            $fromWindows = $isLsass -and $path -and $path -notlike '*,*' -and
                [bool](@($windowsDirs | Where-Object { $path -like $_ }).Count)

            # Failures to remove a threat, and lsass.exe reads by programs
            # that aren't Windows' own, need attention first
            if ($isLsass -and -not $fromWindows) { $unknownLsass++ }
            $flag = if ($e.Id -in 1118, 1119 -or ($isLsass -and -not $fromWindows)) { '!! ' } else { '' }
            $report.Add("$($e.TimeCreated.ToString('yyyy-MM-dd HH:mm'))  $flag$title")
            if ($isLsass) {
                $reader = if ($path) { $path -replace '^.*\\', '' } else { 'A program' }
                $target = if ($data['Process Name']) { "$($data['Process Name'])" -replace '^.*\\', '' } else { 'lsass.exe' }
                if ($e.Id -eq 1121) {
                    $report.Add("    $reader was blocked from reading $target memory")
                } else {
                    $report.Add("    $reader tried to read $target memory (audit only, not blocked)")
                }
                if ($path) { $report.Add("    Program: $path") }
                if ($fromWindows) {
                    $report.Add("    Normal: a Windows program asking for more access than it needs. No action")
                    $report.Add("    needed. Don't add it as an exclusion.")
                } else {
                    $report.Add("    Not a Windows program: check what it is. Tools that steal passwords do this.")
                }
            } else {
                if ($path) { $report.Add("    File:    $path") }
                if ($data['Process Name']) { $report.Add("    Process: $($data['Process Name'])") }
            }
            if ($data['Detection User']) { $report.Add("    User:    $($data['Detection User'])") }
            $report.Add('')
        }
        if ($events | Where-Object { $_.Id -in 1118, 1119 }) {
            $historySummary += ", including threats Defender couldn't remove (marked !!)"
        }
        if ($unknownLsass -gt 0) {
            $historySummary += ", including $unknownLsass lsass.exe read(s) by non-Windows programs (marked !!)"
        }
    }

    $report.Add('')
    $report.Add('To allow a program an ASR rule blocked (run as admin):')
    $report.Add("    Add-MpPreference -AttackSurfaceReductionOnlyExclusions 'C:\path\program.exe'")
    $report.Add('Never exclude Windows programs (C:\Windows\...) such as svchost.exe: an exclusion')
    $report.Add('turns off every ASR rule for that program, and the lsass.exe blocks are normal.')

    try {
        Set-Content -LiteralPath $script:HistoryFile -Value $report -Encoding UTF8 -ErrorAction Stop
    } catch {
        Write-Fail "[History] Couldn't write ${script:HistoryFile}: $($_.Exception.Message)"
        $script:HistoryFile = $null
        return
    }
    Write-Host "  $historySummary; saved to $script:HistoryFile" -ForegroundColor Green
}

# ---------------------------------------------------------------
# Update, scan and check steps
# ---------------------------------------------------------------

# patchmssigs
function Update-DefenderSignature {
    Write-Banner 'Microsoft Defender Signature Update' '.'
    $show = {
        Get-MpComputerStatus -ErrorAction Stop |
            Format-Table AntivirusSignatureVersion, AntivirusSignatureLastUpdated -AutoSize |
            Out-Host
    }
    try {
        & $show
        Update-MpSignature -ErrorAction Stop
        & $show
    } catch {
        Write-Fail "Defender signature update: $($_.Exception.Message)"
    }
}

# patchwindows: Windows Update, through its own API (the one Settings uses), so
# nothing has to be installed. Installs what Windows Update would install on its
# own, drivers included, now rather than on its schedule; optional updates
# (Settings > Windows Update > Advanced options > Optional updates) are listed,
# not installed. Never restarts the PC. Also turns on, in Settings > Windows
# Update > Advanced options:
#   - Receive updates for other Microsoft products: Office, Visual C++
#     runtimes, .NET and so on, through Microsoft Update. Turning it off in
#     Settings undoes it (as well as the registry undo file).
#   - Notify me when a restart is required to finish updating
# and fails if Windows Update has been switched off, paused, or pointed at
# another update server, which malware does to keep its holes open.
function Update-Windows {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    $ux = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'
    Set-TrackedValue -Path $ux -Name 'AllowMUUpdateService' -Value 1
    Set-TrackedValue -Path $ux -Name 'RestartNotificationsAllowed2' -Value 1
    Write-Host '  [Windows Update] Restart notifications on' -ForegroundColor Green

    # Microsoft Update is a second update service; the Settings switch registers
    # it, as this does. Flags 7: register now, or at next restart if it can't,
    # and use it for automatic updates too.
    $muId = '7971f918-a847-4430-9279-4a52d1efe18d'
    $useMu = $false
    try {
        $serviceManager = New-Object -ComObject Microsoft.Update.ServiceManager
        if (@($serviceManager.Services | Where-Object { $_.ServiceID -eq $muId }).Count -eq 0) {
            [void]$serviceManager.AddService2($muId, 7, '')
            Write-Host '  [Windows Update] Updates for other Microsoft products: turned on' -ForegroundColor Green
        } else {
            Write-Host '  [Windows Update] Updates for other Microsoft products: on' -ForegroundColor Green
        }
        $useMu = $true
    } catch {
        Write-Fail "[Windows Update] Couldn't turn on updates for other Microsoft products: $($_.Exception.Message)"
    }

    # Switched off, paused or redirected
    foreach ($name in 'wuauserv', 'UsoSvc') {
        $svc = Get-Service -Name $name -ErrorAction SilentlyContinue
        if ($svc -and "$($svc.StartType)" -eq 'Disabled') {
            Write-Fail "[Windows Update] The $($svc.DisplayName) service ($name) is disabled. Unless you did that: Set-Service $name -StartupType Manual"
        }
    }
    $wuPolicy = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
    $policyValue = {
        param($path, $name)
        $state = Get-RegistryValueState -Path $path -Name $name
        if ($state) { $state.Data } else { $null }
    }
    if ((& $policyValue "$wuPolicy\AU" 'NoAutoUpdate') -eq 1) {
        Write-Fail "[Windows Update] Automatic updates are turned off by policy ($wuPolicy\AU NoAutoUpdate = 1)"
    }
    if ((& $policyValue $wuPolicy 'DisableWindowsUpdateAccess') -eq 1) {
        Write-Fail "[Windows Update] Windows Update is blocked by policy ($wuPolicy DisableWindowsUpdateAccess = 1)"
    }
    if ((& $policyValue $wuPolicy 'DoNotConnectToWindowsUpdateInternetLocations') -eq 1) {
        Write-Fail "[Windows Update] Windows Update is cut off from Microsoft by policy ($wuPolicy DoNotConnectToWindowsUpdateInternetLocations = 1)"
    }
    # A stand-alone PC gets updates from Microsoft; an update server (WSUS) is
    # for company networks
    if ((& $policyValue "$wuPolicy\AU" 'UseWUServer') -eq 1) {
        Write-Fail "[Windows Update] Updates come from $(& $policyValue $wuPolicy 'WUServer') instead of Microsoft ($wuPolicy\AU UseWUServer = 1)"
    }
    $uxValues = Get-ItemProperty -Path $ux -ErrorAction SilentlyContinue
    if ($uxValues) {
        foreach ($p in $uxValues.PSObject.Properties | Where-Object { $_.Name -match '^Pause.*(ExpiryTime|EndTime)$' }) {
            $until = [datetime]::MinValue
            if ([datetime]::TryParse("$($p.Value)", [ref]$until) -and $until -gt (Get-Date)) {
                Write-Fail "[Windows Update] Updates are paused until $($until.ToString('yyyy-MM-dd')) ($($p.Name)). Unless you did that: Settings > Windows Update > Resume updates"
                break
            }
        }
    }

    try {
        if ((New-Object -ComObject Microsoft.Update.SystemInfo).RebootRequired) {
            Write-Host '  [Windows Update] A restart from earlier updates is waiting; some updates may not install until then' -ForegroundColor Yellow
            Add-RestartReason 'Windows Update is already waiting for a restart'
        }
    } catch {
        Write-Verbose 'restart status unknown'
    }

    Write-Banner 'Searching Windows Update' '.'
    $session = New-Object -ComObject Microsoft.Update.Session
    $session.ClientApplicationID = 'win11.restrict.and.scan'
    $searcher = $session.CreateUpdateSearcher()
    if ($useMu) {
        # 3 = a service named by ServiceID, here Microsoft Update (which includes
        # everything Windows Update has)
        $searcher.ServerSelection = 3
        $searcher.ServiceID = $muId
    }
    # No Type: both software and driver updates. Hidden ones were hidden on purpose.
    try {
        $found = @($searcher.Search('IsInstalled=0 and IsHidden=0').Updates)
    } catch {
        Write-Fail "[Windows Update] Search failed: $($_.Exception.Message)"
        return
    }
    $optional = @($found | Where-Object { $_.BrowseOnly })
    $wanted = @($found | Where-Object { -not $_.BrowseOnly })
    foreach ($u in $optional) { Write-Host "  [Windows Update] Optional, not installed: $($u.Title)" -ForegroundColor DarkGray }
    if ($wanted.Count -eq 0) {
        Write-Host '  [Windows Update] Up to date' -ForegroundColor Green
        return
    }
    Write-Host "  [Windows Update] $($wanted.Count) update(s) to install" -ForegroundColor Cyan

    # One at a time: some updates must install on their own, and one failing
    # doesn't hold up the rest. 2 = succeeded, 3 = succeeded with errors.
    $results = @{ 0 = 'not started'; 1 = 'in progress'; 2 = 'installed'; 3 = 'installed with errors'; 4 = 'failed'; 5 = 'aborted' }
    $restart = $false
    $i = 0
    foreach ($u in $wanted) {
        $i += 1
        $kind = if ($u.Type -eq 2) { 'Driver' } else { 'Update' }
        $title = "[$kind] $($u.Title)"
        Write-Host "  ($i/$($wanted.Count)) $title" -ForegroundColor Cyan
        if ($u.InstallationBehavior.CanRequestUserInput) {
            Write-Host '    Skipped: it asks questions while installing; install it from Settings > Windows Update' -ForegroundColor Yellow
            continue
        }
        try {
            if (-not $u.EulaAccepted) { $u.AcceptEula() }
            $one = New-Object -ComObject Microsoft.Update.UpdateColl
            [void]$one.Add($u)
            if (-not $u.IsDownloaded) {
                $downloader = $session.CreateUpdateDownloader()
                $downloader.Updates = $one
                $dl = $downloader.Download()
                if ($dl.ResultCode -notin 2, 3) {
                    Write-Fail "[Windows Update] Download $($results[[int]$dl.ResultCode]) (0x$('{0:X8}' -f $dl.HResult)): $title"
                    continue
                }
            }
            $installer = $session.CreateUpdateInstaller()
            $installer.Updates = $one
            # No installer windows; older Windows Update clients don't have the setting
            try { $installer.ForceQuiet = $true } catch { Write-Verbose 'ForceQuiet not available' }
            $result = $installer.Install()
            $code = [int]$result.ResultCode
            if ($code -in 2, 3) {
                Write-Host "    $($results[$code])" -ForegroundColor Green
            } else {
                Write-Fail "[Windows Update] Install $($results[$code]) (0x$('{0:X8}' -f $result.GetUpdateResult(0).HResult)): $title"
            }
            if ($result.RebootRequired) { $restart = $true }
        } catch {
            Write-Fail "[Windows Update] ${title}: $($_.Exception.Message)"
        }
    }
    if ($restart) { Add-RestartReason 'Windows updates that were just installed need a restart' }
}

# patchoffice: Microsoft 365 Apps and Office 2019/2021/2024 install as Click-to-Run,
# which updates itself with its own updater, not through Windows Update. This
# reports its version, channel and update settings, fails if updates are off,
# blocked or redirected away from Microsoft's servers, and asks the updater to
# check now. The updater works in the background and doesn't report back, so a
# new version shows on the next run (compared with the last run's version, kept
# in the log folder) or in any Office app under File > Account. Office apps are
# never closed; an update waits until they are. MSI-installed Office (2016 and
# older, mostly business copies) is updated through Microsoft Update instead, by
# patchwindows.
function Update-Office {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    $cfgPath = 'HKLM:\SOFTWARE\Microsoft\Office\ClickToRun\Configuration'
    $cfg = Get-ItemProperty -Path $cfgPath -ErrorAction SilentlyContinue
    if (-not $cfg) {
        Write-Host '  [Office] No Click-to-Run Office installed; MSI Office, if any, is updated by patchwindows' -ForegroundColor DarkGray
        return
    }
    $get = {
        param($from, $name)
        if ($from -and $from.PSObject.Properties[$name]) { "$($from.$name)" } else { '' }
    }

    # Version, against the last run's
    $version = & $get $cfg 'VersionToReport'
    $versionFile = Join-Path $LogDir 'office-version.txt'
    $last = if (Test-Path -LiteralPath $versionFile) { "$(Get-Content -LiteralPath $versionFile -TotalCount 1)".Trim() } else { '' }
    $products = (& $get $cfg 'ProductReleaseIds') -replace ',', ', '
    if ($last -and $version -and $last -ne $version) {
        Write-Host "  [Office] $products updated since the last run: $last -> $version" -ForegroundColor Green
    } else {
        Write-Host "  [Office] $products version $version" -ForegroundColor Green
    }
    if ($version) { Set-Content -LiteralPath $versionFile -Value $version -Encoding ASCII }

    # Update channel: a policy's choice wins over Office's own setting
    $policyPath = 'HKLM:\SOFTWARE\Policies\Microsoft\Office\16.0\Common\OfficeUpdate'
    $policy = Get-ItemProperty -Path $policyPath -ErrorAction SilentlyContinue
    $channels = @{
        '492350f6-3a01-4f97-b9c0-c7c6ddf67d60' = 'Current Channel'
        '64256afe-f5d9-4f86-8936-8840a6a4f5be' = 'Current Channel (Preview)'
        '5440fd1f-7ecb-4221-8110-145efaa6372f' = 'Beta Channel'
        '55336b82-a18d-4dd6-b5f6-9e5095c314a6' = 'Monthly Enterprise Channel'
        '7ffbc6bf-bc32-4f92-8982-f9dd17fd3114' = 'Semi-Annual Enterprise Channel'
        'b8f9b850-328d-4355-9145-c59439a0c4cf' = 'Semi-Annual Enterprise Channel (Preview)'
        'f2e724c1-748f-4b47-8fb8-8e0d210e9208' = 'Office 2019 (volume licence)'
        '5030841d-c919-4594-8d2d-84ae4f96e58e' = 'Office 2021 (volume licence)'
        '7983bac0-e531-40cf-be00-fd24fe66619c' = 'Office 2024 (volume licence)'
    }
    $channelUrl = & $get $cfg 'UpdateChannel'
    if (-not $channelUrl) { $channelUrl = & $get $cfg 'CDNBaseUrl' }
    $channel = '(unknown)'
    if ($channelUrl -match '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}') {
        $channel = if ($channels.ContainsKey($Matches[0])) { $channels[$Matches[0]] } else { $Matches[0] }
    }
    $branch = & $get $policy 'updatebranch'
    if ($branch) { $channel = "$branch (set by policy)" }
    Write-Host "  [Office] Update channel: $channel" -ForegroundColor Green

    # Off, blocked or redirected
    if ((& $get $cfg 'UpdatesEnabled') -eq 'False' -or (& $get $policy 'enableautomaticupdates') -eq '0') {
        Write-Fail '[Office] Automatic updates are off (File > Account > Update Options in any Office app, or the cis-office step)'
    }
    # Office normally gets updates from officecdn.microsoft.com. A business can
    # point it at a file share; on a stand-alone PC anything else is suspect.
    foreach ($source in @(
        @{ Where = "$cfgPath UpdateUrl"; Url = (& $get $cfg 'UpdateUrl') }
        @{ Where = "$policyPath updatepath"; Url = (& $get $policy 'updatepath') }
    )) {
        if ($source.Url -and $source.Url -notmatch '^https?://officecdn\.microsoft\.com/') {
            Write-Fail "[Office] Updates come from $($source.Url) instead of Microsoft ($($source.Where))"
        }
    }
    $svc = Get-Service -Name 'ClickToRunSvc' -ErrorAction SilentlyContinue
    if ($svc -and "$($svc.StartType)" -eq 'Disabled') {
        Write-Fail '[Office] The Microsoft Office Click-to-Run service is disabled, so Office can''t update. Unless you did that: Set-Service ClickToRunSvc -StartupType Automatic'
    }
    $task = Get-ScheduledTask -TaskPath '\Microsoft\Office\' -TaskName 'Office Automatic Updates 2.0' -ErrorAction SilentlyContinue
    if (-not $task) {
        Write-Fail '[Office] The "Office Automatic Updates 2.0" scheduled task is missing; repair Office (Settings > Apps > Installed apps > Microsoft 365 > Modify > Quick Repair)'
    } elseif ("$($task.State)" -eq 'Disabled') {
        Write-Fail '[Office] The "Office Automatic Updates 2.0" scheduled task is disabled. Unless you did that: Enable-ScheduledTask -TaskPath ''\Microsoft\Office\'' -TaskName ''Office Automatic Updates 2.0'''
    }

    # Check for updates now
    $clientDir = & $get $cfg 'ClientFolder'
    if (-not $clientDir) {
        # The 64-bit Common Files, even from 32-bit PowerShell
        $common = if ($env:CommonProgramW6432) { $env:CommonProgramW6432 } else { $env:CommonProgramFiles }
        $clientDir = Join-Path $common 'microsoft shared\ClickToRun'
    }
    $client = Join-Path $clientDir 'OfficeC2RClient.exe'
    if (-not (Test-Path -LiteralPath $client)) {
        Write-Fail "[Office] Office's updater isn't at $client; repair Office"
        return
    }
    $sig = Get-AuthenticodeSignature -LiteralPath $client
    $signer = if ($sig.SignerCertificate) { $sig.SignerCertificate.Subject } else { 'no signer' }
    if ($sig.Status -ne 'Valid' -or $signer -notmatch 'O=Microsoft Corporation') {
        Write-Fail "[Office] $client isn't validly signed by Microsoft ($($sig.Status), $signer); not run"
        return
    }
    $open = @(Get-Process -Name 'WINWORD', 'EXCEL', 'POWERPNT', 'OUTLOOK', 'ONENOTE', 'MSACCESS', 'MSPUB', 'VISIO', 'WINPROJ' -ErrorAction SilentlyContinue |
        ForEach-Object { $_.ProcessName } | Sort-Object -Unique)
    # displaylevel=false: no windows; forceappshutdown=false: never close open apps
    $p = Start-Process -FilePath $client -ArgumentList '/update', 'user', 'displaylevel=false', 'forceappshutdown=false' -PassThru -WindowStyle Hidden
    if (-not $p.WaitForExit(120000)) {
        Write-Host '  [Office] Update check started; still running in the background' -ForegroundColor Green
    } elseif ($p.ExitCode -ne 0) {
        Write-Fail "[Office] Office's updater exited with code $($p.ExitCode)"
        return
    } else {
        Write-Host '  [Office] Update check started; any update downloads and installs in the background' -ForegroundColor Green
    }
    if ($open) {
        Write-Host "  [Office] Open now: $($open -join ', '). An update finishes once they're closed" -ForegroundColor Yellow
    }
}

# patchchoco
function Update-ChocolateyPackage {
    if (-not (Get-Command choco -ErrorAction SilentlyContinue)) {
        Write-Skip 'Chocolatey is not installed'
        return
    }
    Invoke-Native choco 'upgrade', 'all', '--ignore-dependencies', '-y'
    if ($LASTEXITCODE -ne 0) { Write-Fail "choco exited $LASTEXITCODE" }
}

# patchmsstore
function Update-StoreApp {
    if (Test-Winget) {
        Write-Banner 'winget upgrade --source msstore' '.'
        Invoke-Native winget 'upgrade', '--source', 'msstore', '--accept-source-agreements' -Skip $WingetProgress
        Test-WingetExit 'winget upgrade --source msstore'
        Write-Banner 'winget upgrade --all --source msstore' '.'
        Invoke-Native winget 'upgrade', '--all', '--include-unknown', '--source', 'msstore',
            '--accept-source-agreements', '--accept-package-agreements',
            '--disable-interactivity' -Skip $WingetProgress
        Test-WingetExit 'winget upgrade --all --source msstore'
    }
    Write-Banner 'Store update scan' '.'
    try {
        Get-CimInstance -Namespace root/cimv2/mdm/dmmap -ClassName MDM_EnterpriseModernAppManagement_AppManagement01 -ErrorAction Stop |
            Invoke-CimMethod -MethodName UpdateScanMethod -ErrorAction Stop |
            Out-Null
        Write-Host 'Store update scan started.  Updates install in the background'
    } catch {
        Write-Fail "Store update scan: $($_.Exception.Message)"
    }
}

# patchwinget
function Update-WingetPackage {
    if (-not (Test-Winget)) { return }
    Write-Banner 'winget upgrade --all' '.'
    Invoke-Native winget 'upgrade', '--all', '--include-unknown', '--accept-source-agreements',
        '--accept-package-agreements', '--disable-interactivity' -Skip $WingetProgress
    Test-WingetExit 'winget upgrade --all'
}

# A date from the browsers' release lists, as UTC. Windows PowerShell leaves
# JSON dates as text; PowerShell 7 makes them dates. Edge's have no time
# zone and are UTC.
function ConvertTo-UtcDate($Value) {
    if ($Value -is [datetime]) { return $Value.ToUniversalTime() }
    [datetimeoffset]::Parse("$Value", [Globalization.CultureInfo]::InvariantCulture,
        [Globalization.DateTimeStyles]::AssumeUniversal).UtcDateTime
}

# Whether a browser version is current, from its maker's release list:
# Current is $true, $false, or $null when it can't tell, and Why says so.
#   Chrome: Google offers several versions at once while an update rolls out
#   to more and more PCs. Current while Google still offers it, or stopped
#   less than 3 days ago (the next one may not have reached this PC yet).
#   Edge: the list has only the newest version. Current when this is that
#   version or newer, or the newest came out less than 3 days ago.
function Test-BrowserCurrent {
    param([Parameter(Mandatory)][string]$Browser, [Parameter(Mandatory)][version]$Version)
    $cutoff = (Get-Date).ToUniversalTime().AddDays(-3)
    $result = { param($c, $why) [pscustomobject]@{ Current = $c; Why = $why } }
    if ($Browser -eq 'Chrome') {
        $uri = "https://versionhistory.googleapis.com/v1/chrome/platforms/win64/channels/stable/versions/all/releases?filter=version=$Version"
        $releases = @(@((Invoke-RestMethod -UseBasicParsing -TimeoutSec 60 -Uri $uri -ErrorAction Stop).releases) | Where-Object { $_ })
        if ($releases.Count -eq 0) { return & $result $null "Google never offered $Version on Chrome's stable channel (a beta or extended stable Chrome?)" }
        $ended = [datetime]::MinValue
        foreach ($r in $releases) {
            $fraction = if ($r.PSObject.Properties['fraction']) { [double]$r.fraction } else { 1 }
            if (-not $r.serving.PSObject.Properties['endTime']) {
                if ($fraction -gt 0) { return & $result $true "Google still offers $Version" }
                continue
            }
            $end = ConvertTo-UtcDate $r.serving.endTime
            if ($end -gt $ended) { $ended = $end }
        }
        if ($ended -gt $cutoff) { return & $result $true "Google stopped offering $Version on $($ended.ToString('yyyy-MM-dd')); its next version is still reaching PCs" }
        return & $result $false "Google stopped offering $Version on $($ended.ToString('yyyy-MM-dd'))"
    }
    $latest = $null
    # A JSON array comes back as one object, so @() would nest it
    $products = Invoke-RestMethod -UseBasicParsing -TimeoutSec 60 -Uri 'https://edgeupdates.microsoft.com/api/products' -ErrorAction Stop
    foreach ($product in $products) {
        if ($product.Product -ne 'Stable') { continue }
        foreach ($r in @($product.Releases)) {
            if ($r.Platform -ne 'Windows' -or $r.Architecture -ne 'x64') { continue }
            if (-not $latest -or [version]$r.ProductVersion -gt [version]$latest.ProductVersion) { $latest = $r }
        }
    }
    if (-not $latest) { return & $result $null "Microsoft's list has no Edge for Windows" }
    $newest = [version]$latest.ProductVersion
    $published = ConvertTo-UtcDate $latest.PublishedTime
    if ($Version -ge $newest) { return & $result $true "the newest is $newest" }
    if ($published -gt $cutoff) { return & $result $true "Edge $newest came out on $($published.ToString('yyyy-MM-dd')) and is still reaching PCs" }
    & $result $false "Edge $newest came out on $($published.ToString('yyyy-MM-dd'))"
}

# patchbrowsers: Chrome and Edge up to date. Each updates itself (Google
# Updater, Microsoft Edge Update) from scheduled tasks; this turns those
# tasks and services back on if something turned them off, starts the tasks
# now rather than waiting for their next check, and, if the browser is out
# of date (Test-BrowserCurrent), waits up to 10 minutes for the new version.
# Fails if it's still out of date. An update downloaded while the browser
# is open waits until it's closed: that's a note, and a line in the message
# at the end, and the browser itself asks to be relaunched
# ($BrowserRelaunchNotification at the top).
function Update-Browser {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $ProgressPreference = 'SilentlyContinue'
    $browsers = @()
    foreach ($b in @(
            @{ Name = 'Chrome'; Exe = 'chrome.exe'; Process = 'chrome'; About = 'Help > About Google Chrome'
                Tasks = @('GoogleUpdate*'); Services = @('gupdate', 'gupdatem', 'GoogleUpdater*')
                Dirs = @("$env:ProgramFiles\Google\Chrome\Application", "${env:ProgramFiles(x86)}\Google\Chrome\Application",
                    "$env:LOCALAPPDATA\Google\Chrome\Application") }
            @{ Name = 'Edge'; Exe = 'msedge.exe'; Process = 'msedge'; About = 'Settings > About Microsoft Edge'
                Tasks = @('MicrosoftEdgeUpdate*'); Services = @('edgeupdate', 'edgeupdatem')
                Dirs = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application", "$env:ProgramFiles\Microsoft\Edge\Application") })) {
        $b.Dir = $b.Dirs | Where-Object { $_ -and (Test-Path -LiteralPath (Join-Path $_ $b.Exe)) } | Select-Object -First 1
        if ($b.Dir) { $browsers += $b } else { Write-Host "  [$($b.Name)] Not installed" -ForegroundColor DarkGray }
    }

    # The running version is the .exe's. One downloaded while the browser
    # was open waits in a folder named for its version (with new_chrome.exe
    # or new_msedge.exe) until the browser is closed.
    $running = { param($b) [version](Get-Item -LiteralPath (Join-Path $b.Dir $b.Exe)).VersionInfo.ProductVersion }
    $installed = {
        param($b)
        $v = @(Get-ChildItem -LiteralPath $b.Dir -Directory -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -match '^\d+(\.\d+){3}$' } | ForEach-Object { [version]$_.Name } | Sort-Object -Descending)
        $r = & $running $b
        if ($v.Count -and $v[0] -gt $r) { $v[0] } else { $r }
    }
    $check = {
        param($b, $v)
        try {
            Test-BrowserCurrent -Browser $b.Name -Version $v
        } catch {
            [pscustomobject]@{ Current = $null; Why = "couldn't get the latest version: $($_.Exception.Message)" }
        }
    }

    foreach ($b in $browsers) {
        # Updates stop for good when the updater's services or tasks are off
        # (some "speed up your PC" tools and malware do that)
        foreach ($svc in @(Get-Service -Name $b.Services -ErrorAction SilentlyContinue)) {
            if ("$($svc.StartType)" -ne 'Disabled') { continue }
            try {
                Set-TrackedValue -Path "HKLM:\SYSTEM\CurrentControlSet\Services\$($svc.Name)" -Name 'Start' -Value 3
                Write-Fail "[$($b.Name)] Its update service $($svc.Name) was disabled; set back to Manual"
            } catch {
                Write-Fail "[$($b.Name)] Its update service $($svc.Name) is disabled and couldn't be turned back on: $($_.Exception.Message)"
            }
        }
        $tasks = @(Get-ScheduledTask -TaskName $b.Tasks -ErrorAction SilentlyContinue)
        if ($tasks.Count -eq 0) {
            Write-Fail "[$($b.Name)] Its updater has no scheduled tasks, so it doesn't update by itself. Reinstall $($b.Name) to put them back"
        }
        foreach ($t in $tasks) {
            if ("$($t.State)" -eq 'Disabled') {
                try {
                    Enable-ScheduledTask -InputObject $t -ErrorAction Stop | Out-Null
                    Write-Fail "[$($b.Name)] Its update task $($t.TaskName) was turned off; turned back on"
                } catch {
                    Write-Fail "[$($b.Name)] Its update task $($t.TaskName) is turned off and couldn't be turned back on: $($_.Exception.Message)"
                    continue
                }
            }
            try { Start-ScheduledTask -InputObject $t -ErrorAction Stop } catch { Write-Verbose "couldn't start $($t.TaskName)" }
        }
        $b.Before = & $installed $b
        $b.Check = & $check $b $b.Before
        Write-Host "  [$($b.Name)] $($b.Before): $($b.Check.Why). Its updater has been started" -ForegroundColor DarkGray
    }

    # Wait for the out-of-date ones (a download of about 100-200 MB)
    $waiting = @($browsers | Where-Object { $_.Check.Current -eq $false })
    $deadline = (Get-Date).AddMinutes(10)
    while ($waiting.Count -gt 0 -and (Get-Date) -lt $deadline) {
        Start-Sleep -Seconds 15
        foreach ($b in $waiting) {
            $now = & $installed $b
            if ($now -gt $b.Before) {
                $b.Before = $now
                $b.Check = & $check $b $now
            }
        }
        $waiting = @($waiting | Where-Object { $_.Check.Current -eq $false })
    }

    foreach ($b in $browsers) {
        $now = & $installed $b
        $run = & $running $b
        switch ($b.Check.Current) {
            $false { Write-Fail "[$($b.Name)] Out of date: version $now. $($b.Check.Why), and its updater didn't install a newer one in 10 minutes. Open $($b.Name) > $($b.About) to update it" }
            $true { Write-Host "  [$($b.Name)] Up to date: $now ($($b.Check.Why))" -ForegroundColor Green }
            default { Write-Host "  [$($b.Name)] Version $now; can't tell if it's the latest: $($b.Check.Why)" -ForegroundColor Yellow }
        }
        if ($now -gt $run) {
            $open = @(Get-Process -Name $b.Process -ErrorAction SilentlyContinue |
                    Where-Object { "$($_.Path)" -like "$($b.Dir)\*" })
            if ($open.Count -gt 0) {
                $script:Notes.Add("[$($b.Name)] Updated to $now, but $run is still running: close every $($b.Name) window and open it again")
                $script:BrowserRelaunch.Add($b.Name)
            } else {
                Write-Host "  [$($b.Name)] $now takes over the next time it's opened" -ForegroundColor Green
            }
        }
    }
}

# softwarelist: every installed program as a CPE
# (cpe:2.3:part:vendor:product:version), for OpenCVE, in
# installed-software-<PC name>.csv in the log folder, replaced each run.
# After the updates, so the versions are current. OpenCVE alerts on
# vendor/product subscriptions: the Vendor and Product columns. Each
# program's comes from $SoftwareCpeMap (Match = known, as does Windows'),
# or is guessed from its winget or Chocolatey ID, or its publisher and
# name (Match = guess). A guess can be a vendor or product NVD doesn't use;
# add the right one to $SoftwareCpeMap. Sources: Windows itself, Programs
# and Features (the PC's and each user's), Store apps (Microsoft's own only
# when listed), winget export and choco list. One row per CPE; FoundAs
# says where it was found.
function Save-SoftwareList {
    $rows = @{}
    # Plain names for installed-programs-<PC name>.txt, by where they're listed
    $names = [ordered]@{}
    foreach ($s in 'Windows Settings > Apps > Installed apps', 'Microsoft Store', 'winget', 'Chocolatey') {
        $names[$s] = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    }
    $settingsApps = $names['Windows Settings > Apps > Installed apps']
    function Get-Prop($o, [string]$n) { if ($o -and $o.PSObject.Properties[$n]) { "$($o.$n)".Trim() } else { '' } }

    # Lower case, spaces as _, no (c) (R) TM signs
    function ConvertTo-CpeWord([string]$s) {
        $s = $s.ToLowerInvariant() -replace '[\u00a9\u00ae\u2122]', ''
        ($s.Trim() -replace '\s+', '_' -replace '_+', '_').Trim('_')
    }

    # A CPE 2.3 value: characters other than letters, digits, _ . - get a
    # backslash (notepad++ is notepad\+\+); empty is *
    function ConvertTo-CpeValue([string]$s) {
        if (-not $s) { return '*' }
        $s -replace '([^A-Za-z0-9_.\-])', '\$1'
    }

    function Find-MappedCpe([string[]]$names) {
        foreach ($m in $SoftwareCpeMap) {
            foreach ($n in $names) { if ($n -and $n -match $m.Match) { return $m.Cpe } }
        }
        $null
    }

    # "Microsoft Corporation" -> Microsoft, "The Git Development Community" -> Git
    function Get-VendorGuess([string]$publisher) {
        $w = @(($publisher -replace '[,.]', ' ' -replace '^\s*the\s+', '') -split '\s+' | Where-Object { $_ })
        if ($w.Count) { $w[0] } else { '' }
    }

    # "Mozilla Firefox (x64 en-US)" from Mozilla -> Firefox; "Python 3.12.1
    # (64-bit)" from Python -> Python
    function Get-ProductGuess([string]$name, [string]$vendor) {
        $p = $name -replace '\([^)]*\)', ' ' -replace '\s+-\s+.*$', ''
        $p = ($p -replace '\bv?\d+(\.\d+)+\b', ' ' -replace '\b(x64|x86|amd64|arm64|64-bit|32-bit)\b', ' ').Trim()
        if ($vendor -and $p -match "^$([regex]::Escape($vendor))(\s+|$)(.*)$") { $p = $Matches[2] }
        if ($p.Trim()) { $p } else { $vendor }
    }

    # winget and Store IDs: Publisher.Package, a version part dropped
    # (Python.Python.3.12 -> python:python)
    function Get-IdGuess([string]$id) {
        $parts = @($id -split '\.' | Where-Object { $_ })
        $product = @($parts | Select-Object -Skip 1 | Where-Object { $_ -notmatch '^\d+$' }) -join '_'
        if (-not $product) { $product = $parts[0] }
        $parts[0], $product
    }

    function Add-Software {
        param([string]$Name, [string]$Version, [string]$Vendor, [string]$Product, [string]$From,
            [string]$Part = 'a', [string]$Match = 'guess')
        $mapped = Find-MappedCpe @($Name)
        if ($mapped) {
            $Vendor, $Product = $mapped -split ':', 2
            $Match = 'known'
        }
        $Vendor = ConvertTo-CpeWord $Vendor
        $Product = ConvertTo-CpeWord $Product
        if (-not $Vendor -or -not $Product) { return }
        $Version = ConvertTo-CpeWord $Version
        $cpe = 'cpe:2.3:{0}:{1}:{2}:{3}:*:*:*:*:*:*:*' -f $Part, (ConvertTo-CpeValue $Vendor),
            (ConvertTo-CpeValue $Product), (ConvertTo-CpeValue $Version)
        if (-not $rows.ContainsKey($cpe)) {
            $rows[$cpe] = [pscustomobject]@{
                CPE = $cpe; Vendor = $Vendor; Product = $Product; Version = $Version; Match = $Match
                FoundAs = [System.Collections.Generic.List[string]]::new()
            }
        }
        $entry = "${From}: $Name"
        if (-not $rows[$cpe].FoundAs.Contains($entry)) { $rows[$cpe].FoundAs.Add($entry) }
    }

    # Windows itself, as NVD names it: windows_11_24h2 10.0.26100.<UBR>
    $nt = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $build = Get-Prop $nt 'CurrentBuildNumber'
    $release = Get-Prop $nt 'DisplayVersion'
    $winName = if ([int]$build -ge 22000) { 'windows_11' } else { 'windows_10' }
    Add-Software -Name "Windows $($winName -replace '\D', '') $release" -Version "10.0.$build.$(Get-Prop $nt 'UBR')" `
        -Vendor 'microsoft' -Product "${winName}_$release" -From 'Windows' -Part 'o' -Match 'known'

    # Programs and Features, without Windows updates and the hidden parts of
    # a program (each is listed under the program itself)
    $addUninstall = {
        param($root)
        foreach ($k in @(Get-ChildItem -LiteralPath $root -ErrorAction SilentlyContinue)) {
            $v = Get-ItemProperty -LiteralPath $k.PSPath -ErrorAction SilentlyContinue
            $name = Get-Prop $v 'DisplayName'
            if (-not $name -or (Get-Prop $v 'SystemComponent') -eq '1' -or (Get-Prop $v 'ParentKeyName') -or
                (Get-Prop $v 'ReleaseType') -match 'update|hotfix') { continue }
            [void]$settingsApps.Add($name)
            $publisher = Get-Prop $v 'Publisher'
            $vendor = Get-VendorGuess $(if ($publisher) { $publisher } else { $name })
            Add-Software -Name $name -Version (Get-Prop $v 'DisplayVersion') -Vendor $vendor `
                -Product (Get-ProductGuess $name $vendor) -From 'Programs'
        }
    }
    & $addUninstall 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall'
    & $addUninstall 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall'
    Invoke-InEachUserHive {
        param($root, $label)
        & $addUninstall "$root\Software\Microsoft\Windows\CurrentVersion\Uninstall"
    }

    # Store apps, for every user. Microsoft's own (Photos, Calculator...) only
    # when $SoftwareCpeMap lists them.
    $packages = @()
    try {
        $packages = @(Get-AppxPackage -AllUsers -ErrorAction Stop |
            Where-Object { "$($_.SignatureKind)" -eq 'Store' -and -not $_.IsFramework -and -not $_.IsResourcePackage })
    } catch {
        Write-Host "  [Software] Couldn't list Store apps: $($_.Exception.Message)" -ForegroundColor Yellow
    }
    # The names Start and Settings show, which many manifests only point to
    # (ms-resource:), by package family
    $startNames = @{}
    try {
        foreach ($a in @(Get-StartApps -ErrorAction Stop)) {
            if ("$($a.AppID)" -match '^([^!\\]+_[a-z0-9]{13})!' -and -not $startNames.ContainsKey($Matches[1])) { $startNames[$Matches[1]] = "$($a.Name)" }
        }
    } catch {
        Write-Verbose "no Start menu names: $($_.Exception.Message)"
    }
    foreach ($pkg in $packages) {
        $display = ''
        $publisher = ''
        try {
            $props = ([xml](Get-Content -LiteralPath (Join-Path $pkg.InstallLocation 'AppxManifest.xml') -Raw -ErrorAction Stop)).Package.Properties
            # ms-resource: names are only in the app's resources
            if ("$($props.DisplayName)" -notmatch '^ms-resource:') { $display = "$($props.DisplayName)".Trim() }
            if ("$($props.PublisherDisplayName)" -notmatch '^ms-resource:') { $publisher = "$($props.PublisherDisplayName)".Trim() }
        } catch {
            Write-Verbose "no manifest for $($pkg.Name)"
        }
        $shown = if ($startNames.ContainsKey("$($pkg.PackageFamilyName)")) { $startNames["$($pkg.PackageFamilyName)"] } elseif ($display) { $display } else { $pkg.Name }
        [void]$names['Microsoft Store'].Add($shown)
        [void]$settingsApps.Add($shown)
        $mapped = Find-MappedCpe @($display, $pkg.Name)
        if ("$($pkg.Publisher)" -match '^CN=Microsoft Corporation,' -and -not $mapped) { continue }
        $name = if ($mapped -and -not (Find-MappedCpe @($display))) { $pkg.Name } elseif ($display) { $display } else { $pkg.Name }
        if ($display -and $publisher) {
            $vendor = Get-VendorGuess $publisher
            $product = Get-ProductGuess $display $vendor
        } else {
            $vendor, $product = Get-IdGuess $pkg.Name
            # Store publisher IDs (5319275A.WhatsAppDesktop) aren't names
            if ($vendor -match '^[0-9A-F]{8}$') { $vendor = $product }
        }
        Add-Software -Name $name -Version "$($pkg.Version)" -Vendor $vendor -Product $product -From 'Store'
    }

    # winget: every package it matches to its catalog, whoever installed it.
    # Its Store matches are listed above, under their names.
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        $export = Join-Path $LogDir "winget-export-$runStamp.json"
        Invoke-Native winget 'export', '-o', $export, '--include-versions', '--accept-source-agreements',
            '--disable-interactivity' -Skip "$WingetProgress|not available from any source"
        if (Test-Path -LiteralPath $export) {
            try {
                $json = Get-Content -LiteralPath $export -Raw | ConvertFrom-Json
                foreach ($src in @($json.Sources)) {
                    if ("$($src.SourceDetails.Name)" -eq 'msstore') { continue }
                    foreach ($p in @($src.Packages)) {
                        $id = "$($p.PackageIdentifier)"
                        if (-not $id) { continue }
                        $vendor, $product = Get-IdGuess $id
                        Add-Software -Name $id -Version "$($p.Version)" -Vendor $vendor -Product $product -From 'winget'
                    }
                }
            } catch {
                Write-Host "  [Software] Couldn't read winget's list: $($_.Exception.Message)" -ForegroundColor Yellow
            }
            Remove-Item -LiteralPath $export -Force -ErrorAction SilentlyContinue
        } else {
            Write-Host "  [Software] winget export made no list (exit $LASTEXITCODE)" -ForegroundColor Yellow
        }

        # winget list's Name column, which starts each line and ends where the
        # Id column starts (the headers are in Windows' language). Long names
        # are cut short, ending in an ellipsis.
        $out = @(& winget list --accept-source-agreements --disable-interactivity 2>&1 |
                ForEach-Object { ("$_" -split "`r")[-1] })
        $dash = -1
        for ($i = 1; $i -lt $out.Count; $i++) { if ($out[$i] -match '^-{10,}\s*$') { $dash = $i; break } }
        if ($dash -gt 0 -and $out[$dash - 1] -match '^(\S+\s+)\S') {
            $idStart = $Matches[1].Length
            for ($i = $dash + 1; $i -lt $out.Count; $i++) {
                if (-not $out[$i].Trim()) { break }
                if ($out[$i].Length -le $idStart) { continue }
                $n = $out[$i].Substring(0, $idStart).Trim()
                if ($n) { [void]$names['winget'].Add($n) }
            }
        } else {
            Write-Host "  [Software] Couldn't read winget list (exit $LASTEXITCODE)" -ForegroundColor Yellow
        }
    }

    # Chocolatey: id|version lines. Version 2 lists only what's installed;
    # version 1 needs --local-only. A .install or .portable package is the
    # program itself.
    if (Get-Command choco -ErrorAction SilentlyContinue) {
        $chocoVersion = "$(& choco --version | Select-Object -First 1)"
        $chocoArgs = if ($chocoVersion -match '^\s*1\.') { @('list', '--local-only', '-r') } else { @('list', '-r') }
        foreach ($line in @(& choco @chocoArgs)) {
            $id, $ver = "$line" -split '\|', 2
            if (-not $ver) { continue }
            [void]$names['Chocolatey'].Add($id)
            if ($id -match '^kb\d+') { continue }
            $id = $id -replace '\.(install|portable|commandline)$', ''
            Add-Software -Name $id -Version $ver -Vendor $id -Product $id -From 'choco'
        }
    }

    $list = @($rows.Values | Sort-Object Vendor, Product, Version | ForEach-Object {
            [pscustomobject]@{
                CPE = $_.CPE; Vendor = $_.Vendor; Product = $_.Product; Version = $_.Version
                Match = $_.Match; FoundAs = ($_.FoundAs -join '; ')
            }
        })
    $path = Join-Path $LogDir "installed-software-$env:COMPUTERNAME.csv"
    try {
        $list | Export-Csv -LiteralPath $path -NoTypeInformation -Encoding UTF8 -ErrorAction Stop
    } catch {
        Write-Fail "[Software] Couldn't write ${path}: $($_.Exception.Message)"
        return
    }
    $script:SoftwareList = $path
    $known = @($list | Where-Object { $_.Match -eq 'known' }).Count
    Write-Host "  [Software] $($list.Count) CPEs: $known known (Windows and `$SoftwareCpeMap), $($list.Count - $known) guessed" -ForegroundColor Green
    Write-Host "  [Software] For OpenCVE: $path" -ForegroundColor Green

    $text = [System.Collections.Generic.List[string]]::new()
    $text.Add("Installed programs on $env:COMPUTERNAME, $(Get-Date -Format 'yyyy-MM-dd HH:mm')")
    foreach ($s in $names.Keys) {
        $text.Add('')
        $text.Add("$s ($($names[$s].Count))")
        foreach ($n in @($names[$s] | Sort-Object)) { $text.Add("    $n") }
    }
    $namesPath = Join-Path $LogDir "installed-programs-$env:COMPUTERNAME.txt"
    try {
        Set-Content -LiteralPath $namesPath -Value $text -Encoding UTF8 -ErrorAction Stop
    } catch {
        Write-Fail "[Software] Couldn't write ${namesPath}: $($_.Exception.Message)"
        return
    }
    $script:ProgramList = $namesPath
    Write-Host "  [Software] Names: $namesPath ($(@($names.Keys | ForEach-Object { "$($names[$_].Count) $_" }) -join ', '))" -ForegroundColor Green
}

# msert: Microsoft Safety Scanner, a second opinion that doesn't depend on Defender's
# installation. It uses the same engine and signatures, packaged separately, so it
# still works if malware has disabled or damaged Defender. It expires 10 days after
# download, so a fresh copy is downloaded every run (a few hundred MB), its
# Microsoft signature checked before it runs, and deleted afterwards. Detect only
# (/N): it reports, and Defender or you remove. Only on Fridays and with
# -FullScan, as a full scan (can take hours), since every run downloads it;
# Defender and Emsisoft scan on the other days. msert.exe scans in its own process, so
# unlike Defender it can run at below-normal priority. Runs before mywinvscan so
# the two scans don't compete. Results come from this run's part of
# %SystemRoot%\debug\msert.log, which Safety Scanner adds to each run.
function Start-SafetyScan {
    $full = Test-FullScanDay
    $why = if ($FullScan) { '-FullScan' } else { 'Friday' }
    if (-not $full) {
        Write-Host 'Microsoft Safety Scanner runs on Fridays (or with -FullScan); skipped today' -ForegroundColor DarkGray
        return
    }
    $url = if ([Environment]::Is64BitOperatingSystem) { 'https://go.microsoft.com/fwlink/?LinkId=212732' } else { 'https://go.microsoft.com/fwlink/?LinkId=212733' }
    $dir = Join-Path $env:TEMP "msert-$PID"
    $exe = Join-Path $dir 'msert.exe'
    $log = Join-Path $env:SystemRoot 'debug\msert.log'
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    try {
        Write-Host 'Downloading Microsoft Safety Scanner'
        try {
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            # Windows PowerShell redraws its progress bar for every chunk, which slows downloads
            $ProgressPreference = 'SilentlyContinue'
            Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $exe -TimeoutSec 900 -ErrorAction Stop
        } catch {
            Write-Fail "Safety Scanner download: $($_.Exception.Message)"
            return
        }
        $sig = Get-AuthenticodeSignature -LiteralPath $exe
        $signer = if ($sig.SignerCertificate) { $sig.SignerCertificate.Subject } else { 'no signer' }
        if ($sig.Status -ne 'Valid' -or $signer -notmatch 'O=Microsoft Corporation') {
            Write-Fail "the Safety Scanner download isn't validly signed by Microsoft ($($sig.Status), $signer); not run"
            return
        }

        # Safety Scanner adds to its log each run; this run's part is what's new
        $before = [string](Get-Content -LiteralPath $log -Raw -ErrorAction SilentlyContinue)
        # From msert /? (Microsoft doesn't document them elsewhere): /Q quiet,
        # no window; /N detect only; /F full scan. /F:Y would also clean, and
        # /H detects only high and severe threats; neither is used.
        $opts = @('/Q', '/N')
        if ($full) { $opts += '/F' }
        Write-Host "Running a $(if ($full) { "full scan ($why; this can take hours)" } else { 'quick scan' }), detect only: msert.exe $($opts -join ' ')"
        try {
            $p = Start-Process -FilePath $exe -ArgumentList $opts -WindowStyle Hidden -PassThru -ErrorAction Stop
        } catch {
            Write-Fail "could not start the Safety Scanner: $($_.Exception.Message)"
            return
        }
        try { $p.PriorityClass = 'BelowNormal' } catch { Write-Verbose 'priority unchanged' }
        $p.WaitForExit()

        $after = [string](Get-Content -LiteralPath $log -Raw -ErrorAction SilentlyContinue)
        $run = if ($before -and $after.StartsWith($before)) { $after.Substring($before.Length) } else { $after }
        $lines = @($run.Trim() -split "`r?`n")
        $lines | ForEach-Object { "  $_" } | Out-Host
        # Results Summary lists each threat as "Found <name>, not removed."; the
        # scan results above it as "Threat Detected: <name>..."
        $found = @($lines | Where-Object { $_ -match '^\s*Found\s' })
        if (-not $found) { $found = @($lines | Where-Object { $_ -match '^\s*Threat Detected' }) }
        if ($found) {
            Write-Fail "Safety Scanner found $($found.Count) threat(s), not removed (detect only); run a Defender scan or remove them: $(($found | ForEach-Object { $_.Trim() }) -join '; ')"
        } elseif ($run -match 'No infection found') {
            Write-Host 'Safety Scanner: no infection found' -ForegroundColor Green
        } else {
            Write-Fail "Safety Scanner results unclear (exit code $($p.ExitCode)); see $log"
        }
    } finally {
        Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# eekscan: Emsisoft Emergency Kit's command-line scanner, a2cmd.exe. A different
# engine from Defender's (Bitdefender's plus Emsisoft's own), so unlike the Safety
# Scanner it's an independent second opinion. Runs only if C:\EEK exists (the kit
# is portable: extract it there). Updates its signatures, then scans detect only
# (no /quarantine or /delete). Every day: /memory /traces /malware. On
# Fridays and with -FullScan, a second run scans every file on the system
# drive, /f=C:\ (can take hours). The two are separate runs because a2cmd
# ignores /f= when /malware is given too. From a2cmd /? (version 2025.7):
# /memory scans running programs for malware, /traces the registry and disk
# for spyware traces, and /malware does both; /pup also reports potentially
# unwanted programs, which is what many scam installs are; /archive and /ntfs
# make a file scan look inside archives and NTFS alternate data streams;
# /rebootallowed lets it restart Windows "if this is required to remove
# found threats", which can't happen here, as nothing is removed. a2cmd has
# no /full: given a switch it doesn't know it scans nothing ("Incorrect
# parameters - no objects to scan"), which is a failure here.
# Output goes to eek-scan-<date>.log in $LogDir, which opens in Notepad at
# the end of the run if anything is found.
# This runs as administrator, but a folder made at the root of C: can be changed
# by the user who made it, so a2cmd.exe must be validly signed by Emsisoft, checked
# before the update and again after it.
# a2cmd's exit codes and summary wording are checked conservatively: a detection
# line, a non-zero "found" count or a non-zero exit code is a failure, and so is
# output with no summary at all.
function Start-EmsisoftScan {
    $eek = Join-Path $env:SystemDrive 'EEK'
    if (-not (Test-Path -LiteralPath $eek)) {
        Write-Skip "$eek not found (Emsisoft Emergency Kit isn't installed)"
        return
    }
    $a2cmd = @('bin64', 'bin32') | ForEach-Object { Join-Path $eek "$_\a2cmd.exe" } |
        Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if (-not $a2cmd) {
        Write-Fail "a2cmd.exe not found in $eek\bin64 or $eek\bin32"
        return
    }
    $signedByEmsisoft = {
        $s = Get-AuthenticodeSignature -LiteralPath $a2cmd
        $s.Status -eq 'Valid' -and $s.SignerCertificate -and $s.SignerCertificate.Subject -match 'Emsisoft'
    }
    if (-not (& $signedByEmsisoft)) {
        Write-Fail "$a2cmd isn't validly signed by Emsisoft; not run"
        return
    }

    # a2cmd's result codes, from a2cmd /?
    $meaning = {
        param($code)
        switch ($code) {
            0 { 'no infections found / done' }
            1 { 'infections found' }
            2 { 'unable to connect to the service' }
            3 { 'not started: insufficient permissions' }
            4 { 'incorrect command or parameter' }
            5 { 'unable to initialize the scan engine' }
            6 { 'required files missing: reinstall the kit' }
            7 { 'quarantine restore or delete failed' }
            8 { 'update failed' }
            9 { 'needs elevated permissions' }
            10 { 'Windows version not supported' }
            default { 'unknown code' }
        }
    }

    Write-Banner 'a2cmd /update' '.'
    Invoke-Native $a2cmd '/update'
    if ($LASTEXITCODE -ne 0) {
        Write-Host "WARN: a2cmd /update exited $LASTEXITCODE ($(& $meaning $LASTEXITCODE)); scanning with the signatures it has" -ForegroundColor Yellow
    }
    if (-not (& $signedByEmsisoft)) {
        Write-Fail "$a2cmd isn't validly signed by Emsisoft after the update; not run"
        return
    }

    # One argument list per a2cmd run. /f= gets a run of its own, without
    # /malware: a2cmd ignores /f= when /malware is given too.
    $settings = @('/pup', '/archive', '/ntfs', '/rebootallowed')
    $runs = @(, (@('/memory', '/traces', '/malware') + $settings))
    if (Test-FullScanDay) {
        $why = if ($FullScan) { '-FullScan' } else { 'Friday' }
        Write-Host "Emsisoft: every file on $env:SystemDrive\ too ($why); this can take hours" -ForegroundColor Cyan
        $runs += , (@("/f=$env:SystemDrive\") + $settings)
    }
    $log = Join-Path $LogDir "eek-scan-$runStamp.log"
    $out = @()
    $rc = 0
    $count = 0
    foreach ($arguments in $runs) {
        Write-Banner "a2cmd $($arguments -join ' ')" '.'
        # Shown as it runs, and kept for the result check and the log
        $part = @(& $a2cmd @arguments 2>&1 | ForEach-Object {
                $line = "$_" -replace "`0", ''
                $line | Out-Host
                $line
            })
        if ($LASTEXITCODE -ne 0 -and $rc -eq 0) { $rc = $LASTEXITCODE }
        $out += $part
        # Each run ends with its own "Found: n"; one without it makes the result unclear
        $summary = $part | Where-Object { $_ -match '(?i)^\s*found\s*:?\s*\d+\s*$' } | Select-Object -Last 1
        if ($summary -match '(\d+)\s*$') {
            if ($count -ge 0) { $count += [int]$Matches[1] }
        } else {
            $count = -1
            if ($part -match '(?i)incorrect parameters') {
                Write-Fail "a2cmd didn't accept: $($arguments -join ' ') ($(@($part -match '(?i)incorrect parameters')[0].Trim()))"
            }
        }
    }
    Set-Content -LiteralPath $log -Value $out -Encoding UTF8

    $detected = @($out | Where-Object { $_ -match '(?i)\bdetected:' })
    if ($detected -or $count -gt 0 -or $rc -ne 0) {
        $what = if ($detected) { ($detected | ForEach-Object { $_.Trim() }) -join '; ' } elseif ($count -gt 0) { "$count found" } else { 'no detections listed' }
        Write-Fail "Emsisoft found malware or failed (exit code $rc, $(& $meaning $rc); nothing removed, detect only; see $log): $what"
        # Found something: open the log in Notepad at the end of the run
        if ($detected -or $count -gt 0) { $script:EekLog = $log }
    } elseif ($count -eq 0) {
        Write-Host 'Emsisoft Emergency Kit: no malware found' -ForegroundColor Green
    } else {
        Write-Fail "Emsisoft results unclear: no summary in the output (exit code $rc, $(& $meaning $rc)); see $log"
    }

    # The kit's quarantine. These scans only detect, so anything in it was
    # quarantined by hand (or by an earlier version of this script). Added
    # to the log, and to the report when it lists anything: what's left once
    # a2cmd's banner and an empty-quarantine message are taken out.
    Write-Banner 'a2cmd /ql' '.'
    $ql = @(& $a2cmd '/ql' 2>&1 | ForEach-Object {
            $line = "$_" -replace "`0", ''
            $line | Out-Host
            $line
        })
    Add-Content -LiteralPath $log -Value (@('', '=== a2cmd /ql (quarantine)') + $ql) -Encoding UTF8
    $items = @($ql | Where-Object {
            $_.Trim() -and $_ -notmatch '(?i)^\s*(emsisoft commandline scanner|last update|update time|\(c\))' -and
            $_ -notmatch '(?i)\b(no objects|no items|nothing|is empty|0 objects)\b'
        } | ForEach-Object { $_.Trim() })
    if ($items.Count -gt 0) {
        $script:Notes.Add("Emsisoft quarantine (a2cmd /ql; restore with a2cmd /qr=<n>, delete with /qd=<n>):$(Format-ItemList $items)")
    } else {
        Write-Host 'Emsisoft quarantine: empty' -ForegroundColor Green
    }
}

# mywinvscan: starts a Defender scan limited to 80% CPU and returns: full on
# Fridays and with -FullScan, quick (minutes) otherwise. The scan runs in a
# hidden PowerShell of its own, so it keeps going after this script ends; a
# full one can take hours. Its output and MpCmdRun's exit code (0 clean or remediated,
# 2 needs attention) go to defender-scan-<date>.log in $LogDir. MsMpEng.exe does the
# scanning and its priority can't be lowered, so the CPU limit is set in Defender's
# preferences. MpCmdRun.exe isn't on PATH, and the current one is in a versioned
# Platform dir.
function Start-DefenderScan {
    $cpu = 80
    $log = Join-Path $LogDir "defender-scan-$runStamp.log"
    # A second run while the first scan is still going would start another
    # full scan on top of it.
    try {
        $mp = Get-MpComputerStatus -ErrorAction Stop
        if ($mp.FullScanInProgress -or $mp.QuickScanInProgress) {
            Write-Host 'A Defender scan is already running; this run left it alone' -ForegroundColor Yellow
            $script:Notes.Add('A Defender scan was already running, so this run did not start another')
            return
        }
    } catch {
        Write-Verbose "scan status unknown: $($_.Exception.Message)"
    }
    $platform = Join-Path $env:ProgramData 'Microsoft\Windows Defender\Platform'
    # Newest version first; numbers are padded so 4.18.10 sorts after 4.18.9
    $mpcmd = Get-ChildItem -LiteralPath $platform -Directory -ErrorAction SilentlyContinue |
        Sort-Object { [regex]::Replace($_.Name, '\d+', { param($m) $m.Value.PadLeft(10, '0') }) } -Descending |
        ForEach-Object { Join-Path $_.FullName 'MpCmdRun.exe' } |
        Where-Object { Test-Path -LiteralPath $_ } |
        Select-Object -First 1
    if (-not $mpcmd) { $mpcmd = Join-Path $env:ProgramFiles 'Windows Defender\MpCmdRun.exe' }
    if (-not (Test-Path -LiteralPath $mpcmd)) {
        Write-Fail 'MpCmdRun.exe not found'
        return
    }

    # By default Defender throttles only scheduled scans. These preferences
    # persist, so scheduled scans get the same limit afterwards.
    Write-Host "Limiting Defender scans to ${cpu}% CPU"
    try {
        Set-MpPreference -ScanAvgCPULoadFactor $cpu -ThrottleForScheduledScanOnly $false -ErrorAction Stop
        Get-MpPreference | Format-List ScanAvgCPULoadFactor, ThrottleForScheduledScanOnly | Out-Host
    } catch {
        Write-Host "WARN: could not set the Defender CPU limit; the scan will not be throttled: $($_.Exception.Message)" -ForegroundColor Yellow
    }
    # ScanType 2 = full, 1 = quick
    $full = Test-FullScanDay
    # No -CpuThrottling: Microsoft documents it only as "the maximum CPU usage
    # percentage" (default 50), not whether it takes a value, and a switch
    # MpCmdRun rejects would mean no scan at all. The limit above covers
    # "scheduled and custom scans"; if a quick or full scan started here
    # isn't one of those, it uses more CPU, which is the safer failure.
    $opts = @('-Scan', '-ScanType', $(if ($full) { '2' } else { '1' }))

    # The hidden PowerShell runs MpCmdRun, logs its output, then appends the exit
    # code. Encoded, so there is no quoting to survive Windows command-line parsing.
    $q = { param($s) "'" + ($s -replace "'", "''") + "'" }
    $command = "& $(& $q $mpcmd) $($opts -join ' ') 2>&1 | Out-File -Encoding ascii -FilePath $(& $q $log)`n" +
        "Add-Content -Encoding ascii -Path $(& $q $log) -Value `"MpCmdRun exit code: `$LASTEXITCODE (0 = clean or remediated)`""
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($command))
    Write-Host "Starting $mpcmd $($opts -join ' ')"
    try {
        Start-Process -WindowStyle Hidden -ErrorAction Stop `
            -FilePath (Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe') `
            -ArgumentList '-NoProfile', '-NonInteractive', '-EncodedCommand', $encoded
    } catch {
        Write-Fail "could not start the Defender scan: $($_.Exception.Message)"
        return
    }
    Write-Host 'Defender full scan started in the background. When it finishes, the exit code is'
    Write-Host "at the end of $log; non-zero means check Windows Security > Protection history."
    Write-Host "Cancel it with: & '$mpcmd' -Scan -Cancel"
}

# winhealthcheck: checks the Windows component store and system files, and reports
# what to run next. Output is collected, so nothing shows until each step finishes.
# Summary matching is English-only. On Fridays and with -FullScan: it takes a
# while, and a problem here doesn't appear overnight.
function Test-WindowsHealth {
    if (-not (Test-FullScanDay)) {
        Write-Host 'DISM and sfc run on Fridays (or with -FullScan); skipped today' -ForegroundColor DarkGray
        return
    }
    $cmds = @(
        , @('dism.exe', '/Online', '/Cleanup-Image', '/ScanHealth')
        , @('sfc.exe', '/scannow')
        , @('dism.exe', '/Online', '/Cleanup-Image', '/AnalyzeComponentStore')
    )
    # Blank lines, and the progress bars and "N% complete" lines that \r redraws
    $progress = '^\s*$|^\s*\[[= ]*[0-9.]+%[= ]*\]\s*$|[0-9]+% complete\.?\s*$'
    $found = [System.Collections.Generic.List[string]]::new()
    foreach ($c in $cmds) {
        # @() matters: with one argument $rest would be a plain string, and
        # splatting a string passes each character separately (/ s c a n...)
        $exe = $c[0]
        $rest = @($c | Select-Object -Skip 1)
        $line = $c -join ' '
        Write-Banner $line '.'
        Write-Host 'Running; this can take 10-30 minutes...'
        # sfc writes UTF-16 when its output is redirected
        $saved = [Console]::OutputEncoding
        if ($exe -eq 'sfc.exe') {
            try { [Console]::OutputEncoding = [Text.Encoding]::Unicode } catch { Write-Verbose 'no console' }
        }
        try {
            $out = @(& $exe @rest 2>&1 |
                ForEach-Object { "$_" -replace "`0", '' } |
                Where-Object { $_ -notmatch $progress })
            $rc = $LASTEXITCODE
        } finally {
            try { [Console]::OutputEncoding = $saved } catch { Write-Verbose 'no console' }
        }
        $out | Out-Host
        $text = $out -join "`n"
        if ($rc -ne 0) { $found.Add("$line exited $rc") }
        if ($text -like '*component store is repairable*') {
            $found.Add('Component store is corrupt but repairable: run DISM /Online /Cleanup-Image /RestoreHealth, then sfc /scannow')
        } elseif ($text -like '*component store is not repairable*') {
            $found.Add('Component store is NOT repairable: an in-place Windows repair install is needed')
        } elseif ($text -like '*unable to fix some of them*') {
            $found.Add('sfc could not fix some files: run DISM /Online /Cleanup-Image /RestoreHealth, then sfc /scannow again; details in C:\Windows\Logs\CBS\CBS.log')
        } elseif ($text -like '*successfully repaired them*') {
            $found.Add('sfc found and repaired corrupt files; details in C:\Windows\Logs\CBS\CBS.log')
        } elseif ($text -like '*could not perform the requested operation*') {
            $found.Add('sfc could not run; try again after a reboot')
        } elseif ($text -like '*Cleanup Recommended : Yes*') {
            $found.Add('Component store cleanup recommended: run DISM /Online /Cleanup-Image /StartComponentCleanup')
        }
    }
    Write-Banner 'Windows health summary' '.'
    if ($found.Count -eq 0) {
        Write-Host 'No problems found'
    } else {
        foreach ($f in $found) {
            Write-Host $f
            $script:Notes.Add("${script:Step}: $f")
        }
    }
}

# windiskcheck: online NTFS check of the system drive (chkdsk /scan): finds problems
# while Windows runs and queues fixes it can't make online. Exit codes, per
# Microsoft's chkdsk docs: 0 none found, 1 found and fixed, 2 cleanup done or
# needed, 3 not fixed. On Fridays and with -FullScan, like winhealthcheck.
function Test-SystemDisk {
    if (-not (Test-FullScanDay)) {
        Write-Host 'chkdsk runs on Fridays (or with -FullScan); skipped today' -ForegroundColor DarkGray
        return
    }
    $drive = $env:SystemDrive
    # chkdsk redraws a "Progress: ... done; Stage: ..." line, one line each once redirected
    Invoke-Native chkdsk.exe $drive, '/scan' -Skip '^\s*Progress: '
    $rc = $LASTEXITCODE
    switch ($rc) {
        0 { Write-Host "chkdsk: no problems found on $drive" }
        1 { Write-Host "chkdsk: problems found on $drive and fixed" }
        2 { Write-Host "chkdsk: only housekeeping on $drive (cleanup done, or left for a /f run)" }
        default {
            Write-Fail "chkdsk exited ${rc}: $drive could not be checked, or problems were not fixed."
            Write-Host "      Run chkdsk $drive /spotfix and answer Y to fix them at the next restart"
        }
    }
}

# Store apps (in a WindowsApps folder) are signed as a whole package, not file
# by file, so many of their programs have no Authenticode signature of their
# own. The package signature, which Windows checks when it installs the app,
# covers AppxBlockMap.xml, and that holds a hash of every 64 KB block of every
# file in the package. Returns '' when $Path is in a Store- or Windows-signed
# package that Windows reports as intact and the file matches the block map;
# otherwise, the reason it doesn't.
$script:PackagesByName = $null
function Test-PackagedFile {
    param([string]$Path)
    if ($Path -notmatch '^(?<dir>.+\\WindowsApps\\(?<name>[^\\]+))\\(?<rel>.+)$') { return 'not in a Store app folder' }
    $dir = $Matches.dir
    $name = $Matches.name
    $rel = $Matches.rel
    if ($null -eq $script:PackagesByName) {
        $script:PackagesByName = @{}
        try {
            foreach ($p in @(Get-AppxPackage -AllUsers -ErrorAction Stop)) { $script:PackagesByName["$($p.PackageFullName)"] = $p }
        } catch {
            Write-Verbose "no Store app list: $($_.Exception.Message)"
        }
    }
    $pkg = $script:PackagesByName[$name]
    if (-not $pkg) { return 'not in an installed package' }
    if ("$($pkg.SignatureKind)" -notin 'Store', 'System') { return "package signed as $($pkg.SignatureKind)" }
    if ("$($pkg.Status)" -ne 'Ok') { return "package status $($pkg.Status)" }

    try {
        $map = [xml](Get-Content -LiteralPath (Join-Path $dir 'AppxBlockMap.xml') -Raw -ErrorAction Stop)
    } catch {
        return 'no readable AppxBlockMap.xml'
    }
    $method = $map.DocumentElement.GetAttribute('HashMethod')
    $algo = switch -Wildcard ($method) { '*#sha256' { 'SHA256' } '*#sha384' { 'SHA384' } '*#sha512' { 'SHA512' } default { '' } }
    if (-not $algo) { return "unknown block map hash $method" }
    $entry = $map.DocumentElement.ChildNodes |
        Where-Object { $_.LocalName -eq 'File' -and $_.GetAttribute('Name') -eq $rel } | Select-Object -First 1
    if (-not $entry) { return 'not listed in the package block map' }
    $blocks = @($entry.ChildNodes | Where-Object { $_.LocalName -eq 'Block' })
    $size = [long]$entry.GetAttribute('Size')
    if ($blocks.Count -ne [math]::Ceiling($size / 65536)) { return 'package block map is malformed' }

    $hasher = [Security.Cryptography.HashAlgorithm]::Create($algo)
    $buf = New-Object byte[] 65536
    $fs = $null
    try {
        $fs = [IO.File]::Open($Path, 'Open', 'Read', 'ReadWrite')
        if ($fs.Length -ne $size) { return 'size differs from the package block map' }
        foreach ($b in $blocks) {
            $n = 0
            while ($n -lt $buf.Length) {
                $r = $fs.Read($buf, $n, $buf.Length - $n)
                if ($r -le 0) { break }
                $n += $r
            }
            # Base64 is case-sensitive
            if ([Convert]::ToBase64String($hasher.ComputeHash($buf, 0, $n)) -cne $b.GetAttribute('Hash')) {
                return 'content differs from the package block map'
            }
        }
    } catch {
        return "couldn't read it: $($_.Exception.Message)"
    } finally {
        if ($fs) { $fs.Dispose() }
        $hasher.Dispose()
    }
    ''
}

# mywinprocsigs: running programs without a valid Authenticode signature
function Find-UnsignedProcess {
    Write-Banner 'Processes W/O Valid Authenticode Signature' '.'
    # Listed for review. Many legitimate programs are unsigned, so this is a note
    # in the summary rather than a failure. Renamed or relocated Windows programs
    # are the failure, in Find-LolbasCopy. Store app programs pass when they
    # match their signed package (Test-PackagedFile); otherwise the reason is
    # shown in brackets.
    $unsigned = @(Get-Process | Where-Object Path | ForEach-Object Path | Sort-Object -Unique |
        ForEach-Object {
            $s = Get-AuthenticodeSignature -LiteralPath $_ -ErrorAction SilentlyContinue
            if ($s -and $s.Status -ne 'Valid') {
                if ($_ -notmatch '\\WindowsApps\\') {
                    '{0,-14} {1}' -f $s.Status, $_
                } elseif ($why = Test-PackagedFile $_) {
                    '{0,-14} {1} ({2})' -f $s.Status, $_, $why
                }
            }
        })
    $unsigned
    if ($unsigned.Count) {
        $script:Notes.Add("${script:Step}: $($unsigned.Count) running programs have no valid Authenticode signature:$(Format-ItemList $unsigned)")
    }
}

# The LOLBAS list (lolbas-project.github.io) of Windows programs attackers misuse,
# such as certutil and mshta. Downloaded once per run; $null if it can't be.
$script:LolbasList = $null
$script:LolbasError = ''
function Get-LolbasList {
    if ($null -eq $script:LolbasList -and -not $script:LolbasError) {
        try {
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            # Windows PowerShell redraws its progress bar for every chunk, which slows downloads
            $ProgressPreference = 'SilentlyContinue'
            $script:LolbasList = @((Invoke-WebRequest -UseBasicParsing -TimeoutSec 120 -ErrorAction Stop -Uri https://lolbas-project.github.io/api/lolbas.json).Content | ConvertFrom-Json)
        } catch {
            $script:LolbasError = $_.Exception.Message
        }
    }
    $script:LolbasList
}

# mywinprocsigs, second part: a copy of a LOLBAS program is still validly signed by
# Microsoft, so Find-UnsignedProcess passes it. Alerts on a running one that was
# renamed, or that runs from outside its usual folders.
function Find-LolbasCopy {
    Write-Banner 'Windows Programs Renamed or Outside Their Usual Folders' '.'
    $ErrorActionPreference = 'SilentlyContinue'
    $list = Get-LolbasList
    if (-not $list) {
        "NOTE=`"Not checked: LOLBAS list not downloaded ($script:LolbasError)`""
        return
    }
    # Usual folders as wildcards: <version>, <username> and version-numbered
    # folders (Defender Platform\4.18.x-0) can be anything, and so can the drive
    $where = @{}
    foreach ($e in $list) {
        $n = "$($e.Name)".ToLower()
        if (-not $where.ContainsKey($n)) { $where[$n] = @() }
        foreach ($f in @($e.Full_Path)) {
            $p = "$($f.Path)"
            if ($p -notmatch '^[A-Za-z]:\\') { continue }
            $p = ($p -replace '<[^>]*>', '*') -replace '\\\d+(\.\d+)+[^\\]*\\', '\*\'
            $where[$n] += '?' + $p.Substring(1)
        }
    }
    # LOLBAS does not list every place Windows and Office keep these programs,
    # so folders only an administrator can write to are accepted too
    $trusted = "$env:SystemRoot\System32\*", "$env:SystemRoot\SysWOW64\*", "$env:SystemRoot\WinSxS\*",
        "$env:SystemRoot\Microsoft.NET\*", "$env:SystemRoot\SystemApps\*", "$env:ProgramFiles\*", "${env:ProgramFiles(x86)}\*"
    $writable = '\\(Temp|Tasks|Tracing|Debug|spool)\\'

    $found = 0
    $alerts = [System.Collections.Generic.List[string]]::new()
    foreach ($p in (Get-Process | Where-Object Path | ForEach-Object Path | Sort-Object -Unique)) {
        $leaf = (Split-Path -Leaf $p).ToLower()
        # The name it was built with; Windows programs give e.g. CertUtil.exe.MUI
        $orig = "$((Get-Item -LiteralPath $p).VersionInfo.OriginalFilename)".Trim().ToLower() -replace '\.mui$', ''
        if ($where.ContainsKey($orig)) { $name = $orig } elseif ($where.ContainsKey($leaf)) { $name = $leaf } else { continue }
        # Same-named programs from other publishers (e.g. Discord Update.exe) are not the LOLBAS one
        $s = Get-AuthenticodeSignature -LiteralPath $p
        if ($s.Status -ne 'Valid' -or $s.SignerCertificate.GetNameInfo('SimpleName', $false) -notlike 'Microsoft*') { continue }
        if ($name -ne $leaf) {
            $m = "Renamed Windows program=$p is $name"
            "ALERT=`"$m`""
            $alerts.Add($m)
            $found += 1
            continue
        }
        if ($where[$name] | Where-Object { $p -like $_ }) { continue }
        if ((Split-Path -Parent $p) -eq $env:SystemRoot) { continue }
        if (($trusted | Where-Object { $p -like $_ }) -and $p -notmatch $writable) { continue }
        $m = "Windows program=$name running from $p, outside its usual folders"
        "ALERT=`"$m`""
        $alerts.Add($m)
        $found += 1
    }

    if ($found) {
        "Found $found renamed or relocated Windows programs"
        Write-Fail "Found $found renamed or relocated Windows programs:$(Format-ItemList $alerts)"
    } else {
        "No renamed or relocated Windows programs running ($($where.Count) LOLBAS programs checked)"
    }
}

# winstartupcheck: startup entries that run LOLBAS programs. Malware that survives a
# reboot has to start from somewhere, so this looks at scheduled tasks, Run keys,
# Startup folders, services, Winlogon and WMI subscriptions. It also checks every
# shortcut on Desktops, in Start menus and pinned to the taskbar, since .lnk
# malware disguises itself as a document or hijacks an existing shortcut.
#   ALERT: the command shows a sign of misuse (a URL, javascript:, a scriptlet,
#     encoded PowerShell, a temp or public folder...), or Winlogon or WMI is set to
#     run something it normally does not, or a shortcut pads its arguments out of
#     sight or runs a program from a temp or public folder.
#   NOTE: a LOLBAS program started by a Run key, Startup folder, WMI subscription,
#     a scheduled task outside \Microsoft\ or a shortcut with arguments, for
#     review. Windows' own tasks and services use these programs all the time, so
#     they are only alerted on.
function Test-StartupEntry {
    Write-Banner 'Startup Entries Running LOLBAS Programs' '.'
    $ErrorActionPreference = 'SilentlyContinue'
    $count = @{ found = 0; noted = 0 }
    $alerts = [System.Collections.Generic.List[string]]::new()
    function Alert([string]$m) { "ALERT=`"$m`""; $alerts.Add($m); $count.found += 1 }
    function Note([string]$m) { "NOTE=`"$m`""; $count.noted += 1 }

    $names = @{}
    $list = Get-LolbasList
    if ($list) {
        foreach ($e in $list) { $names["$($e.Name)".ToLower()] = 1 }
        # LOLBAS leaves out PowerShell, the most common of all
        foreach ($n in 'powershell.exe', 'pwsh.exe') { $names[$n] = 1 }
    } else {
        Note "LOLBAS list not downloaded ($script:LolbasError), so only Winlogon and WMI are checked"
    }

    # Signs of misuse in a command line
    $signs = [ordered]@{
        'a URL' = '(?i)\b(https?|ftps?)://'
        'a network share' = '\\\\\w[\w.-]*\\'
        'script in a URL' = '(?i)\b(javascript|vbscript):'
        'a scriptlet or HTML application' = '(?i)\bscrobj\b|\.(sct|hta)\b'
        'certutil download or decode options' = '(?i)[-/](urlcache|verifyctl|decodehex|decode|encode)\b'
        'encoded or downloaded PowerShell' = '(?i)\s[-/](e|ec|en|enc\w*)\s|frombase64string|downloadstring|downloadfile|invoke-expression|\biex\b|net\.webclient'
        'a temporary or public folder' = '(?i)\\(users\\public|appdata\\local\\temp|windows\\temp)\\|%te?mp%'
        'a memory dump' = '(?i)minidump'
        'a BITS transfer' = '(?i)[-/](transfer|addfile)\b'
    }

    # LOLBAS programs a command runs: any word naming one (C:\...\certutil.exe,
    # mshta.exe), or a bare name (rundll32) that starts the command or follows
    # cmd /c, /k or start
    function Hits([string]$cmd) {
        $found = @{}
        $words = @($cmd -split "[\s`",;']+" | Where-Object { $_ })
        for ($i = 0; $i -lt $words.Count; $i++) {
            $w = ($words[$i] -split '[\\/]')[-1].ToLower()
            if ($names.ContainsKey($w)) {
                $found[$w] = 1
            } elseif (($i -eq 0 -or $words[$i - 1] -in '/c', '/k', 'start') -and $names.ContainsKey("$w.exe")) {
                $found["$w.exe"] = 1
            }
        }
        @($found.Keys | Sort-Object)
    }

    # $quiet: only alert, never note (Windows tasks and services)
    function Check([string]$src, [string]$cmd, [bool]$quiet) {
        $cmd = [Environment]::ExpandEnvironmentVariables($cmd).Trim()
        if (-not $cmd) { return }
        $bins = Hits $cmd
        if (-not $bins) { return }
        $why = @($signs.Keys | Where-Object { $cmd -match $signs[$_] })
        if ($why) {
            Alert "$src runs $($bins -join '+') with $($why -join ', '): $cmd"
        } elseif (-not $quiet) {
            Note "$src runs $($bins -join '+'): $cmd"
        }
    }

    # Scheduled tasks
    foreach ($t in Get-ScheduledTask) {
        foreach ($a in @($t.Actions)) {
            if ($a.Execute) { Check "Task $($t.TaskPath)$($t.TaskName)" "$($a.Execute) $($a.Arguments)" ($t.TaskPath -like '\Microsoft\*') }
        }
    }

    # Run keys, for the machine and every loaded user
    $keys = @()
    $roots = @('HKLM:\Software', 'HKLM:\Software\WOW6432Node') +
        @(Get-ChildItem Registry::HKEY_USERS | Where-Object { $_.PSChildName -notlike '*_Classes' } | ForEach-Object { "Registry::$($_.Name)\Software" })
    foreach ($r in $roots) {
        $keys += "$r\Microsoft\Windows\CurrentVersion\Run", "$r\Microsoft\Windows\CurrentVersion\RunOnce", "$r\Microsoft\Windows\CurrentVersion\Policies\Explorer\Run"
    }
    foreach ($k in $keys) {
        $item = Get-Item -LiteralPath $k
        if (-not $item) { continue }
        foreach ($v in $item.GetValueNames()) {
            if ($v) { Check "Run key $k\$v" "$($item.GetValue($v))" $false }
        }
    }

    # Startup folders: shortcuts are checked like commands; anything else is noted
    $sh = New-Object -ComObject WScript.Shell
    $dirs = @("$env:ProgramData\Microsoft\Windows\Start Menu\Programs\StartUp") +
        @(Get-ChildItem "$env:SystemDrive\Users" -Directory | ForEach-Object { "$($_.FullName)\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Startup" })
    foreach ($d in $dirs) {
        foreach ($f in Get-ChildItem -LiteralPath $d -File -Force) {
            if ($f.Name -eq 'desktop.ini') { continue }
            if ($f.Extension -eq '.lnk') {
                $l = $sh.CreateShortcut($f.FullName)
                Check "Startup shortcut $($f.FullName)" "`"$($l.TargetPath)`" $($l.Arguments)" $false
            } else {
                Note "Startup folder file $($f.FullName)"
            }
        }
    }

    # Every other shortcut: Desktops (including OneDrive's), Start menus and taskbar
    # pins. Malware arrives as a shortcut disguised as a document, or edits an
    # existing shortcut to run itself first. A shortcut that runs a LOLBAS program
    # with no arguments (Command Prompt, PowerShell) is normal, so only alerts.
    $places = @("$env:PUBLIC\Desktop", "$env:ProgramData\Microsoft\Windows\Start Menu\Programs") +
        @(Get-ChildItem "$env:SystemDrive\Users" -Directory | ForEach-Object {
            "$($_.FullName)\Desktop"
            "$($_.FullName)\AppData\Roaming\Microsoft\Windows\Start Menu\Programs"
            "$($_.FullName)\AppData\Roaming\Microsoft\Internet Explorer\Quick Launch"
            Get-ChildItem -LiteralPath $_.FullName -Directory -Filter 'OneDrive*' | ForEach-Object { "$($_.FullName)\Desktop" }
        })
    $shortcuts = 0
    # Sorted unique: the Public Desktop is also C:\Users\Public\Desktop
    foreach ($f in Get-ChildItem -LiteralPath $places -Recurse -File -Force -Filter *.lnk | Sort-Object FullName -Unique) {
        # Startup folders were checked above
        if ($f.DirectoryName -match '\\Start Menu\\Programs\\Startup$') { continue }
        $l = $sh.CreateShortcut($f.FullName)
        if (-not $l) { continue }
        $shortcuts += 1
        $target = [Environment]::ExpandEnvironmentVariables($l.TargetPath)
        $sargs = "$($l.Arguments)"
        if ($sargs -match '\s{20,}|[\r\n]') {
            # Padding pushes the real command out of sight in the Properties dialog
            Alert "Shortcut $($f.FullName) hides its arguments behind padding: `"$target`" $($sargs -replace '\s+', ' ')"
        } elseif ($target -match $signs['a temporary or public folder']) {
            Alert "Shortcut $($f.FullName) runs a program in a temporary or public folder: `"$target`" $sargs"
        } else {
            Check "Shortcut $($f.FullName)" "`"$target`" $sargs" (-not $sargs.Trim())
        }
    }

    # Services
    foreach ($s in Get-CimInstance Win32_Service) {
        if ($s.PathName) { Check "Service $($s.Name)" $s.PathName $true }
    }

    # Winlogon starts the shell and Userinit at every logon
    $wl = Get-ItemProperty -Path 'HKLM:\Software\Microsoft\Windows NT\CurrentVersion\Winlogon'
    if ($wl.Shell -and $wl.Shell -notmatch '^\s*explorer\.exe\s*$') { Alert "Winlogon Shell is $($wl.Shell), not explorer.exe" }
    if ($wl.Userinit -and $wl.Userinit -notmatch '^\s*([a-z]:\\windows\\system32\\)?userinit\.exe\s*,?\s*$') {
        Alert "Winlogon Userinit is $($wl.Userinit), not userinit.exe"
    }

    # WMI subscriptions run a command or script whenever an event fires
    foreach ($w in Get-CimInstance -Namespace root\subscription -ClassName CommandLineEventConsumer) {
        $cmd = "$($w.ExecutablePath) $($w.CommandLineTemplate)"
        if (Hits $cmd) { Check "WMI subscription $($w.Name)" $cmd $false } else { Note "WMI subscription $($w.Name) runs: $cmd" }
    }
    foreach ($w in Get-CimInstance -Namespace root\subscription -ClassName ActiveScriptEventConsumer) {
        Alert "WMI subscription $($w.Name) runs a $($w.ScriptingEngine) script"
    }

    if ($count.found) {
        "Found $($count.found) startup entries or shortcuts with signs of misuse, and $($count.noted) to review ($shortcuts shortcuts checked)"
        Write-Fail "Found $($count.found) startup entries or shortcuts with signs of misuse:$(Format-ItemList $alerts)"
    } elseif ($count.noted) {
        "No startup entries or shortcuts show signs of misuse; $($count.noted) listed above to review ($shortcuts shortcuts checked)"
    } else {
        "No startup entries or shortcuts run LOLBAS programs ($shortcuts shortcuts checked)"
    }
}

# winmodcheck: like modpkgcheck, but Windows drivers come with signatures, not
# packages. Alerts on loaded drivers without a valid signature, on settings that let
# unsigned or blocklisted drivers load, and on drivers in the loldrivers.io list of
# known vulnerable or malicious drivers (a ~35 MB download; if it fails, the rest of
# the check still runs). Drivers signed by someone other than Windows itself are
# listed for review.
function Test-DriverSignature {
    Write-Banner 'Windows Driver Signature Check' '.'
    $ErrorActionPreference = 'SilentlyContinue'
    $count = @{ found = 0; third = 0 }
    $alerts = [System.Collections.Generic.List[string]]::new()
    function Alert([string]$m) { "ALERT=`"$m`""; $alerts.Add($m); $count.found += 1 }
    function Note([string]$m) { "NOTE=`"$m`"" }
    # Kernel paths look like \SystemRoot\..., \??\C:\..., \Windows\..., or System32\...
    function Norm([string]$p) {
        $p = $p.Trim([char]34)
        if ($p -match '^\\SystemRoot\\') { return $env:SystemRoot + $p.Substring(11) }
        if ($p.StartsWith('\??\')) { return $p.Substring(4) }
        if ($p -match '^\\') { return $env:SystemDrive + $p }
        if ($p -notmatch '^[A-Za-z]:\\') { return $env:SystemRoot + '\' + $p }
        return $p
    }

    # Settings that let unsigned or blocklisted drivers load
    $bcd = bcdedit /enum '{current}' 2>$null
    if ($LASTEXITCODE -ne 0) {
        Note 'Boot options not checked: bcdedit failed'
    } else {
        foreach ($o in 'testsigning', 'nointegritychecks', 'debug') {
            if ($bcd -match "^$o\s+Yes") { Alert "Boot option $o is on" }
        }
    }
    try {
        if (-not (Confirm-SecureBootUEFI -ErrorAction Stop)) { Alert 'Secure Boot is off' }
    } catch {
        Note "Secure Boot not checked: $($_.Exception.Message)"
    }
    $dg = Get-CimInstance -Namespace root\Microsoft\Windows\DeviceGuard -ClassName Win32_DeviceGuard
    if ($dg -and $dg.SecurityServicesRunning -notcontains 2) {
        if ($script:HvciReported) {
            Note 'Memory Integrity (HVCI) is configured but not running (see the coreisolation step)'
        } elseif ($dg.SecurityServicesConfigured -contains 2) {
            Alert "Memory Integrity (HVCI) is configured but not running: $(Get-HvciReason $dg)"
        } else {
            Note 'Memory Integrity (HVCI) is off'
        }
    }
    $bl = (Get-ItemProperty -Path HKLM:\SYSTEM\CurrentControlSet\Control\CI\Config).VulnerableDriverBlocklistEnable
    if ($bl -eq 0) { Alert 'Microsoft vulnerable driver blocklist is off' }

    # Every loaded kernel image (including ntoskrnl.exe and hal.dll), plus running driver services
    $paths = @{}
    try {
        # Added once per session; a second Add-Type of the same type fails
        if (-not ('WinModCheck.Psapi' -as [type])) {
            Add-Type -Namespace WinModCheck -Name Psapi -MemberDefinition '
                [DllImport("psapi.dll")] public static extern bool EnumDeviceDrivers(IntPtr[] bases, int cb, out int needed);
                [DllImport("psapi.dll", CharSet = CharSet.Unicode)] public static extern int GetDeviceDriverFileNameW(IntPtr b, System.Text.StringBuilder name, int size);'
        }
        $need = 0
        [void][WinModCheck.Psapi]::EnumDeviceDrivers($null, 0, [ref]$need)
        $bases = New-Object IntPtr[] ($need / [IntPtr]::Size)
        if ([WinModCheck.Psapi]::EnumDeviceDrivers($bases, $need, [ref]$need)) {
            foreach ($b in $bases) {
                $sb = New-Object System.Text.StringBuilder 1024
                if ([WinModCheck.Psapi]::GetDeviceDriverFileNameW($b, $sb, 1024) -gt 0) { $paths[(Norm $sb.ToString())] = 1 }
            }
        }
    } catch {
        Write-Verbose "EnumDeviceDrivers failed: $($_.Exception.Message)"
    }
    if ($paths.Count -eq 0) { Note 'EnumDeviceDrivers gave no names, so only driver services are checked' }
    Get-CimInstance Win32_SystemDriver | Where-Object { $_.State -eq 'Running' -and $_.PathName } |
        ForEach-Object { $paths[(Norm $_.PathName)] = 1 }

    # SHA-256 of every sample in the loldrivers.io list
    $lol = @{}
    $why = 'no hashes in it'
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        # Windows PowerShell redraws its progress bar for every chunk, which makes a
        # download this size many times slower
        $ProgressPreference = 'SilentlyContinue'
        $json = (Invoke-WebRequest -UseBasicParsing -TimeoutSec 300 -ErrorAction Stop -Uri https://www.loldrivers.io/api/drivers.json).Content
        # The published hashes are lowercase. Get-FileHash returns uppercase.
        # Compare both in lowercase so a match does not depend on the table
        # ignoring case.
        foreach ($m in [regex]::Matches($json, '"SHA256"\s*:\s*"([0-9A-Fa-f]{64})"')) {
            $lol[$m.Groups[1].Value.ToLowerInvariant()] = 1
        }
    } catch {
        $why = $_.Exception.Message
    }
    if ($lol.Count -eq 0) {
        Note "Known vulnerable drivers not checked: loldrivers.io list not downloaded ($why)"
    } else {
        Note "Checking against $($lol.Count) loldrivers.io hashes"
    }

    foreach ($p in ($paths.Keys | Sort-Object)) {
        # Crash dump and hibernation copies of storage drivers (dump_x.sys,
        # hiber_x.sys) only exist in memory, so check the driver they copy
        if ((Split-Path -Leaf $p) -match '^(dump|hiber)_(.+)$') {
            $orig = (Split-Path -Parent $p) + '\' + $Matches[2]
            if ($paths.ContainsKey($orig)) { continue }
            if (Test-Path -LiteralPath $orig) { $p = $orig }
        }
        if (-not (Test-Path -LiteralPath $p)) { Alert "No file for driver=$p"; continue }
        $digest = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
        if ($lol.Count -and $digest -and $lol.ContainsKey($digest.ToLowerInvariant())) {
            Alert "Known vulnerable driver=$p (loldrivers.io)"
        }
        $s = Get-AuthenticodeSignature -LiteralPath $p
        if ($s.Status -ne 'Valid') { Alert "Bad signature for driver=$p status=$($s.Status)"; continue }
        # Third-party drivers are often signed by Microsoft too, as its Hardware Compatibility Publisher
        $signer = $s.SignerCertificate.GetNameInfo('SimpleName', $false)
        if ($signer -in 'Microsoft Windows', 'Microsoft Windows Publisher', 'Microsoft Corporation') { continue }
        $count.third += 1
        Note "Third-party driver=$p signer=$signer company=$("$((Get-Item -LiteralPath $p).VersionInfo.CompanyName)".Trim())"
    }

    if ($count.found) {
        "Found $($count.found) driver problems"
        Write-Fail "Found $($count.found) driver problems:$(Format-ItemList $alerts)"
    } elseif ($count.third) {
        "No driver problems found, and $($count.third) third-party drivers are validly signed"
    } else {
        'No driver problems found, and every loaded driver is signed by Windows'
    }
}

# ---------------------------------------------------------------
# Restore point, removals, and checks that only report
# ---------------------------------------------------------------

# One restore point before the hardening steps. Windows refuses a second point
# within 24 hours (SystemRestorePointCreationFrequency, left at its default);
# that refusal is a note, not a failure. Anything else is a failure, and the
# run continues either way.
function New-DailyRestorePoint {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner 'Creating a System Restore Point' '.'

    try {
        Enable-ComputerRestore -Drive $env:SystemDrive -ErrorAction Stop
    } catch {
        Write-Fail "[Restore point] Couldn't turn on System Restore for ${env:SystemDrive}: $($_.Exception.Message)"
        return
    }

    $desc = "win11.restrict.and.scan $runStamp"
    $warn = @()
    $created = $false
    try {
        Checkpoint-Computer -Description $desc -RestorePointType MODIFY_SETTINGS `
            -WarningVariable warn -WarningAction Continue -ErrorAction Stop
        $created = $true
    } catch {
        $warn += "$_"
    }
    $warnText = (@($warn) | ForEach-Object { "$_" }) -join ' '
    $mine = @()
    try {
        $mine = @(Get-ComputerRestorePoint -ErrorAction Stop | Where-Object { $_.Description -eq $desc })
    } catch {
        $mine = @()
    }
    if ($mine.Count -gt 0 -or ($created -and $warnText -notmatch 'already been created|1440 minutes')) {
        Write-Host "  [Restore point] Created: $desc" -ForegroundColor Green
        return
    }
    if ($warnText -match 'already been created|1440 minutes') {
        Write-Host '  [Restore point] Windows skipped it: a restore point was created in the last 24 hours' -ForegroundColor Yellow
        $note = 'A restore point was already created in the last 24 hours, so this run did not create another'
        if (-not $script:Notes.Contains($note)) { $script:Notes.Add($note) }
        return
    }
    $why = if ($warnText) { $warnText } else { 'Checkpoint-Computer did not create it' }
    Write-Fail "[Restore point] Couldn't create one: $why"
}

# Quick Assist is the program tech-support scams talk people into opening.
# Remove the installed app, the copy Windows would reinstall for a new user,
# and the Windows capability. If it was here, removing it is noted so a
# return (Windows Update puts it back) shows up on the next run too.
# A failure is only a copy that could not be removed.
function Remove-QuickAssist {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner 'Removing Quick Assist' '.'

    $removed = [System.Collections.Generic.List[string]]::new()
    $found = $false
    $listFailed = $false
    # -AllUsers lists the same package once per user. Remove each full name once.
    $seenPkg = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)

    $packages = @()
    try {
        $packages = @(Get-AppxPackage -AllUsers -Name '*QuickAssist*' -ErrorAction Stop)
    } catch {
        $listFailed = $true
        Write-Fail "[Quick Assist] Couldn't list installed apps: $($_.Exception.Message)"
    }
    foreach ($pkg in $packages) {
        if (-not $pkg.PackageFullName -or -not $seenPkg.Add($pkg.PackageFullName)) { continue }
        $found = $true
        try {
            Remove-AppxPackage -Package $pkg.PackageFullName -AllUsers -ErrorAction Stop
            $removed.Add($pkg.Name)
        } catch {
            # -AllUsers is missing on older Windows; remove it for this user instead
            if ("$_" -match 'AllUsers') {
                try {
                    Remove-AppxPackage -Package $pkg.PackageFullName -ErrorAction Stop
                    $removed.Add("$($pkg.Name) (this user)")
                } catch {
                    Write-Fail "[Quick Assist] Couldn't remove $($pkg.Name): $($_.Exception.Message)"
                }
            } else {
                Write-Fail "[Quick Assist] Couldn't remove $($pkg.Name): $($_.Exception.Message)"
            }
        }
    }

    $provisioned = @()
    try {
        $provisioned = @(Get-AppxProvisionedPackage -Online -ErrorAction Stop | Where-Object {
            $display = ''
            $full = ''
            if ($_.PSObject.Properties['DisplayName']) { $display = "$($_.DisplayName)" }
            if ($_.PSObject.Properties['PackageName']) { $full = "$($_.PackageName)" }
            $display -match 'QuickAssist' -or $full -match 'QuickAssist'
        })
    } catch {
        $listFailed = $true
        Write-Fail "[Quick Assist] Couldn't list provisioned apps: $($_.Exception.Message)"
    }
    foreach ($pkg in $provisioned) {
        $found = $true
        $full = ''
        if ($pkg.PSObject.Properties['PackageName']) { $full = "$($pkg.PackageName)" }
        $label = if ($pkg.PSObject.Properties['DisplayName'] -and $pkg.DisplayName) { "$($pkg.DisplayName)" } else { $full }
        if (-not $full) {
            Write-Fail "[Quick Assist] Couldn't remove provisioned $label (no package name)"
            continue
        }
        try {
            Remove-AppxProvisionedPackage -Online -PackageName $full -ErrorAction Stop | Out-Null
            $removed.Add("provisioned $label")
        } catch {
            Write-Fail "[Quick Assist] Couldn't remove provisioned ${label}: $($_.Exception.Message)"
        }
    }

    $caps = @()
    try {
        $caps = @(Get-WindowsCapability -Online -Name 'App.Support.QuickAssist*' -ErrorAction Stop |
            Where-Object { "$($_.State)" -ne 'NotPresent' })
    } catch {
        $listFailed = $true
        Write-Fail "[Quick Assist] Couldn't list the Quick Assist Windows capability: $($_.Exception.Message)"
    }
    foreach ($cap in $caps) {
        $found = $true
        try {
            $result = Remove-WindowsCapability -Online -Name $cap.Name -ErrorAction Stop
            $removed.Add($cap.Name)
            if ($result.RestartNeeded) {
                Add-RestartReason 'Removing Quick Assist finishes at the next restart'
            }
        } catch {
            Write-Fail "[Quick Assist] Couldn't remove $($cap.Name): $($_.Exception.Message)"
        }
    }

    if ($removed.Count -gt 0) {
        $msg = "[Quick Assist] Was installed ($($removed -join ', ')); removed it. Windows Update sometimes puts it back, which the next run will catch"
        Write-Host "  $msg" -ForegroundColor Yellow
        $script:Notes.Add($msg)
    } elseif (-not $found -and -not $listFailed) {
        Write-Host '  [Quick Assist] Not installed' -ForegroundColor Green
    }
}

# Remote access programs other than Windows' own (not CIS). Tech-support
# scams get the person to install one, then use it to take over the PC: to
# "remove a virus", to log in to the bank while the screen is blanked, or to
# come back later. Windows' own are the quickassist and remoteaccess steps.
# Every run looks for them in installed programs (for everyone and for each
# user), Store apps, Chocolatey packages, services and running programs, and
# uninstalls them silently. Each one found is a failure, so the popup asks
# for the report to be sent. Also reported: a copy in a user's Downloads or
# on their Desktop (often run without installing, as AnyDesk can be). The
# script can't delete those, as Controlled folder access protects them.
# A service left with no uninstaller is stopped and disabled. An uninstaller
# that waits for a click is stopped after 5 minutes and reported.
# To keep one, add its name to $ApprovedRemoteAccessApps at the top.
function Remove-RemoteAccessApp {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner 'Removing Remote Access Programs' '.'

    # Name = what to look for in program, service, file and package names
    $all = [ordered]@{
        'AnyDesk'       = 'AnyDesk'
        'TeamViewer'    = 'TeamViewer'
        'RustDesk'      = 'RustDesk'
        'UltraViewer'   = 'UltraView(er)?'
        'Splashtop'     = 'Splashtop'
        'Supremo'       = '^Supremo'
        'AeroAdmin'     = 'AeroAdmin'
        'RemotePC'      = 'RemotePC'
        'LogMeIn'       = 'LogMeIn'
        'ScreenConnect' = 'ScreenConnect|ConnectWise Control'
        'Zoho Assist'   = 'Zoho[ -]?Assist|ZohoURS'
        'DWService'     = 'DWAgent|DWService'
        'MeshAgent'     = 'Mesh ?Agent|MeshCentral'
        'TightVNC'      = 'TightVNC'
        'RealVNC'       = 'RealVNC|^VNC[ -]?(Server|Viewer|Connect)'
        'NetSupport'    = 'NetSupport'
    }
    foreach ($a in $ApprovedRemoteAccessApps) {
        if (-not $all.Contains($a)) {
            Write-Host "  [Remote access] '$a' in `$ApprovedRemoteAccessApps isn't one of: $($all.Keys -join ', ')" -ForegroundColor Yellow
        }
    }
    $apps = [ordered]@{}
    foreach ($k in $all.Keys) {
        if ($ApprovedRemoteAccessApps -contains $k) {
            Write-Host "  [Remote access] $k is approved; left alone" -ForegroundColor DarkGray
        } else {
            $apps[$k] = $all[$k]
        }
    }
    if ($apps.Count -eq 0) { return }

    $count = @{ found = 0 }
    function Report([string]$m) { Write-Fail "[Remote access] $m"; $count.found += 1 }
    function Get-Prop($o, [string]$n) { if ($o.PSObject.Properties[$n]) { "$($o.$n)" } else { '' } }

    # Which program a set of names belongs to, or $null
    function Get-RemoteAppName([string[]]$texts) {
        foreach ($name in $apps.Keys) {
            foreach ($t in $texts) { if ($t -and $t -match $apps[$name]) { return $name } }
        }
        $null
    }

    # Running copies, found by process name and the file's product name and
    # description
    function Get-RemoteAppProcess {
        foreach ($p in Get-Process) {
            $path = $null
            try { $path = $p.Path } catch { $path = $null }
            $texts = @($p.ProcessName)
            if ($path) {
                try {
                    $info = [Diagnostics.FileVersionInfo]::GetVersionInfo($path)
                    $texts += @($info.ProductName, $info.FileDescription)
                } catch { $texts += @() }
            }
            $app = Get-RemoteAppName $texts
            if ($app) { [pscustomobject]@{ App = $app; Process = $p; Path = $path } }
        }
    }
    function Stop-RemoteAppProcess([string]$app) {
        foreach ($r in @(Get-RemoteAppProcess | Where-Object { $_.App -eq $app })) {
            Stop-Process -Id $r.Process.Id -Force -ErrorAction SilentlyContinue
        }
    }

    # "C:\x\a.exe" /b, or C:\x\a.exe /b unquoted, as the program and the rest
    function Split-CommandLine([string]$c) {
        $c = $c.Trim()
        if ($c -match '^"([^"]+)"\s*(.*)$') { return $Matches[1], $Matches[2] }
        if ($c -match '^(.+?\.exe)\s*(.*)$') { return $Matches[1], $Matches[2] }
        return $c, ''
    }

    # Silent switches for an UninstallString (QuietUninstallString has them)
    function Add-SilentArgument([string]$app, [string]$exe, [string]$arg, [string]$id) {
        $leaf = Split-Path $exe -Leaf
        # Inno Setup
        if ($id -match '_is1$' -or $leaf -match '^unins\d+\.exe$') { return "$arg /VERYSILENT /SUPPRESSMSGBOXES /NORESTART".Trim() }
        switch ($app) {
            # AnyDesk's own uninstall entry is --uninstall, which opens its
            # uninstall window; --silent --remove removes it with no window
            # (support.anydesk.com, Command-Line Interface)
            'AnyDesk' { return ("$($arg -replace '--(uninstall|silent|remove)\b', '') --silent --remove" -replace '\s+', ' ').Trim() }
            'RustDesk' { if ($arg -notmatch '--uninstall') { $arg += ' --uninstall' }; return $arg.Trim() }
            # -fulluninstall (MeshCentral docs). One agent version wrote
            # -funinstall in its uninstall entry, which doesn't work.
            'MeshAgent' {
                $arg = $arg -replace '(^|\s)-funinstall\b', '$1-fulluninstall'
                if ($arg -notmatch '-fulluninstall') { $arg += ' -fulluninstall' }
                return $arg.Trim()
            }
        }
        # NSIS (TeamViewer and others): uninstall.exe, uninst.exe
        if ($leaf -match 'uninst' -and $arg -notmatch '(^|\s)/S(\s|$)') { return "$arg /S".Trim() }
        $arg
    }

    # Programs and Features entries under one Uninstall key
    function Get-RemoteAppEntry([string]$root) {
        foreach ($k in @(Get-ChildItem -LiteralPath $root -ErrorAction SilentlyContinue)) {
            $v = Get-ItemProperty -LiteralPath $k.PSPath -ErrorAction SilentlyContinue
            if (-not $v) { continue }
            $app = Get-RemoteAppName @(Get-Prop $v 'DisplayName')
            if ($app) { [pscustomobject]@{ App = $app; Key = $k.PSPath; Id = $k.PSChildName; Values = $v } }
        }
    }

    function Invoke-RemoteAppUninstall($e, [string]$where) {
        $v = $e.Values
        $what = "$(Get-Prop $v 'DisplayName') $(Get-Prop $v 'DisplayVersion')".Trim()
        $u = Get-Prop $v 'UninstallString'
        $q = Get-Prop $v 'QuietUninstallString'
        $guid = $null
        if ($e.Id -match '^\{[0-9A-Fa-f-]{36}\}$') { $guid = $e.Id }
        elseif ($u -match '\{[0-9A-Fa-f-]{36}\}') { $guid = $Matches[0] }
        if ($guid -and ($u -match 'msiexec' -or (Get-Prop $v 'WindowsInstaller') -eq '1')) {
            $exe = Join-Path $env:SystemRoot 'System32\msiexec.exe'
            $arg = "/x $guid /qn /norestart"
        } elseif ($q) {
            $exe, $arg = Split-CommandLine $q
        } elseif ($u) {
            $exe, $arg = Split-CommandLine $u
            $arg = Add-SilentArgument $e.App $exe $arg $e.Id
        } else {
            Report "$what is installed $where, with no uninstaller; remove it in Settings > Apps"
            return
        }
        $exe = [Environment]::ExpandEnvironmentVariables($exe)
        if (-not (Test-Path -LiteralPath $exe)) {
            $loc = Get-Prop $v 'InstallLocation'
            if (-not $loc -or -not (Test-Path -LiteralPath $loc)) {
                # The program is gone; only its Programs and Features entry is left
                Remove-Item -LiteralPath $e.Key -Recurse -Force
                Write-Host "  [Remote access] $what ($where): only a left-over entry in Programs and Features; removed it" -ForegroundColor Yellow
                return
            }
            Report "$what is installed $where, but its uninstaller $exe is missing; remove it in Settings > Apps"
            return
        }
        # Some uninstallers won't run while the program is
        Stop-RemoteAppProcess $e.App
        Write-Host "  [Remote access] Uninstalling $what ($where): $exe $arg" -ForegroundColor Cyan
        $splat = @{ FilePath = $exe; PassThru = $true }
        if ($arg) { $splat.ArgumentList = $arg }
        try {
            $p = Start-Process @splat
            $null = $p.Handle   # keeps the exit code readable after it exits
        } catch {
            Report "$what is installed $where; couldn't start its uninstaller: $($_.Exception.Message)"
            return
        }
        if (-not $p.WaitForExit(300000)) {
            Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
            Report "$what is installed $where; its uninstaller was still running after 5 minutes (probably waiting for a click), so it was stopped. Remove it in Settings > Apps"
            return
        }
        # Some uninstallers hand over to a copy of themselves and return at once
        for ($i = 0; $i -lt 30 -and (Test-Path -LiteralPath $e.Key); $i++) { Start-Sleep -Seconds 2 }
        if (Test-Path -LiteralPath $e.Key) {
            Report "$what is installed $where; its uninstaller (exit $($p.ExitCode)) didn't remove it. Remove it in Settings > Apps"
        } else {
            Report "$what was installed $where; uninstalled"
        }
        if ($p.ExitCode -in 3010, 1641) { Add-RestartReason "Uninstalling $what finishes at the next restart" }
    }

    # Chocolatey first, or "choco upgrade all" (patchchoco) would put it back
    $chocoRoot = if ($env:ChocolateyInstall) { $env:ChocolateyInstall } else { Join-Path $env:ProgramData 'chocolatey' }
    $lib = Join-Path $chocoRoot 'lib'
    if ((Test-Path -LiteralPath $lib) -and (Get-Command choco -ErrorAction SilentlyContinue)) {
        foreach ($d in @(Get-ChildItem -LiteralPath $lib -Directory)) {
            $app = Get-RemoteAppName @($d.Name)
            # A dependency already removed with the package before it
            if (-not $app -or -not (Test-Path -LiteralPath $d.FullName)) { continue }
            Stop-RemoteAppProcess $app
            Invoke-Native choco 'uninstall', $d.Name, '-y'
            if ($LASTEXITCODE -eq 0) {
                Report "$app was installed with Chocolatey (package $($d.Name)); uninstalled"
            } else {
                Report "$app was installed with Chocolatey (package $($d.Name)); choco uninstall exited $LASTEXITCODE"
            }
        }
    }

    # Installed for everyone
    foreach ($root in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall') {
        foreach ($e in @(Get-RemoteAppEntry $root)) { Invoke-RemoteAppUninstall $e 'for everyone' }
    }
    # Installed for one user (ScreenConnect and Zoho Assist can be). Uninstalled
    # while their registry is loaded; one for another user may need removing
    # while signed in as them.
    Invoke-InEachUserHive {
        param($root, $label)
        foreach ($e in @(Get-RemoteAppEntry "$root\Software\Microsoft\Windows\CurrentVersion\Uninstall")) {
            Invoke-RemoteAppUninstall $e "for $label"
        }
    }

    # Store apps
    $seenPkg = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $packages = @()
    try { $packages = @(Get-AppxPackage -AllUsers -ErrorAction Stop) } catch { $packages = @() }
    foreach ($pkg in $packages) {
        $app = Get-RemoteAppName @($pkg.Name)
        if (-not $app -or -not $seenPkg.Add($pkg.PackageFullName)) { continue }
        Stop-RemoteAppProcess $app
        try {
            Remove-AppxPackage -Package $pkg.PackageFullName -AllUsers -ErrorAction Stop
            Report "$app was installed from the Microsoft Store ($($pkg.Name)); removed"
        } catch {
            Report "$app is installed from the Microsoft Store ($($pkg.Name)); couldn't remove it: $($_.Exception.Message)"
        }
    }

    # Services still there: installed without an uninstaller, or one that
    # failed. Stopped and disabled, so it can't let anyone in.
    foreach ($s in @(Get-CimInstance Win32_Service)) {
        $app = Get-RemoteAppName @($s.Name, $s.DisplayName, $s.PathName)
        if (-not $app) { continue }
        Stop-Service -Name $s.Name -Force -ErrorAction SilentlyContinue
        try {
            Set-Service -Name $s.Name -StartupType Disabled -ErrorAction Stop
            Report "$app service '$($s.DisplayName)' ($($s.PathName)) is still installed; stopped and disabled it. Delete its folder"
        } catch {
            Report "$app service '$($s.DisplayName)' ($($s.PathName)) is still installed and couldn't be disabled: $($_.Exception.Message)"
        }
    }

    # Still running: a copy run without installing
    $reported = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($r in @(Get-RemoteAppProcess)) {
        Stop-Process -Id $r.Process.Id -Force -ErrorAction SilentlyContinue
        $where = if ($r.Path) { $r.Path } else { "process $($r.Process.ProcessName)" }
        if ($reported.Add($where)) { Report "$($r.App) was running from $where; stopped it. Delete the file" }
    }

    # Copies in each user's Downloads and on their Desktop (OneDrive's too),
    # a folder down
    $profiles = @(Get-ChildItem 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList' |
        Where-Object { $_.PSChildName -match '^S-1-(5-21|12-1)-' } |
        ForEach-Object { Get-Prop (Get-ItemProperty -LiteralPath $_.PSPath) 'ProfileImagePath' } |
        Where-Object { $_ -and (Test-Path -LiteralPath $_) })
    foreach ($profileDir in $profiles) {
        $dirs = @((Join-Path $profileDir 'Downloads'), (Join-Path $profileDir 'Desktop')) +
            @(Get-ChildItem -LiteralPath $profileDir -Directory -Filter 'OneDrive*' -ErrorAction SilentlyContinue |
                ForEach-Object { Join-Path $_.FullName 'Desktop' })
        foreach ($d in $dirs) {
            if (-not (Test-Path -LiteralPath $d)) { continue }
            foreach ($f in @(Get-ChildItem -LiteralPath $d -File -Recurse -Depth 1 -Include '*.exe', '*.msi' -ErrorAction SilentlyContinue)) {
                $texts = @($f.Name)
                if ($f.Extension -eq '.exe') {
                    try { $texts += @($f.VersionInfo.ProductName, $f.VersionInfo.FileDescription) } catch { $texts += @() }
                }
                $app = Get-RemoteAppName $texts
                if ($app -and $reported.Add($f.FullName)) {
                    Report "$app installer or copy: $($f.FullName). Delete it (Controlled folder access stops the script deleting it)"
                }
            }
        }
    }

    if ($count.found -eq 0) {
        Write-Host "  [Remote access] None found: $($apps.Keys -join ', ')" -ForegroundColor Green
    } else {
        $script:Notes.Add('A remote access program was found (see the failures). If nobody using this PC put it there, a scammer may have had control of it: from another device, change the passwords for email and banking, and call the bank')
    }
}

# The SMB1Protocol Windows feature, not the Computer Browser service (that one
# is in cis-services). -NoRestart: this script never restarts the PC. A removal
# that is waiting on a restart keeps saying so until the PC is restarted.
function Remove-SmbV1 {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner 'Removing SMBv1' '.'

    try {
        $feature = Get-WindowsOptionalFeature -Online -FeatureName 'SMB1Protocol' -ErrorAction Stop
    } catch {
        Write-Fail "[SMB1] Couldn't check the SMB1Protocol feature: $($_.Exception.Message)"
        return
    }
    $state = "$($feature.State)"
    if ($state -eq 'Disabled') {
        Write-Host '  [SMB1] SMB1Protocol is not enabled' -ForegroundColor Green
        return
    }
    if ($state -eq 'DisablePending') {
        Write-Host '  [SMB1] SMB1Protocol removal finishes at the next restart' -ForegroundColor Yellow
        Add-RestartReason 'Removing SMBv1 finishes at the next restart'
        return
    }
    try {
        $result = Disable-WindowsOptionalFeature -Online -FeatureName 'SMB1Protocol' -NoRestart -ErrorAction Stop
    } catch {
        Write-Fail "[SMB1] Couldn't turn off SMB1Protocol (${state}): $($_.Exception.Message)"
        return
    }
    if ($result.RestartNeeded) {
        Add-RestartReason 'Removing SMBv1 finishes at the next restart'
    }
    $pending = if ($result.RestartNeeded) { ' It finishes at the next restart.' } else { '' }
    $msg = "[SMB1] SMB1Protocol was $state and has been turned off.$pending"
    Write-Host "  $msg" -ForegroundColor Yellow
    $script:Notes.Add($msg)
}

# A profile that is off makes every firewall rule, including the LOLBin rules
# in the next step, do nothing. Turn it back on and note it. A failure is a
# profile that stays off. Runs before lnkprotect.
function Enable-FirewallProfile {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner 'Checking Windows Firewall' '.'

    try {
        $profiles = @(Get-NetFirewallProfile -ErrorAction Stop)
    } catch {
        Write-Fail "[Firewall] Couldn't read the firewall profiles: $($_.Exception.Message)"
        return
    }
    $off = @($profiles | Where-Object { -not $_.Enabled })
    if ($off.Count -eq 0) {
        Write-Host "  [Firewall] On for $(($profiles.Name) -join ', ')" -ForegroundColor Green
        return
    }
    foreach ($p in $off) {
        try {
            Set-NetFirewallProfile -Name $p.Name -Enabled True -ErrorAction Stop
            $msg = "[Firewall] The $($p.Name) profile was off; turned it back on"
            Write-Host "  $msg" -ForegroundColor Yellow
            $script:Notes.Add($msg)
        } catch {
            Write-Fail "[Firewall] The $($p.Name) profile is off and couldn't be turned on: $($_.Exception.Message)"
        }
    }
}

# AutoPlay runs whatever a USB stick or a CD offers. Off for the whole PC
# (NoDriveTypeAutoRun = 0xFF is every drive type, NoAutorun stops the old
# dialog) and for each user (DisableAutoplay). A change is noted; the values
# are in the registry undo file. A failure is an account that could not be set.
function Disable-AutoPlay {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner 'Turning Off AutoPlay' '.'

    $turnedOff = [System.Collections.Generic.List[string]]::new()
    $policy = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer'
    $drive = Get-RegistryValueState -Path $policy -Name 'NoDriveTypeAutoRun'
    $autorun = Get-RegistryValueState -Path $policy -Name 'NoAutorun'
    $driveOff = ($null -ne $drive -and $drive.Kind -eq 'DWord' -and [int]$drive.Data -eq 255)
    $autorunOff = ($null -ne $autorun -and $autorun.Kind -eq 'DWord' -and [int]$autorun.Data -eq 1)
    if (-not $driveOff -or -not $autorunOff) { $turnedOff.Add('this PC') }
    Set-TrackedValue -Path $policy -Name 'NoDriveTypeAutoRun' -Value 0xFF
    Set-TrackedValue -Path $policy -Name 'NoAutorun' -Value 1

    # $turnedOff is this function's list; the scriptblock below adds to it
    Invoke-InEachUserHive {
        param($root, $label)
        try {
            $key = "$root\Software\Microsoft\Windows\CurrentVersion\Explorer\AutoplayHandlers"
            $now = Get-RegistryValueState -Path $key -Name 'DisableAutoplay'
            $off = ($null -ne $now -and $now.Kind -eq 'DWord' -and [int]$now.Data -eq 1)
            if (-not $off) { $turnedOff.Add($label) }
            Set-TrackedValue -Path $key -Name 'DisableAutoplay' -Value 1
        } catch {
            Write-Fail "[AutoPlay] ${label}: couldn't turn AutoPlay off: $($_.Exception.Message)"
        }
    }
    if ($turnedOff.Count -gt 0) {
        $msg = "[AutoPlay] Was on for $($turnedOff -join ', '); turned off"
        Write-Host "  $msg" -ForegroundColor Yellow
        $script:Notes.Add($msg)
    } else {
        Write-Host '  [AutoPlay] Already off' -ForegroundColor Green
    }
}

# A trailing slash is ignored, except on a drive root (C:\) or a UNC share
# root (\\server\share\). Comparison is case-insensitive.
function ConvertTo-NormalizedDefenderPath {
    param([string]$Value)
    $p = "$Value".Trim()
    if (-not $p) { return '' }
    if ($p -match '^[A-Za-z]:\\$') { return $p.ToLowerInvariant() }
    if ($p -match '^\\\\[^\\]+\\[^\\]+\\$') { return $p.ToLowerInvariant() }
    return $p.TrimEnd('\', '/').ToLowerInvariant()
}

function ConvertTo-NormalizedDefenderItem {
    param(
        [string]$Value,
        [ValidateSet('path', 'extension')][string]$Kind
    )
    if ($Kind -eq 'extension') {
        return "$Value".Trim().ToLowerInvariant().TrimStart('.')
    }
    $p = "$Value".Trim()
    if ($p -match '[\\/]') { return (ConvertTo-NormalizedDefenderPath $p) }
    return $p.ToLowerInvariant()
}

# $null stays an empty list. A single value must not be wrapped before that
# test: @($null) is a one-element list in Windows PowerShell 5.1.
function Get-DefenderPreferenceList {
    param(
        $Preference,
        [Parameter(Mandatory)][string]$Name
    )
    $prop = $Preference.PSObject.Properties[$Name]
    if (-not $prop -or $null -eq $prop.Value) { return @() }
    return @($prop.Value)
}

# Add the approved exclusions Defender doesn't have, and remove any exclusion
# it has that the lists at the top don't name. A failure is one that could
# not be added or removed (Tamper protection, or a policy, is the usual
# reason). Controlled folder access apps are added by Set-DefenderSetting,
# so they're only removed here.
function Test-DefenderExclusion {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner 'Checking Defender Exclusions' '.'

    try {
        $pref = Get-MpPreference -ErrorAction Stop
    } catch {
        Write-Fail "[Defender] Couldn't read exclusions: $($_.Exception.Message)"
        return
    }
    $checks = @(
        @{ Label = 'path'; Property = 'ExclusionPath'; Approved = @($ApprovedDefenderExclusions.Path); Kind = 'path'; Add = $true }
        @{ Label = 'process'; Property = 'ExclusionProcess'; Approved = @($ApprovedDefenderExclusions.Process); Kind = 'path'; Add = $true }
        @{ Label = 'extension'; Property = 'ExclusionExtension'; Approved = @($ApprovedDefenderExclusions.Extension); Kind = 'extension'; Add = $true }
        @{ Label = 'ASR-only exclusion'; Property = 'AttackSurfaceReductionOnlyExclusions'; Approved = @($ApprovedDefenderExclusions.AttackSurfaceReduction); Kind = 'path'; Add = $true }
        @{ Label = 'Controlled folder access app'; Property = 'ControlledFolderAccessAllowedApplications'; Approved = @($ControlledFolderAllowedApps); Kind = 'path'; Add = $false }
    )
    $added = 0
    $addFailed = @{}
    $removed = 0
    $stuck = 0

    # Add what's missing. The parameter names match the preference property names.
    foreach ($check in $checks) {
        if (-not $check.Add) { continue }
        $have = @(Get-DefenderPreferenceList -Preference $pref -Name $check.Property | ForEach-Object {
            ConvertTo-NormalizedDefenderItem -Value "$_" -Kind $check.Kind
        })
        foreach ($item in @($check.Approved)) {
            $text = "$item".Trim()
            if (-not $text) { continue }
            if ($have -contains (ConvertTo-NormalizedDefenderItem -Value $text -Kind $check.Kind)) { continue }
            try {
                $splat = @{ $check.Property = $text }
                Add-MpPreference @splat -ErrorAction Stop
                $added += 1
                Write-Host "  [Defender] Added $($check.Label) exclusion: $text" -ForegroundColor Green
            } catch {
                Write-Fail "[Defender] Couldn't add $($check.Label) exclusion ${text}: $($_.Exception.Message)"
                $addFailed["$($check.Property)|$text"] = $true
            }
        }
    }
    if ($added) {
        try {
            $pref = Get-MpPreference -ErrorAction Stop
        } catch {
            Write-Fail "[Defender] Couldn't re-read exclusions: $($_.Exception.Message)"
            return
        }
    }

    foreach ($check in $checks) {
        $approved = @($check.Approved | ForEach-Object {
            ConvertTo-NormalizedDefenderItem -Value "$_" -Kind $check.Kind
        } | Where-Object { $_ })
        foreach ($raw in @(Get-DefenderPreferenceList -Preference $pref -Name $check.Property)) {
            if ($null -eq $raw) { continue }
            $text = "$raw".Trim()
            if (-not $text) { continue }
            $norm = ConvertTo-NormalizedDefenderItem -Value $text -Kind $check.Kind
            if ($approved -contains $norm) { continue }
            try {
                # The parameter name matches the preference property name.
                $splat = @{ $check.Property = $text }
                Remove-MpPreference @splat -ErrorAction Stop
                $removed += 1
                $msg = "[Defender] Removed unapproved $($check.Label): $text"
                Write-Host "  $msg" -ForegroundColor Yellow
                $script:Notes.Add($msg)
            } catch {
                Write-Fail "[Defender] Unapproved $($check.Label) $text couldn't be removed: $($_.Exception.Message)"
            }
        }
    }
    try {
        $left = Get-MpPreference -ErrorAction Stop
    } catch {
        Write-Fail "[Defender] Couldn't re-read exclusions: $($_.Exception.Message)"
        return
    }
    foreach ($check in $checks) {
        $approved = @($check.Approved | ForEach-Object {
            ConvertTo-NormalizedDefenderItem -Value "$_" -Kind $check.Kind
        } | Where-Object { $_ })
        $have = @()
        foreach ($raw in @(Get-DefenderPreferenceList -Preference $left -Name $check.Property)) {
            if ($null -eq $raw) { continue }
            $text = "$raw".Trim()
            if (-not $text) { continue }
            $norm = ConvertTo-NormalizedDefenderItem -Value $text -Kind $check.Kind
            $have += $norm
            if ($approved -notcontains $norm) {
                $stuck += 1
                Write-Fail "[Defender] Unapproved $($check.Label) is still set: $text"
            }
        }
        if (-not $check.Add) { continue }
        foreach ($item in @($check.Approved)) {
            $text = "$item".Trim()
            if (-not $text) { continue }
            if ($have -notcontains (ConvertTo-NormalizedDefenderItem -Value $text -Kind $check.Kind)) {
                $stuck += 1
                # Already reported when adding it failed
                if ($addFailed["$($check.Property)|$text"]) { continue }
                Write-Fail "[Defender] Approved $($check.Label) exclusion didn't stick: $text"
            }
        }
    }
    if ($stuck -eq 0) {
        if ($added -eq 0 -and $removed -eq 0) {
            Write-Host '  [Defender] Exclusions match the approved lists' -ForegroundColor Green
        } else {
            Write-Host "  [Defender] Exclusions now match the approved lists ($added added, $removed removed)" -ForegroundColor Green
        }
    }
}

# Turn Remote Desktop, Remote Assistance, and WinRM off. A value that is
# already off is left alone. A policy value is changed only when that policy
# value exists and allows the feature; a missing policy is not created.
# Running this over Remote Desktop disconnects that session.
function Test-RemoteAccess {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner 'Checking Remote Access' '.'

    # $Bad is the value that means the feature is on. $Want is the off value.
    $setOff = {
        param($Path, $Name, [int]$Want, [int]$Bad, [string]$What)
        $state = Get-RegistryValueState -Path $Path -Name $Name
        $now = if ($state -and $state.Kind -eq 'DWord') { [int]$state.Data } else { $null }
        if ($null -eq $now -or $now -ne $Bad) {
            Write-Host "  [Remote access] $What is off" -ForegroundColor Green
            return
        }
        Set-TrackedValue -Path $Path -Name $Name -Value $Want
        $after = Get-RegistryValueState -Path $Path -Name $Name
        if ($after -and $after.Kind -eq 'DWord' -and [int]$after.Data -eq $Want) {
            $msg = "[Remote access] $What was on; turned off"
            Write-Host "  $msg" -ForegroundColor Yellow
            $script:Notes.Add($msg)
        } else {
            Write-Fail "[Remote access] $What is on and turning it off didn't stick"
        }
    }

    & $setOff 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server' 'fDenyTSConnections' 1 0 'Remote Desktop'
    $policy = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services'
    if (Get-RegistryValueState -Path $policy -Name 'fDenyTSConnections') {
        & $setOff $policy 'fDenyTSConnections' 1 0 'Remote Desktop policy'
    }
    & $setOff 'HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance' 'fAllowToGetHelp' 0 1 'Remote Assistance'
    if (Get-RegistryValueState -Path $policy -Name 'fAllowToGetHelp') {
        & $setOff $policy 'fAllowToGetHelp' 0 1 'Remote Assistance policy'
    }

    $winrm = Get-Service -Name 'WinRM' -ErrorAction SilentlyContinue
    $winrmRunning = $winrm -and "$($winrm.Status)" -eq 'Running'
    $listeners = @()
    $listenersKnown = $false
    try {
        $listeners = @(Get-ChildItem 'WSMan:\localhost\Listener' -ErrorAction Stop)
        $listenersKnown = $true
    } catch {
        $listenersKnown = $false
    }
    if (-not $winrmRunning -and -not ($listenersKnown -and $listeners.Count -gt 0)) {
        Write-Host '  [Remote access] WinRM is not running and no listener was found' -ForegroundColor Green
        return
    }

    # Listeners can only be deleted while the service can answer. Do that
    # before the service is stopped.
    if ($listenersKnown) {
        foreach ($listener in $listeners) {
            try {
                Remove-Item -LiteralPath $listener.PSPath -Recurse -Force -ErrorAction Stop
            } catch {
                Write-Fail "[Remote access] Couldn't remove a WinRM listener: $($_.Exception.Message)"
            }
        }
    }
    try { Disable-PSRemoting -Force -WarningAction SilentlyContinue -ErrorAction SilentlyContinue | Out-Null } catch { }
    Disable-ServiceIfExists -Name 'WinRM' -Description 'Windows Remote Management'

    $after = Get-Service -Name 'WinRM' -ErrorAction SilentlyContinue
    $left = @()
    $leftKnown = $false
    try {
        $left = @(Get-ChildItem 'WSMan:\localhost\Listener' -ErrorAction Stop)
        $leftKnown = $true
    } catch {
        $leftKnown = $false
    }
    $stillRunning = $after -and "$($after.Status)" -eq 'Running'
    # A stopped service with no way to list listeners has nothing accepting
    # connections. A listener that is still there is a failure.
    if ($stillRunning -or ($leftKnown -and $left.Count -gt 0)) {
        $why = @()
        if ($stillRunning) { $why += 'the service is still running' }
        if ($leftKnown -and $left.Count -gt 0) { $why += "$($left.Count) listener(s) are still configured" }
        Write-Fail "[Remote access] WinRM could not be turned off: $($why -join ', ')"
    } else {
        $msg = '[Remote access] WinRM was on; the service is disabled and its listeners are removed'
        Write-Host "  $msg" -ForegroundColor Yellow
        $script:Notes.Add($msg)
    }
}

# UAC on, the prompt on the secure desktop, and an administrator prompt when
# one was missing. ConsentPromptBehaviorAdmin = 0 (elevate with no prompt) is
# put back to 5, the Windows default. Any other prompt style is left as it is.
# Turning UAC on finishes at the next restart.
function Test-UacSetting {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner 'Checking User Account Control' '.'

    $key = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
    $read = {
        param([string]$Name)
        $state = Get-RegistryValueState -Path $key -Name $Name
        if ($state -and $state.Kind -eq 'DWord') { return [int]$state.Data }
        return $null
    }
    $repair = {
        param([string]$Name, [int]$Value, [string]$What, [switch]$NeedsRestart)
        Set-TrackedValue -Path $key -Name $Name -Value $Value
        $after = & $read $Name
        if ($after -ne $Value) {
            $shown = if ($null -eq $after) { 'missing' } else { "$after" }
            Write-Fail "[UAC] $What didn't stick ($Name is $shown)"
            return
        }
        $msg = "[UAC] $What ($Name = $Value)"
        Write-Host "  $msg" -ForegroundColor Yellow
        $script:Notes.Add($msg)
        if ($NeedsRestart) {
            Add-RestartReason 'User Account Control was turned on and finishes at the next restart'
        }
    }

    $bad = $false
    $lua = & $read 'EnableLUA'
    if ($null -eq $lua -or $lua -ne 1) {
        $bad = $true
        & $repair 'EnableLUA' 1 'User Account Control was off; turned on' -NeedsRestart
    }
    $desktop = & $read 'PromptOnSecureDesktop'
    if ($null -eq $desktop -or $desktop -ne 1) {
        $bad = $true
        & $repair 'PromptOnSecureDesktop' 1 'The secure desktop prompt was off; turned on'
    }
    $consent = & $read 'ConsentPromptBehaviorAdmin'
    if ($consent -eq 0) {
        $bad = $true
        & $repair 'ConsentPromptBehaviorAdmin' 5 'An administrator could elevate with no prompt; the Windows default prompt is restored'
    }
    if (-not $bad) {
        Write-Host '  [UAC] On, with a prompt on the secure desktop' -ForegroundColor Green
    }
}

# The recovery passwords currently on the volume, in an admin-only file.
# Returns the path, or $null when the volume has no recovery password.
# The password is not written to the transcript or the report.
function Save-BitLockerRecoveryKey {
    param([Parameter(Mandatory)]$Volume)
    $passwords = @($Volume.KeyProtector | Where-Object {
        "$($_.KeyProtectorType)" -eq 'RecoveryPassword' -and $_.RecoveryPassword
    })
    if ($passwords.Count -eq 0) { return $null }
    New-Item -ItemType Directory -Path $LogDir -Force | Out-Null
    $file = Join-Path $LogDir "bitlocker-recovery-$($env:COMPUTERNAME).txt"
    $lines = [System.Collections.Generic.List[string]]::new()
    $lines.Add("BitLocker recovery key for $env:COMPUTERNAME")
    $lines.Add("Drive: $($Volume.MountPoint)")
    $lines.Add("Saved: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
    $lines.Add('')
    $lines.Add('Keep a copy of this file somewhere that is not this PC.')
    $lines.Add('Windows can ask for a key below after a firmware or startup change.')
    $lines.Add('A restart that asks for the key cannot read this file, because the drive is locked.')
    $lines.Add('')
    foreach ($p in $passwords) {
        $lines.Add("Key protector ID: $($p.KeyProtectorId)")
        $lines.Add("Recovery password: $($p.RecoveryPassword)")
        $lines.Add('')
    }
    Set-Content -LiteralPath $file -Value $lines -Encoding UTF8
    $acl = New-Object System.Security.AccessControl.FileSecurity
    $acl.SetAccessRuleProtection($true, $false)
    foreach ($sid in 'S-1-5-32-544', 'S-1-5-18') {
        $acl.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule(
            (New-Object System.Security.Principal.SecurityIdentifier $sid),
            [System.Security.AccessControl.FileSystemRights]::FullControl,
            [System.Security.AccessControl.InheritanceFlags]::None,
            [System.Security.AccessControl.PropagationFlags]::None,
            [System.Security.AccessControl.AccessControlType]::Allow)))
    }
    Set-Acl -LiteralPath $file -AclObject $acl
    $file
}

# Protect the system drive with BitLocker. Resume-BitLocker turns a suspension
# back on immediately; it does not need a restart. A suspension made for a
# Data Execution Prevention boot change is left in place until Windows is
# running that change, because resuming first makes the next restart ask for
# the recovery key. A new recovery password is saved under $LogDir.
function Test-DriveEncryption {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner 'Checking Device Encryption' '.'

    if (-not (Get-Command Get-BitLockerVolume -ErrorAction SilentlyContinue)) {
        Write-Fail "[BitLocker] The BitLocker tools aren't available, so $($env:SystemDrive) wasn't encrypted"
        return
    }
    $drive = $env:SystemDrive
    try {
        $vol = Get-BitLockerVolume -MountPoint $drive -ErrorAction Stop
    } catch {
        Write-Fail "[BitLocker] Couldn't read ${drive}: $($_.Exception.Message)"
        return
    }

    # Write the key file when one was just created, or when the file is missing.
    # The password stays out of the report; the report only gets the path.
    $remember = {
        param($Volume, [switch]$Created)
        $file = Join-Path $LogDir "bitlocker-recovery-$($env:COMPUTERNAME).txt"
        if (-not $Created -and (Test-Path -LiteralPath $file)) { return $true }
        $saved = Save-BitLockerRecoveryKey -Volume $Volume
        if (-not $saved) {
            Write-Fail "[BitLocker] $drive has no recovery password to save. Run: manage-bde -protectors -get $drive"
            return $false
        }
        $msg = if ($Created) {
            "[BitLocker] A recovery key for $drive was created: $saved. Keep a copy somewhere that is not this PC"
        } else {
            "[BitLocker] The recovery key file for $drive was missing; wrote it again: $saved"
        }
        Write-Host "  $msg" -ForegroundColor Yellow
        $script:Notes.Add($msg)
        $true
    }
    $hasRecovery = {
        param($Volume)
        @($Volume.KeyProtector | Where-Object {
            "$($_.KeyProtectorType)" -eq 'RecoveryPassword' -and $_.RecoveryPassword
        }).Count -gt 0
    }

    $status = "$($vol.VolumeStatus)"
    $prot = "$($vol.ProtectionStatus)"
    if ($prot -eq 'On' -and $status -in 'FullyEncrypted', 'EncryptionInProgress') {
        $words = if ($status -eq 'EncryptionInProgress') { 'encryption in progress' } else { 'protected' }
        Write-Host "  [BitLocker] $drive is $words" -ForegroundColor Green
        if (-not (& $hasRecovery $vol)) {
            try {
                Add-BitLockerKeyProtector -MountPoint $drive -RecoveryPasswordProtector -ErrorAction Stop | Out-Null
                & $remember (Get-BitLockerVolume -MountPoint $drive) -Created
            } catch {
                Write-Fail "[BitLocker] $drive is protected but has no recovery password, and one couldn't be added: $($_.Exception.Message)"
            }
        } else {
            & $remember $vol
        }
        return
    }
    if ($status -eq 'DecryptionInProgress') {
        Write-Fail "[BitLocker] $drive is being decrypted, so encryption wasn't turned on over that"
        return
    }
    if ($prot -eq 'Off' -and $status -in 'FullyEncrypted', 'EncryptionInProgress') {
        if ($script:DepChangePending) {
            $msg = "[BitLocker] $drive protection stays suspended until the next restart, so the Data Execution Prevention change doesn't ask for the recovery key. Resume-BitLocker turns it back on without a restart once that change is running"
            Write-Host "  $msg" -ForegroundColor Yellow
            $script:Notes.Add($msg)
            & $remember $vol
            return
        }
        try {
            Resume-BitLocker -MountPoint $drive -ErrorAction Stop | Out-Null
            $msg = "[BitLocker] $drive protection was suspended; turned it back on. No restart was needed"
            Write-Host "  $msg" -ForegroundColor Yellow
            $script:Notes.Add($msg)
            & $remember (Get-BitLockerVolume -MountPoint $drive)
        } catch {
            Write-Fail "[BitLocker] $drive protection is suspended and couldn't be turned back on: $($_.Exception.Message)"
        }
        return
    }

    try {
        $tpm = Get-Tpm -ErrorAction Stop
        if (-not $tpm.TpmPresent -or -not $tpm.TpmReady) {
            Write-Fail "[BitLocker] $drive is not protected, and the TPM isn't ready, so encryption wasn't turned on"
            return
        }
    } catch {
        Write-Fail "[BitLocker] $drive is not protected, and the TPM couldn't be checked ($($_.Exception.Message)), so encryption wasn't turned on"
        return
    }
    try {
        Enable-BitLocker -MountPoint $drive -EncryptionMethod XtsAes256 -UsedSpaceOnly `
            -TpmProtector -RecoveryPasswordProtector -SkipHardwareTest -ErrorAction Stop | Out-Null
    } catch {
        Write-Fail "[BitLocker] Couldn't turn encryption on for ${drive}: $($_.Exception.Message)"
        return
    }
    try {
        $enabled = Get-BitLockerVolume -MountPoint $drive -ErrorAction Stop
    } catch {
        Write-Fail "[BitLocker] Encryption was started on $drive, but the drive couldn't be read back: $($_.Exception.Message)"
        return
    }
    & $remember $enabled -Created
    if (-not $script:DepChangePending) {
        Write-Host "  [BitLocker] $drive encryption is on" -ForegroundColor Green
        return
    }
    try {
        Suspend-BitLocker -MountPoint $drive -RebootCount 1 -ErrorAction Stop | Out-Null
        $msg = "[BitLocker] $drive encryption is on, and protection is suspended for one restart so the Data Execution Prevention change doesn't ask for the recovery key"
        Write-Host "  $msg" -ForegroundColor Yellow
        $script:Notes.Add($msg)
    } catch {
        Write-Fail "[BitLocker] Encryption is on, but protection couldn't be suspended for the Data Execution Prevention restart. That restart may ask for the recovery key, which is in the log folder. Copy it off this PC before restarting: $($_.Exception.Message)"
    }
}

# HealthStatus only. Unknown is an empty card reader or a disk Windows
# couldn't ask; that is not a failed disk. This is separate from chkdsk.
function Test-DiskHealth {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner 'Checking Disk Health' '.'

    try {
        $disks = @(Get-PhysicalDisk -ErrorAction Stop)
    } catch {
        Write-Fail "[Disk] Couldn't check disk health: $($_.Exception.Message)"
        return
    }
    if ($disks.Count -eq 0) {
        Write-Fail "[Disk] Get-PhysicalDisk returned no disks, so disk health couldn't be checked"
        return
    }
    $bad = @($disks | Where-Object { "$($_.HealthStatus)" -in 'Unhealthy', 'Warning' })
    foreach ($d in $bad) {
        $name = if ("$($d.FriendlyName)".Trim()) { "$($d.FriendlyName)".Trim() } else { "$($d.DeviceId)" }
        Write-Fail "[Disk] $name is $($d.HealthStatus)"
    }
    if ($bad.Count -eq 0) {
        Write-Host "  [Disk] $($disks.Count) disk(s): health is fine. A status of Unknown, such as an empty card reader, is left alone" -ForegroundColor Green
    }
}

# "PC check report-<date>.txt" in the log folder, one per run, opened in
# Notepad at the end: the one file the person using the PC is asked to send
# when there are problems. The run's result, then the Protection history.
# Not on the Desktop: Controlled folder access protects it (Section 10) and
# blocks PowerShell writing there, and allowing PowerShell would let
# ransomware written in PowerShell through too.
function Save-RunStatus {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    $lines = [System.Collections.Generic.List[string]]::new()
    $lines.Add("PC check report for $env:COMPUTERNAME (win11.restrict.and.scan)")
    $lines.Add((Get-Date -Format 'yyyy-MM-dd HH:mm'))
    $lines.Add('')
    if ($script:Failures.Count -gt 0) {
        $lines.Add("Needs attention: $($script:Failures.Count) problem(s). Please send this file to $(Get-HelperName).")
    } elseif ($script:RestartReasons.Count -gt 0) {
        $lines.Add('All clear, but a restart is needed (see below)')
    } else {
        $lines.Add('All clear')
    }
    if ($script:Failures.Count -gt 0) {
        $lines.Add('')
        foreach ($f in $script:Failures) { $lines.Add("FAIL: $f") }
    }
    if ($script:Notes.Count -gt 0) {
        $lines.Add('')
        foreach ($n in $script:Notes) { $lines.Add("NOTE: $n") }
    }
    if ($script:RestartReasons.Count -gt 0) {
        $lines.Add('')
        $lines.Add('A restart is needed:')
        foreach ($r in $script:RestartReasons) { $lines.Add("- $r") }
    }
    $lines.Add('')
    $lines.Add("Log: $transcript")
    if ($script:SoftwareList) { $lines.Add("Installed software (for OpenCVE): $script:SoftwareList") }
    if ($script:ProgramList) { $lines.Add("Installed programs (names): $script:ProgramList") }
    if ($script:HistoryFile -and (Test-Path -LiteralPath $script:HistoryFile)) {
        $lines.Add('')
        $lines.Add('=' * 72)
        foreach ($l in Get-Content -LiteralPath $script:HistoryFile) { $lines.Add($l) }
    }

    $path = Join-Path $LogDir "PC check report-$runStamp.txt"
    try {
        Set-Content -LiteralPath $path -Value $lines -Encoding UTF8 -ErrorAction Stop
    } catch {
        Write-Fail "[Status] Couldn't write ${path}: $($_.Exception.Message)"
        return
    }
    $script:StatusFile = $path
    Write-Host "  Status: $path" -ForegroundColor Green

    # Earlier versions wrote it to the Desktop. Deleting that copy would be
    # blocked too, so just say it's out of date (checking is allowed).
    $old = Join-Path ([Environment]::GetFolderPath('Desktop')) 'PC check report.txt'
    if (Test-Path -LiteralPath $old) {
        Write-Host "  [Status] $old is from an earlier run and no longer updated; delete it" -ForegroundColor Yellow
    }
}

# ---------------------------------------------------------------
# -Install and -Uninstall (run by install-win11.restrict.and.scan.cmd)
# Sets it up for whoever is signed in at the screen, who must be an
# administrator:
#   - a copy of this script in C:\Program Files\win11.restrict.and.scan, where only
#     administrators can change it. It runs with admin rights every day, so
#     a copy anywhere the user (or malware running as them) can write would
#     hand out admin rights.
#   - Task Scheduler \win11.restrict.and.scan\Daily: every day at 20:00, with
#     the user's admin rights and no prompt. Full scans when it's Friday,
#     quick ones otherwise. -Scheduled: quiet when all is well. Wakes the PC from sleep; if the PC was off or
#     signed out, it runs at the next chance (a missed Friday catches up
#     with quick scans; the next full ones are the following Friday).
#   - Task Scheduler \win11.restrict.and.scan\Full scan: the same with
#     -FullScan, never on a schedule; run-win11.restrict.and.scan.cmd /full
#     starts it.
#   - Task Scheduler \win11.restrict.and.scan\Run now: the same as Daily, but
#     it always ends with the message.
#     Started by the Start menu
#     shortcut "My OS Refresher" (no permission prompt). Not on the Desktop:
#     Controlled folder access protects it and blocks PowerShell making one.
# Run it again after changing the script, to update the copy.
# ---------------------------------------------------------------
$InstallDir = Join-Path $env:ProgramFiles 'win11.restrict.and.scan'
$TaskFolder = '\win11.restrict.and.scan\'
$ShortcutName = 'My OS Refresher.lnk'
# The Desktop shortcut earlier versions made, removed when it's there
$OldShortcutName = 'Check and update this PC.lnk'

# The Desktop shortcut earlier versions made. Controlled folder access may
# block deleting it, so then it says to delete it by hand.
function Remove-OldShortcut {
    $old = Join-Path ([Environment]::GetFolderPath('Desktop')) $OldShortcutName
    if (-not (Test-Path -LiteralPath $old)) { return }
    Remove-Item -LiteralPath $old -Force -ErrorAction SilentlyContinue
    if (Test-Path -LiteralPath $old) {
        Write-Host "  Couldn't remove the old shortcut $old (Controlled folder access); delete it by hand" -ForegroundColor Yellow
    } else {
        Write-Host "  Old Desktop shortcut removed: $old" -ForegroundColor Green
    }
}

function Install-Win11RestrictAndScan {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    # The account signed in at the screen (the owner of this session's
    # Explorer) must be the one running this. If Windows asked for another
    # account's password to get admin rights, the signed-in user isn't an
    # administrator, and a task running as them couldn't get admin rights.
    $me = [Security.Principal.WindowsIdentity]::GetCurrent()
    $session = (Get-Process -Id $PID).SessionId
    $explorer = @(Get-CimInstance Win32_Process -Filter "Name = 'explorer.exe' AND SessionId = $session")
    if ($explorer.Count -gt 0) {
        $owner = (Invoke-CimMethod -InputObject $explorer[0] -MethodName GetOwnerSid).Sid
        if ($owner -and $owner -ne $me.User.Value) {
            $name = $owner
            try { $name = ([Security.Principal.SecurityIdentifier]$owner).Translate([Security.Principal.NTAccount]).Value } catch { Write-Verbose 'no account name' }
            throw "The account signed in at the screen ($name) isn't an administrator, so the daily run couldn't get admin rights. Make it an administrator, or sign in as one, and run install-win11.restrict.and.scan.cmd again."
        }
    }

    Write-Banner 'Installing win11.restrict.and.scan' '#' Cyan
    $target = Join-Path $InstallDir 'win11.restrict.and.scan.ps1'
    New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
    if ($PSCommandPath -ne $target) { Copy-Item -LiteralPath $PSCommandPath -Destination $target -Force }
    # Program Files' own permissions, in case the folder was made with others
    & icacls.exe $InstallDir /reset /T /Q | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Couldn't reset the permissions of $InstallDir (icacls exit $LASTEXITCODE)" }
    # The downloaded-from-the-internet mark, which SmartScreen would block
    Unblock-File -LiteralPath $target
    Write-Host "  Script: $target" -ForegroundColor Green

    $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $principal = New-ScheduledTaskPrincipal -UserId $me.Name -LogonType Interactive -RunLevel Highest
    # A run takes hours with Friday's full scans, so no time limit
    # beyond Windows' default of 3 days; a second start while one runs is ignored
    $settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -WakeToRun -AllowStartIfOnBatteries `
        -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew
    $action = { param($extra) New-ScheduledTaskAction -Execute $ps -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$target`"$extra" }
    # The weekly task earlier versions set up (Fridays, with -FullScan)
    if (Get-ScheduledTask -TaskPath $TaskFolder -TaskName 'Weekly' -ErrorAction SilentlyContinue) {
        Unregister-ScheduledTask -TaskPath $TaskFolder -TaskName 'Weekly' -Confirm:$false
        Write-Host '  Removed the old Weekly task' -ForegroundColor Green
    }
    Register-ScheduledTask -TaskPath $TaskFolder -TaskName 'Daily' -Action (& $action ' -Scheduled') `
        -Trigger (New-ScheduledTaskTrigger -Daily -At '20:00') -Principal $principal -Settings $settings `
        -Description 'win11.restrict.and.scan every day at 20:00: full scans on Fridays, quick ones otherwise' -Force | Out-Null
    Register-ScheduledTask -TaskPath $TaskFolder -TaskName 'Full scan' -Action (& $action ' -FullScan') `
        -Principal $principal -Settings $settings `
        -Description 'win11.restrict.and.scan with full scans whatever the day; not scheduled, run-win11.restrict.and.scan.cmd /full starts it' -Force | Out-Null
    Register-ScheduledTask -TaskPath $TaskFolder -TaskName 'Run now' -Action (& $action '') `
        -Principal $principal -Settings $settings -Description 'win11.restrict.and.scan, started by the Start menu shortcut My OS Refresher' -Force | Out-Null
    # Let the user start "Run now" without admin rights (read and execute), so
    # the shortcut doesn't need a permission prompt. It still runs with their
    # admin rights, as set up here.
    try {
        $service = New-Object -ComObject Schedule.Service
        $service.Connect()
        $task = $service.GetFolder($TaskFolder.TrimEnd('\')).GetTask('Run now')
        $dacl = $task.GetSecurityDescriptor(4)   # 4: the DACL only, "D:(A;...)..."
        $ace = "(A;;GRGX;;;$($me.User.Value))"
        if ($dacl -notlike "*$ace*") { $task.SetSecurityDescriptor("$dacl$ace", 0) }
    } catch {
        Write-Host "  Couldn't let $($me.Name) start the task without a prompt ($($_.Exception.Message)); the shortcut may need Run as administrator" -ForegroundColor Yellow
    }
    Write-Host "  Daily run: 20:00, full scans on Fridays, as $($me.Name) (Task Scheduler > $($TaskFolder)Daily)" -ForegroundColor Green

    # The user's own Start menu (AppData\Roaming\Microsoft\Windows\Start Menu\Programs)
    $lnk = Join-Path ([Environment]::GetFolderPath('Programs')) $ShortcutName
    $schtasks = Join-Path $env:SystemRoot 'System32\schtasks.exe'
    try {
        $s = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk)
        $s.TargetPath = $schtasks
        $s.Arguments = "/Run /TN `"$($TaskFolder)Run now`""
        $s.WindowStyle = 7   # minimized: schtasks only starts the task
        $s.Description = 'Checks this PC for problems and installs updates. Can take an hour or more; leave its window open until a message says it has finished.'
        $icon = Join-Path $env:SystemRoot 'System32\SecurityHealthSystray.exe'
        $s.IconLocation = if (Test-Path -LiteralPath $icon) { "$icon,0" } else { "$env:SystemRoot\System32\shell32.dll,47" }
        $s.Save()
        Write-Host "  Start menu shortcut: $lnk" -ForegroundColor Green
    } catch {
        Write-Fail "[Install] Couldn't make the Start menu shortcut ($($_.Exception.Message)). Make one by hand: target $schtasks /Run /TN `"$($TaskFolder)Run now`""
    }
    Remove-OldShortcut

    Write-Host ''
    Write-Host 'Installed. To check the PC now, open Start and choose My OS Refresher.'
    Write-Host "Logs, reports and registry undo files: $LogDir"
}

function Uninstall-Win11RestrictAndScan {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    Write-Banner 'Removing win11.restrict.and.scan' '#' Cyan
    Get-ScheduledTask -TaskPath $TaskFolder -ErrorAction SilentlyContinue | Unregister-ScheduledTask -Confirm:$false
    try {
        $service = New-Object -ComObject Schedule.Service
        $service.Connect()
        $service.GetFolder('\').DeleteFolder($TaskFolder.Trim('\'), 0)
    } catch {
        Write-Verbose 'task folder already gone'
    }
    Write-Host '  Scheduled tasks removed' -ForegroundColor Green
    Remove-Item -LiteralPath (Join-Path ([Environment]::GetFolderPath('Programs')) $ShortcutName) -ErrorAction SilentlyContinue
    Remove-OldShortcut
    Remove-Item -LiteralPath $InstallDir -Recurse -Force -ErrorAction SilentlyContinue
    Write-Host "  Start menu shortcut and $InstallDir removed" -ForegroundColor Green
    Write-Host ''
    Write-Host "The settings it applied stay. Logs, reports and registry undo files are kept in $LogDir."
}

# ---------------------------------------------------------------
# Main
# ---------------------------------------------------------------

if ($Install -or $Uninstall) {
    $script:Step = if ($Install) { 'install' } else { 'uninstall' }
    try {
        if ($Install) { Install-Win11RestrictAndScan } else { Uninstall-Win11RestrictAndScan }
    } catch {
        Write-Fail $_.Exception.Message
    }
    if ($script:Failures.Count -gt 0) { exit 1 }
    exit 0
}

# What the person using the PC sees in the taskbar while it runs
try {
    $Host.UI.RawUI.WindowTitle = 'Checking and updating this PC. This can take an hour or more; please leave this window open.'
} catch {
    Write-Verbose 'no console'
}

# QuickEdit off while this runs. With it on, a click in the window starts
# selecting text, and Windows pauses the script the next time it writes
# until Enter or Esc is pressed (the title bar then starts with "Select").
# Put back at the end. Windows Terminal doesn't pause, and has no such mode.
$consoleInMode = $null
try {
    if (-not ('Win11RestrictAndScan.ConsoleMode' -as [type])) {
        Add-Type -Namespace Win11RestrictAndScan -Name ConsoleMode -MemberDefinition '
            [DllImport("kernel32.dll", SetLastError = true)] public static extern IntPtr GetStdHandle(int which);
            [DllImport("kernel32.dll", SetLastError = true)] public static extern bool GetConsoleMode(IntPtr h, out uint mode);
            [DllImport("kernel32.dll", SetLastError = true)] public static extern bool SetConsoleMode(IntPtr h, uint mode);'
    }
    $stdin = [Win11RestrictAndScan.ConsoleMode]::GetStdHandle(-10)
    $mode = [uint32]0
    if ([Win11RestrictAndScan.ConsoleMode]::GetConsoleMode($stdin, [ref]$mode)) {
        # 0x40 = QuickEdit; 0x80 (extended flags) is needed for the change to apply
        if ([Win11RestrictAndScan.ConsoleMode]::SetConsoleMode($stdin, (($mode -band (-bnot [uint32]0x40)) -bor [uint32]0x80))) {
            $consoleInMode = $mode
        }
    }
} catch {
    Write-Verbose "couldn't turn QuickEdit off: $($_.Exception.Message)"
}

# Every run's files are kept, named with the date and time the run started
New-Item -ItemType Directory -Path $LogDir -Force | Out-Null
$runStamp = Get-Date -Format yyyyMMdd-HHmmss
$transcript = Join-Path $LogDir "win11.restrict.and.scan-$runStamp.log"
Start-Transcript -LiteralPath $transcript | Out-Null

# Read programs' output as UTF-8, and have programs that follow the console's code
# page (choco, dism, chkdsk) write it, so winget's progress bars can be filtered
$consoleEncoding = $null
try {
    $consoleEncoding = [Console]::OutputEncoding
    [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
} catch {
    Write-Verbose 'no console'
}

try {
    Write-Banner 'win11.restrict.and.scan' '#' Cyan
    # Signatures first, so everything after runs with Defender up to date.
    # The restore point is next, before any setting changes.
    Invoke-Step 'patchmssigs' { Update-DefenderSignature }
    Invoke-Step 'restorepoint' { New-DailyRestorePoint }

    # Hardening, before anything is installed
    Invoke-Step 'cis-chrome' { Set-ChromeHardening }
    Invoke-Step 'edge' { Set-EdgeHardening }
    Invoke-Step 'cis-services' { Disable-UnneededService }
    Invoke-Step 'quickassist' { Remove-QuickAssist }
    Invoke-Step 'remotetools' { Remove-RemoteAccessApp }
    Invoke-Step 'smb1' { Remove-SmbV1 }
    Invoke-Step 'cis-registry' { Set-SecurityRegistry }
    Invoke-Step 'dns' { Set-SecureDns }
    Invoke-Step 'hostsfile' { Repair-HostsFile }
    Invoke-Step 'proxy' { Remove-ProxySetting }
    Invoke-Step 'scriptprotect' { Set-ScriptProtection }
    Invoke-Step 'taskhistory' { Enable-TaskHistory }
    Invoke-Step 'cis-office' { Set-OfficeHardening }
    Invoke-Step 'acrobat' { Set-AcrobatHardening }
    Invoke-Step 'firewall' { Enable-FirewallProfile }
    Invoke-Step 'lnkprotect' { Set-ShortcutProtection }
    Invoke-Step 'explorerview' { Set-ExplorerView }
    Invoke-Step 'autoplay' { Disable-AutoPlay }
    Invoke-Step 'dep' { Enable-Dep }
    Invoke-Step 'coreisolation' { Set-CoreIsolation }
    Invoke-Step 'devmode' { Disable-DeveloperMode }
    Invoke-Step 'exploitprotect' { Reset-ExploitProtection }
    Invoke-Step 'defendersettings' { Set-DefenderSetting }
    Invoke-Step 'reputation' { Set-ReputationProtection }
    Invoke-Step 'defenderexclusions' { Test-DefenderExclusion }

    # Updates, then the checks. The Defender scan starts after them so it is
    # not reading the disk during DISM, sfc, or chkdsk.
    Invoke-Step 'patchwindows' { Update-Windows }
    Invoke-Step 'patchoffice' { Update-Office }
    Invoke-Step 'patchchoco' { Update-ChocolateyPackage }
    Invoke-Step 'patchmsstore' { Update-StoreApp }
    Invoke-Step 'patchwinget' { Update-WingetPackage }
    Invoke-Step 'patchbrowsers' { Update-Browser }
    Invoke-Step 'softwarelist' { Save-SoftwareList }
    Invoke-Step 'msert' { Start-SafetyScan }
    Invoke-Step 'eekscan' { Start-EmsisoftScan }
    Invoke-Step 'remoteaccess' { Test-RemoteAccess }
    Invoke-Step 'uac' { Test-UacSetting }
    Invoke-Step 'bitlocker' { Test-DriveEncryption }
    Invoke-Step 'diskhealth' { Test-DiskHealth }
    Invoke-Step 'winhealthcheck' { Test-WindowsHealth }
    Invoke-Step 'windiskcheck' { Test-SystemDisk }
    Invoke-Step 'mywinprocsigs' { Find-UnsignedProcess; Find-LolbasCopy }
    Invoke-Step 'winstartupcheck' { Test-StartupEntry }
    Invoke-Step 'winmodcheck' { Test-DriverSignature }
    Invoke-Step 'mywinvscan' { Start-DefenderScan }

    # Last of the checks, so it includes anything the steps above set off
    Invoke-Step 'protectionhistory' { Save-ProtectionHistory }

    # Kept, unlike the transcripts: the first run's file is the only record of
    # how the PC was before
    $script:Step = 'registryundo'
    $undoFile = $null
    try {
        $undoFile = Save-RegistryUndo -File (Join-Path $LogDir "registry-undo-$runStamp.reg")
    } catch {
        Write-Fail "Couldn't write the registry undo file: $($_.Exception.Message)"
    }

    # After the undo file, so a failure writing it is in the status file too
    Invoke-Step 'statusfile' { Save-RunStatus }

    Write-Banner 'win11.restrict.and.scan summary' '#' Cyan
    foreach ($n in $script:Notes) { Write-Host "NOTE: $n" -ForegroundColor Yellow }
    foreach ($f in $script:Failures) { Write-Host "FAIL: $f" -ForegroundColor Red }
    if ($script:Failures.Count -eq 0) { Write-Host 'All steps finished' -ForegroundColor Green }
    Write-Host 'Restart Chrome for its policies (or chrome://policy > Reload policies).'
    if ($script:RestartReasons.Count -gt 0) {
        Write-Host 'A restart is needed:'
        foreach ($r in $script:RestartReasons) { Write-Host "  $r" -ForegroundColor Yellow }
    }
    if ($script:StatusFile) { Write-Host "Status: $script:StatusFile" }
    if ($script:HistoryFile) { Write-Host "Protection history: $script:HistoryFile" }
    if ($script:EekLog) { Write-Host "Emsisoft found malware; its log: $script:EekLog" -ForegroundColor Red }
    if ($undoFile) {
        Write-Host "Registry values changed: $($script:RegistryUndo.Count); to put them back: $undoFile"
    } else {
        Write-Host 'Registry values changed: none'
    }
    Write-Host "Log: $transcript"
} finally {
    if ($consoleEncoding) {
        try { [Console]::OutputEncoding = $consoleEncoding } catch { Write-Verbose 'no console' }
    }
    if ($null -ne $consoleInMode) {
        try {
            [void][Win11RestrictAndScan.ConsoleMode]::SetConsoleMode([Win11RestrictAndScan.ConsoleMode]::GetStdHandle(-10), $consoleInMode)
        } catch {
            Write-Verbose 'no console'
        }
    }
    Stop-Transcript | Out-Null
}

# A clean scheduled run ends here: no problems and no restart needed, so no
# Notepad window or message waiting each morning. The report and log are
# saved as usual. Started from the Start menu (no -Scheduled), it carries on.
if ($Scheduled -and $script:Failures.Count -eq 0 -and $script:RestartReasons.Count -eq 0) {
    exit 0
}

# Last of all, so the windows open once the script has nothing left to do.
# The report includes the Protection history.
if ($script:StatusFile) {
    Start-Process -FilePath 'notepad.exe' -ArgumentList "`"$script:StatusFile`""
} elseif ($script:HistoryFile) {
    Start-Process -FilePath 'notepad.exe' -ArgumentList "`"$script:HistoryFile`""
}
if ($script:EekLog) {
    Start-Process -FilePath 'notepad.exe' -ArgumentList "`"$script:EekLog`""
}

# Then one message in plain words, after Notepad so it's in front. After a
# run at night it waits there for the morning. The PC restarts only
# if Yes is clicked, when something is actually waiting on a restart.
$report = if ($script:StatusFile) {
    $script:StatusFile
} else {
    $transcript
}
$popup = [System.Collections.Generic.List[string]]::new()
if ($script:Failures.Count -gt 0) {
    $popup.Add("The check found $($script:Failures.Count) problem(s).")
    $popup.Add('')
    $popup.Add("The details are in $report, open in Notepad. Please send that file to $(Get-HelperName).")
    if ($script:EekLog) {
        $popup.Add('')
        $popup.Add('Emsisoft Emergency Kit found possible malware; its log is open in Notepad too.')
    }
} else {
    $popup.Add('Your PC has been checked and updated. No problems were found.')
}
if ($script:BrowserRelaunch.Count -gt 0) {
    $popup.Add('')
    $popup.Add("$($script:BrowserRelaunch -join ' and ') has been updated. To finish, close all of its windows and open it again; your tabs come back.")
}
$restart = $script:RestartReasons.Count -gt 0
if ($restart) {
    $popup.Add('')
    $popup.Add('A restart is needed to finish:')
    foreach ($r in $script:RestartReasons) { $popup.Add("- $r") }
    $popup.Add('')
    $popup.Add('Save your work, then click Yes to restart now. Click No to restart later yourself.')
}
$shown = $false
$answer = $null
try {
    Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop
    if ([Threading.Thread]::CurrentThread.GetApartmentState() -eq 'STA') {
        $buttons = if ($restart) { 'YesNo' } else { 'OK' }
        $icon = if ($script:Failures.Count -gt 0) { 'Warning' } elseif ($restart) { 'Question' } else { 'Information' }
        # A hidden always-on-top window as its owner, so the message isn't
        # lost behind Notepad or other windows
        $owner = New-Object System.Windows.Forms.Form -Property @{ TopMost = $true; ShowInTaskbar = $false }
        $answer = [System.Windows.Forms.MessageBox]::Show($owner, ($popup -join "`r`n"), 'PC check',
            [System.Windows.Forms.MessageBoxButtons]::$buttons, [System.Windows.Forms.MessageBoxIcon]::$icon)
        $owner.Dispose()
        $shown = $true
    }
} catch {
    $shown = $false
}
if (-not $shown) {
    # msg.exe has no Yes/No buttons
    if ($restart) { $popup[$popup.Count - 1] = 'Please restart the PC when you can.' }
    $msg = ($popup -join ' ')
    if ($msg.Length -gt 240) { $msg = $msg.Substring(0, 240) }
    $msgCmd = Get-Command msg.exe -ErrorAction SilentlyContinue
    if ($msgCmd) { & $msgCmd.Source $env:USERNAME /TIME:3600 $msg | Out-Null }
    if (-not $msgCmd -or $LASTEXITCODE -ne 0) {
        Write-Host 'The final message could not be shown; the result is in the summary and the report.' -ForegroundColor Yellow
    }
}
if ("$answer" -eq 'Yes') {
    # 30 seconds' warning; Windows closes programs that are still open
    & shutdown.exe /r /t 30 /c 'Restarting in 30 seconds to finish the PC check'
}

if ($script:Failures.Count -gt 0) { exit 1 }
exit 0
