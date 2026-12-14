# nathanlr

A userspace semi-jailbreak for iOS 16 – 17.0, built as a TrollStore `.tipa`.

This tree was ported from the original Xcode project to **TheosWin** so it can
be compiled on Windows. The SwiftUI interface was rewritten in Objective-C for
the Theos toolchain; the original Swift files are still in the tree but are not
compiled (see [Notes](#notes)).Modified by Malcev Demid.


> **Dopamine-backed variant:** see
> [`modified/README.md`](modified/README.md). It replaces nathanlr's
> PAC/CoreTrust/dtsecurity/launchd chain with an installed, active Dopamine
> basebin, targets iOS 16.0 – 16.6.1 on A12+ (arm64e), and is a companion to
> Dopamine rather than a standalone jailbreak.

## Support matrix

| iOS version | Status |
| --- | --- |
| 16.0 – 16.4.1 | **Best effort / untested on hardware.** The version gate allows these releases and all exploit gadget scans are bounded, but the dyld/launchd layouts were not validated for every build. |
| 16.5.1 | Supported. Not supported on A12/A13/A14 (`isSupported` rejects it). |
| 16.6 – 16.6.1 | Supported. |
| 16.7 RC | Supported. |
| 17.0 | Supported. |
| < 16.0 / > 17.0 | Not supported. |

Notes:

- The binary is `arm64` only, so it runs on both arm64 and arm64e devices.
- iOS 16 requires an A11 or newer device; arm64e devices run the arm64 slice
  natively.
- 16.0 – 16.4.1 support is new and has no hardware validation. The exploit
  chain is version-agnostic in principle (CoreTrust/AMFI PAC bypass → dtsecurity
  task port → launchd path swap → userspace reboot), but `dtsecurity` and the
  launchd string layout differ between builds. If a gadget cannot be found the
  app aborts with a log message instead of crashing.
- Per-build assumptions can be inspected and gated at runtime from the Options
  tab, see below.

### 16.0 – 16.4.1 compatibility settings

The Options tab has an **iOS 16.0 – 16.4.1 Compatibility** section. These are
runtime toggles, no rebuild required:

| Setting | Default | What it does |
| --- | --- | --- |
| Diagnostics only | off | Runs the exploit up to the launchd task port and string offsets, prints the preflight, then stops before writing to launchd. |
| Safe launchd redirect | on | Refuses to write `/var/jb/lunch` into launchd unless that path resolves to an executable, so a missing/partial bootstrap cannot panic PID 1. |
| Strict gadget preflight | on | Aborts before spawning `dtsecurity` when any PAC gadget (`br x8`, `pacia x16,x17`, `mov x30,x1`) was not found. |
| Force AMFI patch on iOS 16.x | off | Applies the `AMFI` launch-constraint string patch on iOS 16 as well (upstream only does this on 17.0+). |
| Wait for stage-1 asset / trust cache | on for 16.0 – 16.4.1 | Blocks the exploit until the async asset download, trust-cache load and UpdateBrainService spawn have finished instead of racing them. |
| Verbose exploit log | on | Prints every gadget scan, launchd offset and helper `minos` under `[compat]`. |
| Protect /var/jb (test next to Dopamine) | on when `/var/jb` was not installed by nathanlr | Test mode for devices that already run another rootless jailbreak. When on, nathanlr does not create, replace or remove `/var/jb` or `/var/jb/lunch`, refuses to patch launchd at that prefix, and refuses `--bootstrap` / `--debootstrap`, so an active Dopamine installation is left intact. |

The section also provides **Run compatibility preflight** (side-effect free
report: OS/build, `/var/jb` + `/var/jb/lunch` state, whether the prefix belongs
to nathanlr or another jailbreak, `dtsecurity` and staged UpdateBrainService
paths with their `minos` vs the OS, gadget addresses and launchd string
offsets), **Reset UpdateBrainService cache** and **Reset compatibility
defaults**.

### Testing without removing Dopamine

With Dopamine rootless installed, `/var/jb` is Dopamine's prefix. Leave
**Protect /var/jb** on and use either:

1. **Run compatibility preflight** — no helpers are spawned and nothing is
   written; it only reports whether the dyld/launchd layout on this build looks
   usable.
2. **Diagnostics only** + **Jailbreak** — runs the full chain (gadgets,
   stage-1 asset/trust cache, `dtsecurity`, launchd task port, string offsets,
   `vm_protect`) and stops before the launchd patch. Nothing is created or
   changed in `/var/jb`, and no userspace reboot happens.

**Bootstrap** is refused while a foreign `/var/jb` exists, and **Remove
Jailbreak** is only offered when `.installed_nathanlr` is present, so Dopamine
cannot be destroyed from this app by accident.

## How it works

The app does not use a kernel r/w primitive. It:

1. Uses the TaskPortHaxx/CoreTrust chain to obtain a task port for `launchd`
   through `dtsecurity` and `updatebrain`.
2. Patches `launchd`'s executable path string from `/sbin/launchd` to
   `/var/jb/lunch` and, on iOS 17.0, patches the `AMFI` launch-constraint
   string.
3. Prepares the bootstrap in `/var/jb` and triggers a userspace reboot so the
   patched `launchd` loads the jailbreak trust cache.

## Requirements

- A device on a supported version, with TrollStore (or another way to install
  an ad-hoc-signed app with the included entitlements).
- For building on Windows:
  - [TheosWin](https://github.com/CacheW/TheosWin) installed at `C:\theos`
    (or adjust the paths below).
  - Git for Windows (`bash`, `uname`, `tr`, `rsync`).
  - [rcodesign](https://github.com/indygreg/apple-platform-rs/releases) for
    ad-hoc signing with the app's entitlements. TheosWin ships a no-op `ldid`,
    which produces an unsigned binary; TrollStore would then sign it with
    default entitlements instead of the ones nathanlr needs.

## Build

Theos does not accept project paths containing spaces or non-ASCII characters,
and this tree may live under `OneDrive\Документы`. Create a junction from a
short ASCII path and build there:

```powershell
New-Item -ItemType Junction -Path C:\nathanlr `
  -Target "C:\Users\<you>\OneDrive\Документы\Default Project\nathanlr"
```

From Git Bash:

```bash
export THEOS=/c/theos/theos
export PATH=/c/theos/tools-bin/bin:/c/theos/theos/bin:/c/theos/toolchain/windows/iphone/bin:/c/theos/strawberry-perl/c/bin:/usr/bin:$PATH

cd /c/nathanlr
make clean THEOS_PROJECT_DIR=C:/nathanlr
make THEOS_PROJECT_DIR=C:/nathanlr
```

The app is produced at
`.theos/obj/debug/NathanLR.app` (`make` does not sign it with the real
entitlements on Windows).

## Package a .tipa

Sign the binary ad-hoc with the app entitlements and zip it as
`Payload/NathanLR.app`:

```powershell
cd C:\nathanlr
.\package-tipa.ps1 -Rcodesign C:\path\to\rcodesign.exe
```

Output: `packages/nathanlr.tipa`.

The script writes forward-slash ZIP paths and 0755/0644 Unix modes, which iOS
unzip implementations need to recreate the executable bit correctly.

## Layout

| Path | Purpose |
| --- | --- |
| `usprebooter/main.m` | Version gate, CLI modes, bootstrap extraction, app injection. |
| `usprebooter/Exploits/TaskPortHaxxApp/` | PAC/CoreTrust bypass, remote calls, launchd patching. |
| `usprebooter/troller.m` | Userspace reboot via `mmaintenanced`. |
| `usprebooter/UI/` | Objective-C port of the SwiftUI interface. |
| `usprebooter/External/` | Static libraries (`ct_bypass`, `choma`) and local XPC headers. |
| `Resources/Info.plist` | App bundle metadata (iOS 16.0 deployment target). |
| `package-tipa.ps1` | Sign and package script for Windows. |

## Notes

- The SwiftUI files (`usprebooter/UI/*.swift`, `usprebooterApp.swift`,
  `ContentView.swift`, `MD.swift`) are the upstream sources kept for reference.
  They are not part of the Theos build.
- zstd decompression uses libarchive (`archive_read_support_filter_zstd`) so the
  app does not link a separate zstd library or Swift package.
- The upstream `build.sh` (Xcode + `codesign`) is left untouched for reference
  but is not used by the Windows build.
- 16.0 – 16.4.1 support is best effort. Reports from real devices are welcome;
  attach the app's log output if a gadget fails to resolve.
