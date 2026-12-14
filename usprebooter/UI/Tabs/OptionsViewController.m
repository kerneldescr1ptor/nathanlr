//
//  OptionsViewController.m
//  nathanlr (Objective-C port of OptionsViewController.swift)
//

#import "OptionsViewController.h"
#import "AboutViewController.h"
#import "TDRootViewController.h"
#import "Logger.h"
#import "CompatPrefs.h"
#import "util.h"
#import "troller.h"

extern NSString *executablePathForPID(pid_t pid);
extern int reboot3(uint64_t flags);

static const NSInteger kCompatSection = 1;

@interface OptionsViewController ()
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) NSMutableArray<NSMutableArray<NSString *> *> *tableData;
@property (nonatomic, strong) NSArray<NSString *> *compatSwitchTitles;
@property (nonatomic, strong) NSArray<NSString *> *compatSwitchKeys;
@property (nonatomic, strong) NSArray<NSString *> *compatActionTitles;
@end

@implementation OptionsViewController

- (void)viewDidLoad {
    [super viewDidLoad];

    self.view.backgroundColor = [UIColor systemBackgroundColor];
    self.title = @"Options/Credits";

    self.compatSwitchTitles = @[
        @"Diagnostics only (scan, don't patch launchd)",
        @"Safe launchd redirect",
        @"Strict gadget preflight",
        @"Force AMFI patch on iOS 16.x",
        @"Wait for stage-1 asset / trust cache",
        @"Verbose exploit log",
        @"Protect /var/jb (test next to Dopamine)",
    ];
    self.compatSwitchKeys = @[
        kCompatDiagnosticsOnly,
        kCompatSafeLaunchdPatch,
        kCompatStrictGadgets,
        kCompatForceAMFIPatch,
        kCompatWaitStage1,
        kCompatVerboseLog,
        kCompatProtectVarJB,
    ];
    self.compatActionTitles = @[
        @"Run compatibility preflight",
        @"Reset UpdateBrainService cache",
        @"Reset compatibility defaults",
    ];

    NSMutableArray<NSString *> *mainRows = [@[@"About/Credits", @"Reboot Userspace"] mutableCopy];
    self.tableData = [NSMutableArray arrayWithObjects:
                      mainRows,
                      [[self.compatSwitchTitles arrayByAddingObjectsFromArray:self.compatActionTitles] mutableCopy],
                      nil];

    self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStyleInsetGrouped];
    self.tableView.delegate = self;
    self.tableView.dataSource = self;
    self.tableView.contentInset = UIEdgeInsetsMake(0, 0, 40, 0);
    self.tableView.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.tableView];

    [NSLayoutConstraint activateConstraints:@[
        [self.tableView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.tableView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.tableView.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [self.tableView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];

    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *launchdPath = executablePathForPID(1);
    BOOL isLaunchd = [launchdPath isEqualToString:@"/sbin/launchd"];

    if (launchdPath && !isLaunchd) {
        [self.tableData[0] addObjectsFromArray:@[@"Reboot", @"Respring", @"Enter Safe Mode", @"UICache"]];
    }

    if (isLaunchd) {
        if ([fm fileExistsAtPath:@"/var/jb/.installed_nathanlr"]) {
            [self.tableData[0] addObject:@"Remove Jailbreak"];
        }
    } else {
        [self.tableData[0] addObject:@"Toggle Jailbreak Hide State"];
    }

    if ([fm fileExistsAtPath:@"/var/jb/.procursus_strapped"]) {
        if ([fm fileExistsAtPath:@"/var/jb/basebins/appstorehelper.dylib"]) {
            [self.tableData[0] addObject:@"App Injection"];
        }
        if (isLaunchd) {
            [self.tableData[0] addObject:@"Toggle Safe Mode"];
        }
    }

    [self.tableView reloadData];
}

#pragma mark - Table view

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return (NSInteger)self.tableData.count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)self.tableData[section].count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == kCompatSection) {
        return @"iOS 16.0 – 16.4.1 Compatibility";
    }
    return nil;
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section == kCompatSection) {
        return @"Experimental tier: the exploit relies on dyld/launchd gadget layouts that were only validated on 16.5.1–16.6.1 and 17.0. Use the preflight before patching launchd, and press Bootstrap before Jailbreak. If /var/jb belongs to Dopamine, leave \"Protect /var/jb\" on: diagnostics will scan without creating, changing or removing anything in that prefix, and launchd will not be patched.";
    }
    return nil;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSString *reuseIdentifier = @"Cell";
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:reuseIdentifier];
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    cell.accessoryType = UITableViewCellAccessoryNone;

    NSString *title = self.tableData[indexPath.section][indexPath.row];
    cell.textLabel.text = title;
    cell.textLabel.numberOfLines = 0;

    if (indexPath.section == kCompatSection && indexPath.row < (NSInteger)self.compatSwitchKeys.count) {
        NSString *key = self.compatSwitchKeys[indexPath.row];
        UISwitch *toggle = [[UISwitch alloc] init];
        toggle.on = compatBool(key, compatDefaultFor(key));
        toggle.tag = indexPath.row;
        [toggle addTarget:self action:@selector(compatSwitchChanged:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = toggle;
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        cell.textLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
    } else if (indexPath.section == kCompatSection) {
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }

    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    NSString *cellText = self.tableData[indexPath.section][indexPath.row];

    if (indexPath.section == kCompatSection) {
        if (indexPath.row < (NSInteger)self.compatSwitchKeys.count) {
            // Tapping the row flips the switch, which is easier than hitting the knob.
            UITableViewCell *cell = [tableView cellForRowAtIndexPath:indexPath];
            UISwitch *toggle = (UISwitch *)cell.accessoryView;
            [toggle setOn:!toggle.isOn animated:YES];
            [self compatSwitchChanged:toggle];
        } else if ([cellText isEqualToString:@"Run compatibility preflight"]) {
            [self runCompatibilityPreflight];
        } else if ([cellText isEqualToString:@"Reset UpdateBrainService cache"]) {
            [self confirmResetAssetCache];
        } else if ([cellText isEqualToString:@"Reset compatibility defaults"]) {
            [self resetCompatibilityDefaults];
        }
        [tableView deselectRowAtIndexPath:indexPath animated:YES];
        return;
    }

    if ([cellText isEqualToString:@"About/Credits"]) {
        AboutViewController *aboutView = [[AboutViewController alloc] init];
        UINavigationController *navController = [[UINavigationController alloc] initWithRootViewController:aboutView];
        [self presentViewController:navController animated:YES completion:nil];
    } else if ([cellText isEqualToString:@"Respring"]) {
        respring();
        exit(0);
    } else if ([cellText isEqualToString:@"App Injection"]) {
        TDRootViewController *apView = [[TDRootViewController alloc] init];
        UINavigationController *navController = [[UINavigationController alloc] initWithRootViewController:apView];
        [self presentViewController:navController animated:YES completion:nil];
    } else if ([cellText isEqualToString:@"Reboot Userspace"]) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Reboot Userspace?"
                                                                       message:@"Are you sure you want to reboot userspace?"
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"No" style:UIAlertActionStyleCancel handler:nil]];
        [alert addAction:[UIAlertAction actionWithTitle:@"Yes" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
            int ret = reboot3(0x2000000000000000ULL);
            if (ret != 0) {
                userspaceReboot();
            }
        }]];
        [self presentViewController:alert animated:YES completion:nil];
    } else if ([cellText isEqualToString:@"Reboot"]) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Reboot?"
                                                                       message:@"Are you sure you want to reboot?"
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"No" style:UIAlertActionStyleCancel handler:nil]];
        [alert addAction:[UIAlertAction actionWithTitle:@"Yes" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
            reboot3(0x8000000000000000ULL);
        }]];
        [self presentViewController:alert animated:YES completion:nil];
    } else if ([cellText isEqualToString:@"UICache"]) {
        spawnRoot(@"/var/jb/usr/bin/uicache", @[@"-a"], nil, nil, nil);
    } else if ([cellText isEqualToString:@"Toggle Jailbreak Hide State"]) {
        [self hideUnhideJB];
    } else if ([cellText isEqualToString:@"Enter Safe Mode"]) {
        crashSpringBoard();
        exit(0);
    } else if ([cellText isEqualToString:@"Toggle Safe Mode"]) {
        NSString *path = @"/var/mobile/.eksafemode";
        NSFileManager *fm = [NSFileManager defaultManager];
        NSString *message = @"";
        if ([fm fileExistsAtPath:path]) {
            [fm removeItemAtPath:path error:nil];
            message = @"Safe Mode Disabled";
        } else {
            [fm createFileAtPath:path contents:nil attributes:nil];
            message = @"Safe Mode Enabled";
        }
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Safe Mode"
                                                                       message:message
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
    } else if ([cellText isEqualToString:@"Remove Jailbreak"]) {
        [self removeJailbreak];
    }

    [tableView deselectRowAtIndexPath:indexPath animated:YES];
}

