//
//  JailbreakViewController.m
//  nathanlr (Objective-C port of JailbreakViewController.swift)
//

#import "JailbreakViewController.h"
#import "Design.h"
#import "util.h"
#import "troller.h"
#import "Exploits/DopamineBackend/DopamineBackend.h"

extern bool isSupported(void);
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

    jbButton *button = nil;
    if (!isSupported()) {
        button = [[jbButton alloc] initWithState:ButtonStateUnsupported];
    } else if (dopamineBackendBootstrapPresent()) {
        // A bootstrap exists. Tapping the button performs the real jbserver
        // check-in; the label only becomes "Jailbroken" after Dopamine
        // answers and nathanlr's support files are installed.
        button = [[jbButton alloc] initWithState:ButtonStateBootstrap];
    } else {
        button = [[jbButton alloc] initWithState:ButtonStateOpenDopamine];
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
    NSString *supportLine = @"Supported: iOS 16.0 - 16.6.1 on A12+ (Dopamine range)";
    if (appVersion) {
        [[Logger shared] logWithType:LogTypeName
                            subTitle:[NSString stringWithFormat:@"%@\nApp Version: %@", supportLine, appVersion]];
    } else {
        [[Logger shared] logWithType:LogTypeName subTitle:supportLine];
    }
    [[Logger shared] logWithType:LogTypeName
                        subTitle:@"Modified build: the kernel exploit, PAC bypass and launchd hook come from Dopamine. Install and run Dopamine first; this app then installs nathanlr's support files into its bootstrap."];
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
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        if (!dopamineBackendActive()) {
            dispatch_async(dispatch_get_main_queue(), ^{
                dopamineBackendOpen();
            });
            [[Logger shared] logWithType:LogTypeWarning
                                subTitle:@"Dopamine is not active. Run Dopamine's jailbreak, return here, then tap Bootstrap."];
            dispatch_async(dispatch_get_main_queue(), ^{
                [button updateButtonState:dopamineBackendBootstrapPresent()
                                           ? ButtonStateBootstrap
                                           : ButtonStateOpenDopamine];
            });
            return;
        }

        [[Logger shared] logWithType:LogTypeSuccess
                            subTitle:@"Dopamine backend is active."];

        if (dopamineBackendExtrasInstalled()) {
            dispatch_async(dispatch_get_main_queue(), ^{
                [[Logger shared] logWithType:LogTypeSuccess
                                    subTitle:@"nathanlr support files are already installed."];
                [button updateButtonState:ButtonStateJailbroken];
            });
            return;
        }

        [[Logger shared] logWithType:LogTypeStandard
                            subTitle:@"Installing nathanlr support files into Dopamine's bootstrap..."];
        NSString *executablePath = [[NSBundle mainBundle] executablePath];
        int status = spawnRoot(executablePath, @[@"--dopamine-bootstrap"], nil, nil, nil);

        dispatch_async(dispatch_get_main_queue(), ^{
            if (status == 0) {
                showNonDefaultSystemApps();
                [[Logger shared] logWithType:LogTypeSuccess
                                    subTitle:@"nathanlr support files installed into Dopamine's bootstrap."];
                [button updateButtonState:ButtonStateJailbroken];
            } else {
                [[Logger shared] logWithType:LogTypeError
                                    subTitle:[NSString stringWithFormat:@"Installation failed (exit %d). Check that Dopamine's bootstrap is healthy and try again.", status]];
                [button updateButtonState:ButtonStateBootstrap];
            }
        });
    });
}

- (void)bButtonDidFinishAction:(jbButton *)button {
    [self jbButtonDidFinishAction:button];
}

@end
