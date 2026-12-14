//
//  JailbreakViewController.m
//  nathanlr (Objective-C port of JailbreakViewController.swift)
//

#import "JailbreakViewController.h"
#import "Design.h"
#import "util.h"
#import "troller.h"
#import "CompatPrefs.h"

extern bool isSupported(void);
extern char *return_boot_manifest_hash_main(void);
extern NSString *executablePathForPID(pid_t pid);
extern void runPacBrute(void (^completion)(void));
extern int ensure_755(const char *path);
extern NSError *showNonDefaultSystemApps(void);

@interface JailbreakViewController ()
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, copy) NSString *cellReuseIdentifier;
@end

@implementation JailbreakViewController

- (void)viewDidLoad {
    [super viewDidLoad];

    self.cellReuseIdentifier = @"Cell";
    self.view.backgroundColor = [UIColor systemBackgroundColor];

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.tableView.translatesAutoresizingMaskIntoConstraints = NO;
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    [self.tableView registerClass:[CustomTableViewCell class] forCellReuseIdentifier:self.cellReuseIdentifier];
    [self.view addSubview:self.tableView];

    UIToolbar *toolbar = [[UIToolbar alloc] initWithFrame:CGRectMake(0, 0, 100, 44.0)];
    toolbar.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:toolbar];

    CGFloat toolbarHeight = 70;

    char *hashPointer = return_boot_manifest_hash_main();
    NSString *hash = hashPointer ? [NSString stringWithUTF8String:hashPointer] : @"";
    NSString *baseBinsPath = [NSString stringWithFormat:@"%@/jb/.installed_nathanlr", hash];

    jbButton *button = nil;
    if (!isSupported()) {
        button = [[jbButton alloc] initWithState:ButtonStateUnsupported];
    } else if (![[NSFileManager defaultManager] fileExistsAtPath:baseBinsPath]) {
        button = [[jbButton alloc] initWithState:ButtonStateBootstrap];
    } else {
        NSString *executablePath = executablePathForPID(1);
        if (executablePath && ![executablePath isEqualToString:@"/sbin/launchd"]) {
            button = [[jbButton alloc] initWithState:ButtonStateJailbroken];
        } else {
            button = [[jbButton alloc] initWithState:ButtonStateJailbreak];
        }
    }
    button.delegate = self;

    // Match the original bottom bar: the pill spans the whole surface of the
    // toolbar instead of sitting in the middle as a fixed 170x40 bar item.
    button.translatesAutoresizingMaskIntoConstraints = NO;
    [toolbar addSubview:button];

    [NSLayoutConstraint activateConstraints:@[
        [button.leadingAnchor constraintEqualToAnchor:toolbar.leadingAnchor constant:16],
        [button.trailingAnchor constraintEqualToAnchor:toolbar.trailingAnchor constant:-16],
        [button.topAnchor constraintEqualToAnchor:toolbar.topAnchor constant:8],
        [button.bottomAnchor constraintEqualToAnchor:toolbar.bottomAnchor constant:-8],
        [toolbar.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [toolbar.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [toolbar.bottomAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor],
        [toolbar.heightAnchor constraintEqualToConstant:toolbarHeight],
        [self.tableView.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [self.tableView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.tableView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.tableView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];

    self.tableView.contentInset = UIEdgeInsetsMake(0, 0, 80, 0);

    [Logger shared].delegate = self;

    NSString *appVersion = [[NSBundle mainBundle] infoDictionary][@"CFBundleShortVersionString"];
    if (appVersion) {
        [[Logger shared] logWithType:LogTypeName
                            subTitle:[NSString stringWithFormat:@"Supported Versions: 16.0 - 16.7 RC, 17.0\nApp Version: %@", appVersion]];
    } else {
        [[Logger shared] logWithType:LogTypeName subTitle:@"Supported Versions: 16.0 - 16.7 RC, 17.0"];
    }
    // 16.0 - 16.4.1 are allowed by isSupported() but were not validated on
    // hardware; tell the user rather than implying a tested jailbreak.
    [[Logger shared] logWithType:LogTypeName
                        subTitle:@"Note: 16.0 - 16.4.1 support is experimental and untested on hardware."];
    [self.tableView reloadData];
}

- (void)didAddNewLog {
    dispatch_async(dispatch_get_main_queue(), ^{
        [UIView transitionWithView:self.tableView
                          duration:0.3
                           options:UIViewAnimationOptionTransitionCrossDissolve
                        animations:^{
            [self.tableView reloadData];
            NSInteger count = (NSInteger)[Logger shared].data.count;
            if (count > 0) {
                NSIndexPath *indexPath = [NSIndexPath indexPathForRow:count - 1 inSection:0];
                [self.tableView scrollToRowAtIndexPath:indexPath atScrollPosition:UITableViewScrollPositionBottom animated:NO];
            }
        } completion:nil];
    });
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)[Logger shared].data.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    CustomTableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:self.cellReuseIdentifier forIndexPath:indexPath];
    [cell configureWithInfoLog:[Logger shared].data[indexPath.row]];
    return cell;
}

#pragma mark - JBButtonDelegate

- (void)jbButtonDidFinishAction:(jbButton *)button {
    [button updateButtonState:ButtonStateJailbreaking];
    __block BOOL completed = NO;
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        runPacBrute(^{
            completed = YES;
            ensure_755("/var/jb/var/mobile/Library/Preferences");
            showNonDefaultSystemApps();
            userspaceReboot();
        });
    });

    // Diagnostics mode / the /var/jb guard return without rebooting, so the
    // success completion never fires. Reset the button instead of leaving it
    // spinning forever.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(90 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (!completed) {
            [button updateButtonState:ButtonStateJailbreak];
        }
    });
}

- (void)bButtonDidFinishAction:(jbButton *)button {
    if (compatForeignVarJB()) {
        [button updateButtonState:ButtonStateJailbreak];
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Bootstrap refused"
                                                                       message:@"/var/jb was not installed by nathanlr (Dopamine). Bootstrapping would replace it and break the other jailbreak. Remove that jailbreak first if you really want nathanlr's own bootstrap."
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
        dispatch_async(dispatch_get_main_queue(), ^{
            [self presentViewController:alert animated:YES completion:nil];
        });
        return;
    }

    [button updateButtonState:ButtonStateBootstrapping];
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSString *bundlePath = [[NSBundle mainBundle] bundlePath];
        NSString *binaryPath = [bundlePath stringByAppendingPathComponent:@"NathanLR"];
        spawnRoot(binaryPath, @[@"--bootstrap"], nil, nil, nil);
        dispatch_async(dispatch_get_main_queue(), ^{
            [button updateButtonState:ButtonStateJailbreak];
        });
    });
}

@end
