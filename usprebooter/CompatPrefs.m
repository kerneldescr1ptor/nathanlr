//
//  CompatPrefs.m
//  nathanlr
//
//  Implementation of the iOS 16.0 - 16.4.1 compatibility toggles and of the
//  side-effect free preflight report.
//

#import "CompatPrefs.h"
#import "Logger.h"

#import <mach-o/loader.h>
#import <mach-o/fat.h>
#import <sys/mman.h>
#import <sys/stat.h>
#import <sys/sysctl.h>
#import <sys/utsname.h>
#import <unistd.h>
#import <stdlib.h>
#import <limits.h>
#import <stdarg.h>

// Defined in runPac.m (gadget scans) and Header.h.
extern uintptr_t brX8Address, changeLRAddress, paciaAddress;
extern NSDictionary *offsets;

NSString *const kCompatDiagnosticsOnly  = @"compat.diagnosticsOnly";
NSString *const kCompatSafeLaunchdPatch = @"compat.safeLaunchdPatch";
NSString *const kCompatStrictGadgets    = @"compat.strictGadgetCheck";
NSString *const kCompatForceAMFIPatch   = @"compat.forceAMFIPatch";
NSString *const kCompatWaitStage1       = @"compat.waitForStage1";
NSString *const kCompatVerboseLog       = @"compat.verboseLog";
NSString *const kCompatProtectVarJB     = @"compat.protectVarJB";

#pragma mark - Preferences

BOOL compatBool(NSString *key, BOOL fallback)
{
    id value = [[NSUserDefaults standardUserDefaults] objectForKey:key];
    if (!value) return fallback;
    return [value boolValue];
}

