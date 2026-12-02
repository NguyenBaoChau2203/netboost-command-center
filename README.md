# NetBoost Command Center

A terminal-based Windows network, cleanup and CS2 preparation toolkit, with optional Chris Titus WinUtil, Mole CLI and Win11Debloat integrations.

Windows 10/11 · Windows PowerShell 5.1 · Vietnamese / English · MIT

**Current release: v1.3.0** — [Download the portable ZIP](https://github.com/NguyenBaoChau2203/netboost-command-center/releases/download/v1.3.0/NetBoost-Command-Center-v1.3.0.zip) · [SHA-256 checksum](https://github.com/NguyenBaoChau2203/netboost-command-center/releases/download/v1.3.0/NetBoost-Command-Center-v1.3.0.zip.sha256) · [Release notes](docs/releases/v1.3.0.md)

## Changes in v1.3.0

- Adds native Windows WPF desktop GUI (`bin\NetBoost.Gui.exe`) with **Sakura Pink Claymorphism** styling, **Sakura Light / softened Sakura Dark Mode** toggle, live **VI / EN** switcher, Mochi Cat artwork, collapsible live engine console drawer, and full parity across DNS, 3-tier Cleanup Center, Network Throttle, CS2 Preparation, and Optional Tools.
- Adds inline update status banners and direct **Update** action buttons for Mole CLI and Win11Debloat when checking GitHub releases in the GUI.
- Double-clicking **NetBoost Command Center.exe** launches the GUI after UAC elevation; pass `--cli`, any CLI flag, or run **NetBoost_Command_Center.bat** to stay in terminal mode.

## Changes in v1.2.2

- Recommended cleanup shows the current target, items checked and elapsed time. The final summary counts targets with warnings even when **Space** hides individual file details.
- Cleanup checks the physical path when deleting an entry and preserves read-only attributes if deletion fails.
- Auto DNS binds probes to the selected adapter. Network tuning validates the current settings before each apply so an incomplete reading leaves the restore journal usable.
- The portable BAT launcher supports folder names containing parentheses, spaces and ampersands.

## Features introduced in v1.2.0

- Adds persistent CS2 Windows/NVIDIA preparation with versioned backups and restoration at **[21]**.
- Adds optional CS2/voice-only Discord launch priority: apply once, reopen the apps, then launch normally. No NetBoost service, scheduled task or watcher is installed. FACEIT client/Anti-Cheat remain unchanged.
- Adds network-throttle diagnosis and guarded tuning at **[20]**, with validated atomic backups and original-state restoration. Existing QoS policies are preserved.
- Retains all terminal DNS/cleanup features, optional-tool managers, the Mochi Cat launcher and Vietnamese/English labels.

When upgrading from v1.0.1, extract the new ZIP into a new folder and run the included EXE. The old Web option 17 and the `--web`/`--port` arguments are no longer supported. The tool integrations retain menu numbers 18 and 19.

## Run

Extract the complete portable ZIP and double-click **NetBoost Command Center.exe**. The branded launcher requests administrator rights through UAC and opens the Sakura Pink Claymorphism desktop GUI (`bin\NetBoost.Gui.exe`). Pass `--cli` or run **NetBoost_Command_Center.bat** for direct terminal mode.

```powershell
& '.\NetBoost Command Center.exe'
& '.\NetBoost Command Center.exe' --dark --lang vi
& '.\NetBoost Command Center.exe' --cli
& '.\NetBoost Command Center.exe' --lang en
& '.\NetBoost Command Center.exe' --lang vi
```

The application uses Windows' built-in PowerShell and .NET Framework. No additional development runtime is needed to run or build it. The launcher is not digitally code-signed; verify the release ZIP against its SHA-256 sidecar file if Windows reports an unknown publisher.

## Terminal menu

```text
NETWORK / DNS
 [1 ] Auto chon DNS ping thap hon ngay bay gio
 [2 ] Ep Google DNS (8.8.8.8 / 8.8.4.4)
 [3 ] Ep Cloudflare DNS (1.1.1.1 / 1.0.0.1)
 [4 ] Xem DNS hien tai
 [5 ] Tao lich auto DNS khi dang nhap
 [6 ] Xoa lich auto DNS
 [7 ] Xoa bo nho dem DNS (Flush DNS)
 [8 ] Dat lai DNS ve DHCP/Auto

CLEANUP
 [9 ] Mo Trung tam don dep CLI (An toan / Nang cao)
 [10] Don tep tam Windows & Nguoi dung cu hon 24 gio
 [11] Don dep bo nho dem Game & Do hoa
 [12] Don cache Windows co ban
 [13] Lam trong Thung rac (can xac nhan)

TOOLS
 [14] Mo Chris Titus WinUtil
 [15] Xem bang thong tin (Dashboard)
 [16] Switch interface language to English
 [18] Quan ly Mole CLI (cai / mo / cap nhat / go cai dat)
 [19] Quan ly Win11Debloat (tai / mo / cap nhat / go)
 [20] Kiem tra & toi uu bop nghen bang thong Windows
 [21] Chuan bi choi CS2 (Windows / NVIDIA / Discord / khoi phuc)
 [0 ] Thoat chuong trinh
```

Mole and Win11Debloat retain options 18 and 19. The menu starts without running latency tests or opening the dashboard. Select option 15 to inspect the terminal dashboard.

## DNS and scheduled tasks

NetBoost measures six ping samples each for Google (8.8.8.8) and Cloudflare (1.1.1.1) and can apply the faster provider. A tie keeps the current DNS, and a failed comparison leaves DNS unchanged. You can also explicitly choose either provider, flush the resolver cache, or reset DNS to DHCP.

Auto DNS ranks available IPv4 default routes by the sum of the route and interface metrics. Both probes use a preferred source address from the selected adapter. Before applying DNS, NetBoost verifies that the same adapter is still online at that interface index.

The optional **NetBoost Auto DNS Optimizer** scheduled task runs 30 seconds after Windows logon. Create it with option 5 or remove it with option 6. It uses the current user's highest available privileges; DNS changes and task management require administrator rights.

## Cleanup Center

Option 9 groups cleanup into:

- **Safe:** temporary files older than 24 hours, rebuildable game/graphics caches, basic Windows caches, or the recommended safe group.
- **Confirmation required:** crash dumps and Recycle Bin require `y`.
- **Advanced:** Component Store, Windows Update downloads and old Prefetch files require the exact case-sensitive text `CONFIRM`. Advanced targets run individually.

The standalone `NetBoost.Cleanup.ps1` module defines and validates these 15 targets:

| Target | Scope / policy |
|---|---|
| User Temp | `%TEMP%`; safe retains 24 hours, advanced retains 1 hour |
| Windows Temp | `%SystemRoot%\Temp`; same retention |
| DirectX cache | `%LOCALAPPDATA%\D3DSCache` |
| NVIDIA cache | `DXCache`, `GLCache`, `NV_Cache` |
| Steam cache | Discovered `shadercache\730` directories |
| Crash dumps | `%LOCALAPPDATA%\CrashDumps`; confirmation required |
| Thumbnails | Windows Explorer thumbnail cache |
| INetCache | Windows Internet cache |
| Recycle Bin | Explicit confirmation before emptying |
| Component Store | Advanced; DISM `/StartComponentCleanup`, never `ResetBase` |
| Delivery Optimization | Supported Windows cleanup command; pinned files preserved |
| Windows Update downloads | Advanced; only `SoftwareDistribution\Download` contents |
| Font cache | Windows Font Cache directory |
| Prefetch | Advanced; `.pf` older than 30 days; preserves `ReadyBoot` and `Layout.ini` |
| Windows Error Reports | Safe retains 24 hours, advanced retains 1 hour |

Cleanup validates canonical roots and child containment, rejects root/profile/Windows-directory deletion and linked traversal, and skips locked files. Windows Update cleanup restores the original running/stopped states of wuauserv and BITS even after errors. Core cleanup does not terminate user applications or graphics drivers.

Each run shows the current target and the total number of selected targets. Filesystem cleanup checks and deletes eligible files as it visits each folder. During a long scan the terminal reports files and folders checked, files deleted and elapsed time, including when every file is too recent to remove. The thumbnail target selects only `thumbcache_*.db` files.

While file details are scrolling, press **Space** to hide the remaining file/directory rows for that run. Progress, summaries and target-level warnings/errors stay visible. The next run shows details again. Input is checked without waiting. Windows-managed operations such as Delivery Optimization report completion when their command returns.

Parent paths are hidden by default. Use `--detailed-cleanup-logs` to include complete paths for that process. NetBoost does not persist a settings file or start a local server.

## Windows Network Throttling Diagnostic & Optimizer

Option **[20]** (or `--check-throttle`, `--optimize-throttle`, `--revert-throttle`) audits and removes hidden Windows bottlenecks:

- **Multimedia Network Throttling Index**: Removes packet rate-limiting during audio/media playback (`NetworkThrottlingIndex = 0xFFFFFFFF`).
- **System Responsiveness**: Sets `SystemResponsiveness = 10` (the lowest valid value supported by Windows MMCSS, which treats values below 10 as the default 20) to maximize foreground multimedia and gaming priority.
- **TCP Window Auto-Tuning**: Ensures TCP Auto-Tuning is set to `Normal` so high-bandwidth downloads are not capped at restrictive window sizes.
- **Receive-Side Scaling (RSS)**: Ensures network packet processing is distributed across multiple CPU cores.
- **QoS Reservable Bandwidth**: Audits and preserves existing QoS policy. A reservable bandwidth ceiling is not a fixed loss of bandwidth; the optimizer does not disable voice/media QoS guarantees.
- **Delivery Optimization P2P (WUDO)**: Sets `DODownloadMode = 0` (HTTP only) to prevent background update uploads to other PCs on the Internet.
- **Adapter Link Speed**: Verifies physical hardware link speed negotiation (e.g. alerts if a Gigabit network card is running at 100 Mbps).

Includes 1-Click Optimization with automatic baseline backup to `%LOCALAPPDATA%\NetBoost\backup-network-throttle.json` (preserving the original baseline across repeated runs) and a 1-Click Restore function that safely restores or removes unconfigured properties. Restore refuses to reset settings when the original backup is missing or invalid. Backup writes and completion metadata use atomic persistence; unknown original TCP/RSS state blocks optimization.

New backups record which settings NetBoost changed. Restore preserves QoS and later edits to unrelated settings. If a managed value differs from both the original and the applied value, restore reports the conflict and keeps the backup active for a retry. A completed restore can be repeated safely. Older backups remain readable and use the saved baseline to identify eligible settings.

## CS2 preparation with backup and restore

Option **[21]** previews and applies persistent Windows Game Mode, background-capture and per-CS2 GPU preferences, plus two scoped NVIDIA driver settings. Apply once before starting CS2; you can close NetBoost afterward. Reapplying preserves the original baseline. Restore returns the original registry values/types and NVIDIA override/inheritance state. Versioned backups and recovery journals are under `%LOCALAPPDATA%\NetBoost\cs2`.

The optional **[4]** launch-priority action supplies CS2 AboveNormal and voice-only Discord BelowNormal on future launches, using machine-wide executable-name rules with an independent backup under `%ProgramData%\NetBoost\cs2-priority`. Fully exit/reopen the apps after enabling or restoring the rules. **[7]** restores only priority; **[3]** restores both priority and preparation. NetBoost installs **no background service, task or watcher**. FACEIT client/Anti-Cheat, CPU affinity and security settings stay unchanged. This opt-in IFEO PerfOptions mechanism is not a supported public Win32 contract or a FACEIT certification; another component can change priority after launch. Check actual priority and voice quality on your machine. No whole community NIP profile or global driver profile is imported. Original NIP files can be audited read-only.

CLI: `--cs2`, `--cs2-status`, `--cs2-plan`, `--cs2-optimize`, `--cs2-priority-plan`, `--cs2-priority`, `--cs2-priority-restore`, `--cs2-restore`, `--cs2-exe PATH`, and `--cs2-audit-profile PATH`.

Read the [CS2 usage and recovery guide](docs/cs2-preparation.md) and [research / supplied profile comparison](docs/cs2-research.md). Effects must be measured on the actual machine; the feature does not promise a fixed FPS increase.

## Optional tools

- **[14] Chris Titus WinUtil:** asks for confirmation before downloading and running the upstream tool.
- **[18] Mole CLI:** detects installations and offers confirmed install/update/uninstall, the interactive menu, cleanup preview and disk analysis. See [Mole integration](docs/mole-cli.md).
- **[19] Win11Debloat:** downloads verified portable packages and offers the terminal menu, WhatIf preview and confirmed updates/removal. Removing the script package does not undo Windows changes; backups and settings remain. See [Win11Debloat integration](docs/win11debloat-cli.md).

External tools retain their own behavior once opened. NetBoost verifies official package URLs, SHA-256 and package versions for the Mole and Win11Debloat releases it downloads. Entering a manager never installs or applies cleanup/debloat automatically.

## Command-line options

```powershell
& '.\NetBoost Command Center.exe' --help
& '.\NetBoost Command Center.exe' --status
& '.\NetBoost Command Center.exe' --dashboard
& '.\NetBoost Command Center.exe' --auto-dns
& '.\NetBoost Command Center.exe' --google
& '.\NetBoost Command Center.exe' --cloudflare
& '.\NetBoost Command Center.exe' --reset-dns
& '.\NetBoost Command Center.exe' --mole
& '.\NetBoost Command Center.exe' --win11debloat
& '.\NetBoost Command Center.exe' --detailed-cleanup-logs
```

Use `--lang en` or `--lang vi` with any supported command. A command line accepts one action. Conflicting actions, unsupported options and missing or invalid language values show help and return exit code 2 before dispatch.

## Build and verify

From the repository root in Windows PowerShell:

```powershell
.\tools\Build-NetBoostLauncher.ps1
.\tools\Create-NetBoostShortcut.ps1
.\tools\Build-NetBoostRelease.ps1
```

The release builder packages the terminal launcher, PowerShell modules, brand assets and usage documents into `build\release`, with a SHA-256 sidecar file. The generated EXE and machine-specific shortcut remain ignored by Git.

Run the documented [PowerShell test suites](tests/README.md). They use disposable fixtures and injected actions instead of changing actual DNS, tasks or Windows cleanup targets. See [project layout](docs/architecture/project-layout.md) for source boundaries.

## License

[MIT](LICENSE). Optional tools are separate upstream projects with their own licenses.
