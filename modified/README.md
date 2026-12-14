# nathanlr (modified) — Dopamine backend

This is a second port of
[nathanlr](https://github.com/verygenericname/nathanlr) for iOS 16.0 – 16.6.1.
It keeps nathanlr's interface, bootstrap payload, app injection and options,
but **replaces nathanlr's hardest exploit steps with Dopamine's**:

| Original nathanlr | Modified build |
| --- | --- |
| CoreTrust / AMFI bypass | Dopamine kernel exploit (already done by Dopamine) |
| `dtsecurity` / `updatebrain` task-port chain | Dopamine's patched launchd |
| PAC gadget hunt in `runPac.m` | Dopamine's PAC bypass |
| `/sbin/launchd` → `/var/jb/lunch` path swap | Dopamine's `launchdhook` |
| nathanlr installs its own `/var/jb` | nathanlr installs support files into Dopamine's existing `/var/jb` |

In other words, this build is a **Dopamine companion**, not a standalone
jailbreak. Dopamine must be installed and jailbroken first.

## Support matrix

| iOS version | Modified build |
| --- | --- |
| 16.0 – 16.4.1 | **Untested on hardware**, but inside Dopamine's supported range. |
| 16.5 – 16.6.1 | Same range as Dopamine; untested here. |
| 16.7 RC / 17.0 | **Not supported** in this variant: there is no Dopamine basebin. Use the original nathanlr port for those versions. |
| < 16.0 | Not supported by nathanlr. |
| A11 and older | Not supported: Dopamine requires arm64e (A12+). |

## Requirements

1. An arm64e device (A12 or newer) on iOS 16.0 – 16.6.1.
2. [Dopamine](https://github.com/opa334/Dopamine) installed from
   `com.opa334.Dopamine`, and its jailbreak active. The app checks this with a
   real `jbserver` mach-message check-in, not just a file test.
3. TrollStore (or another way to install an ad-hoc-signed app with the bundled
   entitlements) for `nathanlr-modified.tipa`.

## How it works

1. On launch the app looks for a Dopamine/Procursus rootless bootstrap in
   `/var/jb`.
   - If no bootstrap is found, the button says **Open Dopamine**.
   - If a bootstrap is found, the button says **Bootstrap**.
   - After nathanlr's support files are installed, it says **Jailbroken**.
2. Tapping the button performs a `JBSERVER_MACH_CHECKIN` against Dopamine's
   `launchdhook` (with a 1.5 s timeout, so a stopped Dopamine cannot hang the
   app).
   - No answer → the app opens Dopamine and asks you to run its jailbreak.
   - Answer → the app runs its own `--dopamine-bootstrap` mode through the root
     persona already provided by Dopamine.
3. `--dopamine-bootstrap` installs nathanlr's `sysfiles.deb`, Sileo, APT
   sources, removes the conflicting `shshd` / `libkrw0` / `libdimentio0`
   packages, and writes `/var/jb/.installed_nathanlr`. It deliberately does
   **not** extract `bootstrap-nathanlr-iphoneos-arm64.tar.zst` over Dopamine's
   `basebin`.
4. nathanlr's app injection (`--appinject`), options, Hide JB and userspace
   reboot code are unchanged. App injection still uses nathanlr's bundled
   signing helper (`apply_coretrust_bypass_wrapper` from `ct_bypass.a`); that
   helper is unrelated to how the jailbreak itself is obtained.

The old PAC/`dtsecurity`/launchd sources are still in the tree for reference
and for the app-injection code, but they are **not compiled** into this build
(`runPac.m`, `ProcessContext.m`, `fake_bootstrap_server.m`, `launch.m`,
`mach_excServer.c` are excluded in `Makefile`).

## Build

Theos does not accept project paths with spaces or non-ASCII characters. Use a
short junction:

```powershell
New-Item -ItemType Junction -Path C:\modified `
  -Target "C:\Users\<you>\OneDrive\...\Default Project\nathanlr\modified"
```

From Git Bash:

```bash
export THEOS=/c/theos/theos
export PATH=/c/theos/tools-bin/bin:/c/theos/theos/bin:/c/theos/toolchain/windows/iphone/bin:/c/theos/strawberry-perl/c/bin:/usr/bin:$PATH

cd /c/modified
make clean THEOS_PROJECT_DIR=C:/modified
make THEOS_PROJECT_DIR=C:/modified
```

TheosWin's `ldid` is a no-op, so the make target ends with a signing error
after the app has been linked. That is expected; package with `rcodesign`:

```powershell
cd C:\modified
.\package-tipa.ps1 -Rcodesign C:\path\to\rcodesign.exe
```

Output: `packages/nathanlr-modified.tipa`, bundle id
`com.tweakeject.modnathanlr`, executable `NathanLR` (kept so nathanlr's
hardcoded paths and app-injection code continue to work). The SpringBoard
display name is `nathanlr`, the same as the ordinary build; only the bundle
identifier and the artifact filename mark this as the modified variant.

## Current artifact

- `packages/nathanlr-modified.tipa`
- 37,981,415 bytes
- SHA-256 `B568BA4047D15AC02B094F1C7B5500DB4726DB3753521A9519494AAACFF635F5`
- arm64, minimum iOS 16.0, ad-hoc signed with the bundled entitlements,
  identifier `com.tweakeject.modnathanlr`, version 2.1.1

## Caveats

- **No hardware validation.** The original port was already best-effort for
  16.0 – 16.4.1; this modified flow has not been run on a device at all.
- The modified build cannot jailbreak by itself. If Dopamine is not active,
  tapping the button only opens Dopamine.
- The mach `jbserver` protocol is private to Dopamine. If a future Dopamine
  release changes it, `dopamineBackendActive()` will report "not active" and
  the app will fall back to opening Dopamine.
- Installing nathanlr's `sysfiles.deb` into Dopamine's bootstrap can still
  conflict with packages Dopamine ships. The script removes the known
  conflicts (`shshd`, `libkrw0`, `libdimentio0`) but a broken bootstrap is
  always possible; keep a backup.
- **"Remove Jailbreak" does not delete Dopamine's bootstrap in this build.** It
  only removes `/var/jb/.installed_nathanlr`; removing Dopamine itself must be
  done from Dopamine.

## Licenses

- nathanlr: BSD-3-Clause.
- Dopamine-derived jbserver client: MIT, Copyright (c) 2023-2024 Lars Fröder
  (opa334). See `THIRD_PARTY_LICENSES.md`.