void compatSetBool(NSString *key, BOOL value)
{
    [[NSUserDefaults standardUserDefaults] setBool:value forKey:key];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

BOOL compatDefaultFor(NSString *key)
{
    if ([key isEqualToString:kCompatSafeLaunchdPatch]) return YES;
    if ([key isEqualToString:kCompatStrictGadgets])    return YES;
    if ([key isEqualToString:kCompatVerboseLog])       return YES;
    if ([key isEqualToString:kCompatWaitStage1])       return compatIsLegacyiOS16();
    if ([key isEqualToString:kCompatProtectVarJB])     return compatForeignVarJB();
    return NO;
}

BOOL compatIsLegacyiOS16(void)
{
    NSOperatingSystemVersion v = NSProcessInfo.processInfo.operatingSystemVersion;
    if (v.majorVersion != 16) return NO;
    if (v.minorVersion < 4) return YES;
    return (v.minorVersion == 4 && v.patchVersion <= 1);
}

NSString *compatDeviceVersionString(void)
{
    NSOperatingSystemVersion v = NSProcessInfo.processInfo.operatingSystemVersion;
    return [NSString stringWithFormat:@"%ld.%ld.%ld",
            (long)v.majorVersion, (long)v.minorVersion, (long)v.patchVersion];
}

BOOL compatForeignVarJB(void)
{
    struct stat st;
    if (lstat("/var/jb", &st) != 0) return NO;

    // nathanlr always drops this marker at the end of --bootstrap.
    if ([[NSFileManager defaultManager] fileExistsAtPath:@"/var/jb/.installed_nathanlr"]) {
        return NO;
    }
    return YES;
}

BOOL compatProtectVarJB(void)
{
    return compatBool(kCompatProtectVarJB, compatDefaultFor(kCompatProtectVarJB));
}

void compatLog(NSString *format, ...)
{
    if (!compatBool(kCompatVerboseLog, compatDefaultFor(kCompatVerboseLog))) return;

    va_list args;
    va_start(args, format);
    NSString *message = [[NSString alloc] initWithFormat:format arguments:args];
    va_end(args);
    NSLog(@"[compat] %@", message);
}

#pragma mark - Mach-O minos

static NSString *minOSFromMachOHeader(const uint8_t *base, size_t size)
{
    if (!base || size < sizeof(struct mach_header_64)) return nil;

    const struct mach_header_64 *mh = (const struct mach_header_64 *)base;
    if (mh->magic != MH_MAGIC_64) return nil;

    const uint8_t *cursor = base + sizeof(struct mach_header_64);
    const uint8_t *end = base + size;

    for (uint32_t i = 0; i < mh->ncmds; i++) {
        if (cursor + sizeof(struct load_command) > end) return nil;

        const struct load_command *lc = (const struct load_command *)cursor;
        if (lc->cmdsize < sizeof(struct load_command)) return nil;
        if (cursor + lc->cmdsize > end) return nil;

        if (lc->cmd == LC_BUILD_VERSION &&
            lc->cmdsize >= sizeof(struct build_version_command)) {
            const struct build_version_command *bv = (const struct build_version_command *)cursor;
            return [NSString stringWithFormat:@"%u.%u.%u",
                    bv->minos >> 16, (bv->minos >> 8) & 0xFF, bv->minos & 0xFF];
        }
        if (lc->cmd == LC_VERSION_MIN_IPHONEOS &&
            lc->cmdsize >= sizeof(struct version_min_command)) {
            const struct version_min_command *vm = (const struct version_min_command *)cursor;
            return [NSString stringWithFormat:@"%u.%u.%u",
                    vm->version >> 16, (vm->version >> 8) & 0xFF, vm->version & 0xFF];
        }

        cursor += lc->cmdsize;
    }
    return nil;
}

static NSString *minOSFromMappedFile(const uint8_t *base, size_t size)
{
    if (!base || size < 8) return nil;

    uint32_t magic = *(const uint32_t *)base;
    if (magic == MH_MAGIC_64) {
        return minOSFromMachOHeader(base, size);
    }

    if (magic == FAT_MAGIC || magic == FAT_CIGAM) {
        BOOL swapped = (magic == FAT_CIGAM);
        const struct fat_header *fh = (const struct fat_header *)base;
        uint32_t nArch = swapped ? OSSwapInt32(fh->nfat_arch) : fh->nfat_arch;
        const struct fat_arch *arch = (const struct fat_arch *)(base + sizeof(struct fat_header));

        for (uint32_t i = 0; i < nArch; i++) {
            if ((const uint8_t *)(arch + i + 1) > base + size) return nil;

            cpu_type_t cputype = swapped ? (cpu_type_t)OSSwapInt32(arch[i].cputype) : arch[i].cputype;
            uint32_t offset = swapped ? OSSwapInt32(arch[i].offset) : arch[i].offset;
            uint32_t sliceSize = swapped ? OSSwapInt32(arch[i].size) : arch[i].size;

            if (cputype != CPU_TYPE_ARM64) continue;
            if ((size_t)offset + sliceSize > size) continue;

            NSString *result = minOSFromMachOHeader(base + offset, sliceSize);
            if (result) return result;
        }
    }
    return nil;
}

NSString *compatMachoMinOS(NSString *path)
{
    if (path.length == 0) return nil;

    int fd = open(path.fileSystemRepresentation, O_RDONLY);
    if (fd < 0) return nil;

    struct stat st;
    if (fstat(fd, &st) != 0 || st.st_size < 32) {
        close(fd);
        return nil;
    }

    void *map = mmap(NULL, (size_t)st.st_size, PROT_READ, MAP_PRIVATE, fd, 0);
    close(fd);
    if (map == MAP_FAILED) return nil;

    NSString *result = minOSFromMappedFile(map, (size_t)st.st_size);
    munmap(map, (size_t)st.st_size);
    return result;
}

NSString *compatMachoMinOSBinary(NSString *xpcDir, NSString *binaryName)
{
    if (xpcDir.length == 0 || binaryName.length == 0) return nil;
    return compatMachoMinOS([xpcDir stringByAppendingPathComponent:binaryName]);
}

#pragma mark - Preflight report

static NSString *compatPathState(NSString *path)
{
    struct stat st;
    if (lstat(path.fileSystemRepresentation, &st) != 0) return @"missing";

    if (S_ISLNK(st.st_mode)) {
        char target[PATH_MAX] = {0};
        ssize_t n = readlink(path.fileSystemRepresentation, target, sizeof(target) - 1);
        if (n <= 0) return @"symlink (unreadable)";
        return [NSString stringWithFormat:@"symlink -> %s", target];
    }
    if (S_ISDIR(st.st_mode)) return @"directory";
    return @"file";
}

static NSString *compatGadgetString(uintptr_t address)
{
    if (!address) return @"NOT FOUND";
    return [NSString stringWithFormat:@"0x%016lx", (unsigned long)address];
}

static NSString *compatToggleSummary(void)
{
    return [NSString stringWithFormat:
            @"diag=%@ safeLaunchd=%@ strict=%@ forceAMFI=%@ waitStage1=%@ verbose=%@ protectVarJB=%@",
            compatBool(kCompatDiagnosticsOnly,  compatDefaultFor(kCompatDiagnosticsOnly))  ? @"on" : @"off",
            compatBool(kCompatSafeLaunchdPatch, compatDefaultFor(kCompatSafeLaunchdPatch)) ? @"on" : @"off",
            compatBool(kCompatStrictGadgets,    compatDefaultFor(kCompatStrictGadgets))    ? @"on" : @"off",
            compatBool(kCompatForceAMFIPatch,   compatDefaultFor(kCompatForceAMFIPatch))   ? @"on" : @"off",
            compatBool(kCompatWaitStage1,       compatDefaultFor(kCompatWaitStage1))       ? @"on" : @"off",
            compatBool(kCompatVerboseLog,       compatDefaultFor(kCompatVerboseLog))       ? @"on" : @"off",
            compatProtectVarJB() ? @"on" : @"off"];
}

NSString *compatPreflightReport(void)
{
    NSMutableArray<NSString *> *lines = [NSMutableArray array];

    NSOperatingSystemVersion v = NSProcessInfo.processInfo.operatingSystemVersion;
    char osBuild[64] = {0};
    size_t osBuildLen = sizeof(osBuild) - 1;
    sysctlbyname("kern.osversion", osBuild, &osBuildLen, NULL, 0);

    struct utsname machineInfo;
    uname(&machineInfo);

    NSString *deviceVersion = [NSString stringWithFormat:@"%ld.%ld.%ld",
                               (long)v.majorVersion, (long)v.minorVersion, (long)v.patchVersion];

    [lines addObject:[NSString stringWithFormat:@"iOS %@ (%s) on %s", deviceVersion, osBuild, machineInfo.machine]];
    [lines addObject:[NSString stringWithFormat:@"experimental 16.0-16.4.1 tier: %@",
                      compatIsLegacyiOS16() ? @"yes" : @"no"]];
    [lines addObject:[NSString stringWithFormat:@"foreign /var/jb (Dopamine?): %@",
                      compatForeignVarJB() ? @"yes" : @"no"]];
    [lines addObject:[NSString stringWithFormat:@"/var/jb write protection: %@",
                      compatProtectVarJB() ? @"on (test mode: launchd not patched, /var/jb untouched)"
                                           : @"off"]];
    [lines addObject:[NSString stringWithFormat:@"toggles: %@", compatToggleSummary()]];
    [lines addObject:@""];

    // Jailbreak layout ------------------------------------------------------
    NSString *documents = [NSFileManager.defaultManager
                           URLsForDirectory:NSDocumentDirectory
                           inDomains:NSUserDomainMask].lastObject.path;

    NSString *fakedPath = @"/var/jb/System/Library/SysBins/faked";
    [lines addObject:[NSString stringWithFormat:@"/var/jb: %@", compatPathState(@"/var/jb")]];
    [lines addObject:[NSString stringWithFormat:@"faked: %@ (minos %@)",
                      compatPathState(fakedPath), compatMachoMinOS(fakedPath) ?: @"?"]];

    char lunchResolved[PATH_MAX] = {0};
    BOOL lunchOK = realpath("/var/jb/lunch", lunchResolved) != NULL;
    if (lunchOK) {
        [lines addObject:[NSString stringWithFormat:@"/var/jb/lunch: %@ (resolves to %s)",
                          compatPathState(@"/var/jb/lunch"), lunchResolved]];
        [lines addObject:[NSString stringWithFormat:@"/var/jb/lunch executable: %@",
                          access(lunchResolved, X_OK) == 0 ? @"yes" : @"NO"]];
    } else {
        [lines addObject:[NSString stringWithFormat:@"/var/jb/lunch: %@ (DANGLING - press Bootstrap first)",
                          compatPathState(@"/var/jb/lunch")]];
    }
    [lines addObject:@""];

    // Helper binaries ------------------------------------------------------
    NSString *stagingDir = @"/var/db/com.apple.xpc.roleaccountd.staging/exec";
    NSString *dtXPC = @"/System/Library/PrivateFrameworks/DVTInstrumentsFoundation.framework/XPCServices/com.apple.dt.instruments.dtsecurity.xpc";
    NSString *dtBinary = [dtXPC stringByAppendingPathComponent:@"com.apple.dt.instruments.dtsecurity"];
    [lines addObject:[NSString stringWithFormat:@"dtsecurity.xpc: %@", compatPathState(dtXPC)]];
    [lines addObject:[NSString stringWithFormat:@"dtsecurity binary: %@ (minos %@)",
                      compatPathState(dtBinary), compatMachoMinOS(dtBinary) ?: @"?"]];

    NSString *ubXPC = [stagingDir stringByAppendingPathComponent:@"com.apple.MobileSoftwareUpdate.UpdateBrainService.xpc"];
    NSString *ubBinary = [ubXPC stringByAppendingPathComponent:@"com.apple.MobileSoftwareUpdate.UpdateBrainService"];
    [lines addObject:[NSString stringWithFormat:@"staging dir: %@", compatPathState(stagingDir)]];
    [lines addObject:[NSString stringWithFormat:@"staged updatebrain.xpc: %@", compatPathState(ubXPC)]];

    NSString *ubMinOS = compatMachoMinOS(ubBinary);
    if (ubMinOS) {
        NSString *verdict = [ubMinOS compare:deviceVersion options:NSNumericSearch] == NSOrderedDescending
                          ? @"NEWER THAN OS - dyld may refuse to spawn it"
                          : @"ok";
        [lines addObject:[NSString stringWithFormat:@"staged updatebrain minos: %@ (device %@) - %@",
                          ubMinOS, deviceVersion, verdict]];
    } else {
        [lines addObject:@"staged updatebrain minos: unknown (binary missing)"];
    }

    NSString *trustCache = [documents stringByAppendingPathComponent:@"AssetData/.TrustCache"];
    NSString *cachedZip = [documents stringByAppendingPathComponent:@"UpdateBrainService.zip"];
    [lines addObject:[NSString stringWithFormat:@"asset trust cache: %@", compatPathState(trustCache)]];
    [lines addObject:[NSString stringWithFormat:@"cached asset zip: %@", compatPathState(cachedZip)]];
    [lines addObject:@""];

    // Gadgets / offsets ----------------------------------------------------
    [lines addObject:@"PAC gadgets:"];
    [lines addObject:[NSString stringWithFormat:@"  br x8 (libswiftDistributed)   = %@", compatGadgetString(brX8Address)]];
    [lines addObject:[NSString stringWithFormat:@"  pacia x16,x17 (malloc zone)   = %@", compatGadgetString(paciaAddress)]];
    [lines addObject:[NSString stringWithFormat:@"  mov x30,x1 (dispatch_debug)   = %@", compatGadgetString(changeLRAddress)]];
    [lines addObject:@""];

    NSNumber *launchdOffset = offsets[@"/sbin/launchd"];
    NSNumber *amfiOffset = offsets[@"AMFI"];
    if (offsets) {
        [lines addObject:[NSString stringWithFormat:@"launchd \"/sbin/launchd\" offset: %@",
                          launchdOffset ? [NSString stringWithFormat:@"0x%lx", launchdOffset.unsignedLongValue]
                                        : @"NOT FOUND (patching launchd must be skipped)"]];
        [lines addObject:[NSString stringWithFormat:@"launchd \"AMFI\" offset: %@",
                          amfiOffset ? [NSString stringWithFormat:@"0x%lx", amfiOffset.unsignedLongValue]
                                     : @"not present"]];
    } else {
        [lines addObject:@"launchd string offsets: not scanned yet (PID 1 is not /sbin/launchd?)"];
    }

    return [lines componentsJoinedByString:@"\n"];
}

void compatPrintPreflight(void)
{
    NSString *report = compatPreflightReport();
    NSLog(@"[compat] preflight:\n%@", report);

    NSArray<NSString *> *lines = [report componentsSeparatedByString:@"\n"];
    dispatch_async(dispatch_get_main_queue(), ^{
        Logger *logger = [Logger shared];
        [logger logWithType:LogTypeName subTitle:@"Compatibility preflight"];
        for (NSString *line in lines) {
            [logger logWithType:LogTypeStandard subTitle:line];
        }
    });
}
