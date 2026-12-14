//
//  CompatPrefs.h
//  nathanlr
//
//  Runtime toggles for the experimental iOS 16.0 - 16.4.1 support tier.
//
//  Everything that makes the exploit build-sensitive (dyld prologue, PAC
//  gadgets in libsystem_malloc / libdispatch, launchd __cstring layout,
//  AMFI launch constraints, the UpdateBrainService asset) can be inspected
//  or gated here without recompiling the app.
//

#ifndef CompatPrefs_h
#define CompatPrefs_h

#import <Foundation/Foundation.h>

#pragma mark - Preference keys

// Only scan, log and report; never write the launchd path patch.
extern NSString *const kCompatDiagnosticsOnly;

// Redirect launchd only when /var/jb/lunch resolves to an executable
// (i.e. the bootstrap has actually been installed).
extern NSString *const kCompatSafeLaunchdPatch;

// Abort before spawning helpers when any PAC gadget is missing.
extern NSString *const kCompatStrictGadgets;

// Apply the `AMFI` launch-constraint string patch on iOS 16.x as well
// (upstream only does it on iOS 17.0+).
extern NSString *const kCompatForceAMFIPatch;

// Wait for the async stage-1 (asset download + trust cache + updatebrain)
// to finish before starting the exploit. Avoids the first-run race.
extern NSString *const kCompatWaitStage1;

// Verbose [compat] logging of every scan / offset / minos check.
extern NSString *const kCompatVerboseLog;

// Test alongside another rootless jailbreak (Dopamine): never create, replace
// or remove /var/jb or /var/jb/lunch, and never repoint launchd at /var/jb.
extern NSString *const kCompatProtectVarJB;

#pragma mark - Preferences

BOOL compatBool(NSString *key, BOOL fallback);
void compatSetBool(NSString *key, BOOL value);

// Default value used when a key was never written to NSUserDefaults.
BOOL compatDefaultFor(NSString *key);

// YES for iOS 16.0.0 ... 16.4.1 (the experimental tier).
BOOL compatIsLegacyiOS16(void);

// YES when /var/jb exists but was not installed by nathanlr (typically an
// active Dopamine rootless prefix). Bootstrapping or debootstrapping such a
// prefix would destroy the other jailbreak, so those actions are refused.
BOOL compatForeignVarJB(void);

// kCompatProtectVarJB with its default (on when compatForeignVarJB() is YES).
BOOL compatProtectVarJB(void);

// Current OS version as "16.0.3".
NSString *compatDeviceVersionString(void);

// NSLog(@"[compat] " ...) but only when kCompatVerboseLog is enabled.
void compatLog(NSString *format, ...) NS_FORMAT_FUNCTION(1, 2);

#pragma mark - Diagnostics

// "16.1.0" for a Mach-O, or nil when the file cannot be parsed.
NSString *compatMachoMinOS(NSString *path);
NSString *compatMachoMinOSBinary(NSString *xpcDir, NSString *binaryName);

// Multi-line, side-effect free report: OS/build, jailbreak layout,
// helper binaries + their minos, PAC gadgets and launchd string offsets.
NSString *compatPreflightReport(void);

// Same report, printed to NSLog and to the Jailbreak tab log.
void compatPrintPreflight(void);

#endif /* CompatPrefs_h */