#pragma mark - Compatibility toggles

- (void)compatSwitchChanged:(UISwitch *)sender {
    if (sender.tag < 0 || sender.tag >= (NSInteger)self.compatSwitchKeys.count) return;

    NSString *key = self.compatSwitchKeys[(NSUInteger)sender.tag];
    compatSetBool(key, sender.isOn);
    NSLog(@"[compat] toggle %@ = %@", key, sender.isOn ? @"on" : @"off");

    if ([key isEqualToString:kCompatDiagnosticsOnly] && sender.isOn) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Diagnostics mode"
                                                                       message:@"The exploit will run its scans and stop before the launchd patch, so the jailbreak will not be applied. The report appears in the Jailbreak tab."
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
    } else if ([key isEqualToString:kCompatForceAMFIPatch] && sender.isOn) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"AMFI patch on iOS 16"
                                                                       message:@"Upstream only applies this patch on iOS 17.0+. Enable it only if launchd panics instead of starting /var/jb/lunch."
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
    } else if ([key isEqualToString:kCompatProtectVarJB] && !sender.isOn && compatForeignVarJB()) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Protect /var/jb is off"
                                                                       message:@"This /var/jb was not installed by nathanlr (Dopamine). With protection off, Bootstrap would replace it and Jailbreak would repoint launchd at it. Keep this on unless you intend to remove the other jailbreak."
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
    }
}

