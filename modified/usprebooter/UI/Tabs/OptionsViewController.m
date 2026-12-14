//
//  OptionsViewController.m
//  nathanlr (Objective-C port of OptionsViewController.swift)
//

#import "OptionsViewController.h"
#import "AboutViewController.h"
#import "TDRootViewController.h"
#import "util.h"
#import "troller.h"

extern NSString *executablePathForPID(pid_t pid);
extern int reboot3(uint64_t flags);

@interface OptionsViewController ()
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) NSMutableArray<NSMutableArray<NSString *> *> *tableData;
@end

@implementation OptionsViewController

- (void)viewDidLoad {
    [super viewDidLoad];

    self.view.backgroundColor = [UIColor systemBackgroundColor];
    self.title = @"Options/Credits";

    self.tableData = [NSMutableArray arrayWithObject:[@[@"About/Credits", @"Reboot Userspace"] mutableCopy]];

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
        if ([fm fileExistsAtPath:@"/var/jb/.procursus_strapped"]) {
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

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return (NSInteger)self.tableData.count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)self.tableData[section].count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSString *reuseIdentifier = @"Cell";
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:reuseIdentifier];
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    cell.accessoryType = UITableViewCellAccessoryNone;
    cell.textLabel.text = self.tableData[indexPath.section][indexPath.row];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    NSString *cellText = self.tableData[indexPath.section][indexPath.row];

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

#pragma mark - Actions

- (void)removeJailbreak {
    UIAlertController *alertController = [UIAlertController alertControllerWithTitle:@"Remove nathanlr support"
                                                                             message:@"This removes nathanlr's support marker and files. Dopamine's bootstrap and jailbreak are kept intact."
                                                                      preferredStyle:UIAlertControllerStyleAlert];

    [alertController addAction:[UIAlertAction actionWithTitle:@"Remove" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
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
