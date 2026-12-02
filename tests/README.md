# PowerShell tests

Run these from the repository root in Windows PowerShell 5.1. Each suite uses disposable fixtures, read-only checks or injected actions; no actual DNS changes, task registration, system cleanup or debloat is performed.

```powershell
.\tests\terminal-only.ps1
.\tests\network-throttle.ps1
.\tests\network-throttle-durability.ps1
.\tests\cs2-preparation.ps1
.\tests\cs2-persistent-priority.ps1
.\tests\cs2-cli.ps1
.\tests\cs2-registry.ps1
.\tests\cs2-native.ps1
.\tests\cli-cleanup-center.ps1
.\tests\cli-ui-ux.ps1
.\tests\cleanup-safety.ps1
.\tests\cleanup-display.ps1
.\tests\mole-integration.ps1
.\tests\win11debloat-integration.ps1
.\tests\exe-launcher.ps1
.\tests\gui-app.ps1
.\tests\branding-assets.ps1
.\tests\release-package.ps1
```

| Suite | Coverage |
|---|---|
| network-throttle | Diagnostics, validated baseline, repeated optimize/restore and CLI flags |
| network-throttle-durability | Typed/Unknown backup rejection, atomic completion failure and dry-run side effects |
| cs2-preparation | Persistent apply/restore, original driver inheritance, rollback/partial driver failure, context/external-change checks, NIP XML rejection and process identity |
| cs2-persistent-priority | Independent machine-wide launch-rule journal, baseline-before-write, repeat/history, partial write and journal/readback failure, conflict/filter/type/scope guards, priority-only/combined restore; no live game/Anti-Cheat writes |
| cs2-cli | CS2 flags/path/conflict arguments, main menu routing, APPLY/cancellation for persistent priority and priority-only restore routing |
| cs2-registry | Real Registry adapter type/data round trips on one disposable HKCU key; no game/driver settings changed |
| cs2-native | Native bridge scope validation refuses empty profiles or profiles shared with other games/apps |
| terminal-only | Removed components/dependencies absent, HTTP functions absent, all 15 cleanup targets retained, legacy flags rejected without launching anything, CLI logging privacy, menu 18/19 routing |
| cli-cleanup-center | Safe/confirmed/advanced mappings, exact CONFIRM behavior, localized labels and main-menu routing |
| cli-ui-ux | ConsoleSpinner frames/progress/truncation, non-interactive zero-noise activity lifecycle, IPv4 probe progress callbacks and bilingual UI formatting |
| cleanup-safety | Canonical roots, child containment, Prefetch policies, deep/confirmation guards, Windows Update service restoration and synchronous dispatch |
| cleanup-display | Space vs other keys, per-run/cross-target output skipping, continued real fixture deletion and accurate locked-file counts, visible summaries/errors, reset/finally restoration and unavailable-console fallback |
| mole-integration | Version/channel detection, official release URLs/digests, install/update/uninstall confirmation, local ZIP fixtures and offline behavior |
| win11debloat-integration | Dated releases, portable ownership, CLI/WhatIf arguments, update failures, unknown-file and registry-backup preservation |
| exe-launcher | Windows argument round-trips, UAC process settings, exit codes, native EXE metadata and embedded icon |
| gui-app | Native WPF GUI EXE compilation, PE subsystem, Mochi Cat icon/artwork embedding, Sakura Light/Dark Claymorphism contrast, STA MainWindow rendering, strict CONFIRM/APPLY gates, launcher GUI routing and PowerShell GuiBridge JSON contracts |
| branding-assets | Canonical artwork/ICO, generated launcher and disposable Windows shortcut |
| release-package | Terminal-only ZIP contents, required modules/guides, PowerShell parsing, shortcut and SHA-256 sidecar |

The optional-tool tests use fake downloads and scripts that must not run actual maintenance. Launcher tests do not show a UAC prompt or start the real runtime. Packaging and branding tests may rebuild ignored local artifacts.