- (void)runCompatibilityPreflight {
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        compatPrintPreflight();
        dispatch_async(dispatch_get_main_queue(), ^{
            UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Preflight finished"
                                                                           message:@"The report was written to the Jailbreak tab log."
                                                                    preferredStyle:UIAlertControllerStyleAlert];
            [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
            [self presentViewController:alert animated:YES completion:nil];
        });
    });
}

- (void)confirmResetAssetCache {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Reset UpdateBrainService cache"
                                                                   message:@"Delete the downloaded asset and .TrustCache? The next launch will download it again."
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Delete" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        NSFileManager *fm = [NSFileManager defaultManager];
        NSString *documents = [fm URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].lastObject.path;
        [fm removeItemAtPath:[documents stringByAppendingPathComponent:@"UpdateBrainService.zip"] error:nil];
        [fm removeItemAtPath:[documents stringByAppendingPathComponent:@"AssetData"] error:nil];
        [fm removeItemAtPath:@"/var/db/com.apple.xpc.roleaccountd.staging/exec/com.apple.MobileSoftwareUpdate.UpdateBrainService.xpc" error:nil];

        UIAlertController *done = [UIAlertController alertControllerWithTitle:@"Cache cleared"
                                                                      message:@"Relaunch the app so stage-1 can be downloaded again."
                                                               preferredStyle:UIAlertControllerStyleAlert];
        [done addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:done animated:YES completion:nil];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)resetCompatibilityDefaults {
    for (NSString *key in self.compatSwitchKeys) {
        [[NSUserDefaults standardUserDefaults] removeObjectForKey:key];
    }
    [[NSUserDefaults standardUserDefaults] synchronize];
    [self.tableView reloadData];
}

#pragma mark - Actions

- (void)removeJailbreak {
    UIAlertController *alertController = [UIAlertController alertControllerWithTitle:@"Remove Jailbreak"
                                                                             message:@"Are you sure you want to remove the jailbreak?"
                                                                      preferredStyle:UIAlertControllerStyleAlert];

    [alertController addAction:[UIAlertAction actionWithTitle:@"Yes" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        NSString *bundlePath = [[NSBundle mainBundle] bundlePath];
        NSString *binaryPath = [bundlePath stringByAppendingPathComponent:@"NathanLR"];
        spawnRoot(binaryPath, @[@"--debootstrap"], nil, nil, nil);
        UIApplication *app = [UIApplication sharedApplication];
        SEL suspend = NSSelectorFromString(@"suspend");
        if ([app respondsToSelector:suspend]) {
            [app performSelector:suspend];
        }
        exit(0);
    }]];
    [alertController addAction:[UIAlertAction actionWithTitle:@"No" style:UIAlertActionStyleCancel handler:nil]];

    [self presentViewController:alertController animated:YES completion:nil];
}

- (void)hideUnhideJB {
    NSString *bundlePath = [[NSBundle mainBundle] bundlePath];
    NSString *binaryPath = [bundlePath stringByAppendingPathComponent:@"NathanLR"];
    spawnRoot(binaryPath, @[@"--hideJB"], nil, nil, nil);

    UIAlertController *alertController = [UIAlertController alertControllerWithTitle:@"Respring?"
                                                                             message:@"Would you like to respring?\nWeird issues might happen if you don't."
                                                                      preferredStyle:UIAlertControllerStyleAlert];

    [alertController addAction:[UIAlertAction actionWithTitle:@"Yes" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        respring();
        exit(0);
    }]];
    [alertController addAction:[UIAlertAction actionWithTitle:@"No" style:UIAlertActionStyleCancel handler:nil]];

    [self presentViewController:alertController animated:YES completion:nil];
}

@end
