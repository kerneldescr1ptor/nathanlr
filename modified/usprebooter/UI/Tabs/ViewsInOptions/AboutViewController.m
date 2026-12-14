//
//  AboutViewController.m
//  nathanlr (Objective-C port of AboutViewController.swift)
//

#import "AboutViewController.h"
#import "LicensesViewController.h"
#import "Design.h"

static NSArray<CreditsPerson *> *CreditsData(void) {
    static NSArray<CreditsPerson *> *credits = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        credits = @[
            [[CreditsPerson alloc] initWithName:@"Nathan"
                                          role:@"NathanLR Dev"
                                        pfpURL:[NSURL URLWithString:@"https://github.com/verygenericname.png"]
                                    socialLink:[NSURL URLWithString:@"https://twitter.com/dedbeddedbed"]],
            [[CreditsPerson alloc] initWithName:@"Mineek"
                                          role:@"Main Serotonin dev"
                                        pfpURL:[NSURL URLWithString:@"https://github.com/mineek.png"]
                                    socialLink:[NSURL URLWithString:@"https://twitter.com/mineekdev"]],
            [[CreditsPerson alloc] initWithName:@"hrtowii/sacrosanctuary"
                                          role:@"2nd serotonin dev, jitterd"
                                        pfpURL:[NSURL URLWithString:@"https://github.com/hrtowii.png"]
                                    socialLink:[NSURL URLWithString:@"https://twitter.com/htrowii"]],
            [[CreditsPerson alloc] initWithName:@"DuyKhanhTran"
                                          role:@"Made 17.0 possible with launchd tfp, Contributed SpringBoard hooks and launchd hooks, LiveContainer Hooks, Trollstore JB Env"
                                        pfpURL:[NSURL URLWithString:@"https://github.com/khanhduytran0.png"]
                                    socialLink:[NSURL URLWithString:@"https://twitter.com/khanhduytran0"]],
            [[CreditsPerson alloc] initWithName:@"Samara"
                                          role:@"UI"
                                        pfpURL:[NSURL URLWithString:@"https://github.com/ssalggnikool.png"]
                                    socialLink:[NSURL URLWithString:@"https://twitter.com/ssaIggnikool"]],
            [[CreditsPerson alloc] initWithName:@"NSBedtime"
                                          role:@"launchd hax, helped out a ton!"
                                        pfpURL:[NSURL URLWithString:@"https://pbs.twimg.com/profile_images/1743473385235947520/exyLyEA5_400x400.jpg"]
                                    socialLink:nil],
            [[CreditsPerson alloc] initWithName:@"Nick Chan"
                                          role:@"Helped out a lot!"
                                        pfpURL:[NSURL URLWithString:@"https://github.com/asdfugil.png"]
                                    socialLink:[NSURL URLWithString:@"https://twitter.com/riscv64"]],
            [[CreditsPerson alloc] initWithName:@"Alfie CG"
                                          role:@"Lots of help, old exploit"
                                        pfpURL:[NSURL URLWithString:@"https://github.com/alfiecg24.png"]
                                    socialLink:[NSURL URLWithString:@"https://twitter.com/alfiecg_dev"]],
            [[CreditsPerson alloc] initWithName:@"haxi0"
                                          role:@"Added initial log"
                                        pfpURL:[NSURL URLWithString:@"https://github.com/haxi0.png"]
                                    socialLink:[NSURL URLWithString:@"https://haxi0.space/"]],
            [[CreditsPerson alloc] initWithName:@"tuancc"
                                          role:@"Roothide dpkg hook, forkfix, and advice"
                                        pfpURL:[NSURL URLWithString:@"https://github.com/roothider.png"]
                                    socialLink:[NSURL URLWithString:@"https://twitter.com/roothideDev"]],
            [[CreditsPerson alloc] initWithName:@"opa334"
                                          role:@"Several hooks from Dopamine, launchd server from Dopamine"
                                        pfpURL:[NSURL URLWithString:@"https://github.com/opa334.png"]
                                    socialLink:[NSURL URLWithString:@"https://twitter.com/opa334dev"]],
            [[CreditsPerson alloc] initWithName:@"timbovill"
                                          role:@"Icon"
                                        pfpURL:[NSURL URLWithString:@"https://avatar-cyan.vercel.app/api/pfp/858923165379199007/image?size=1024&format=jpeg"]
                                    socialLink:nil],
        ];
    });
    return credits;
}

@interface AboutViewController ()
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, copy) NSArray<NSString *> *sectionTitles;
@end

@implementation AboutViewController

- (void)viewDidLoad {
    [super viewDidLoad];

    self.title = @"About";
    self.sectionTitles = @[@"Credits", @"Acknowledgements"];

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleInsetGrouped];
    self.tableView.translatesAutoresizingMaskIntoConstraints = NO;
    self.tableView.delegate = self;
    self.tableView.dataSource = self;
    [self.view addSubview:self.tableView];

    [NSLayoutConstraint activateConstraints:@[
        [self.tableView.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [self.tableView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.tableView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.tableView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];

    UIBarButtonItem *closeButton = [[UIBarButtonItem alloc] initWithTitle:@"Close"
                                                                  style:UIBarButtonItemStylePlain
                                                                 target:self
                                                                 action:@selector(closeButtonTapped)];
    self.navigationItem.rightBarButtonItem = closeButton;
}

- (void)closeButtonTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return (NSInteger)self.sectionTitles.count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if ([self.sectionTitles[section] isEqualToString:@"Credits"]) {
        return (NSInteger)CreditsData().count;
    } else if ([self.sectionTitles[section] isEqualToString:@"Acknowledgements"]) {
        return 1;
    }
    return 0;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    return 40;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    return [[CustomSectionHeader alloc] initWithTitle:self.sectionTitles[section]];
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return self.sectionTitles[section];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSString *sectionTitle = self.sectionTitles[indexPath.section];

    if ([sectionTitle isEqualToString:@"Credits"]) {
        NSString *personCellIdentifier = @"PersonCell";
        PersonCell *personCell = [tableView dequeueReusableCellWithIdentifier:personCellIdentifier];
        if (!personCell) {
            personCell = [[PersonCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:personCellIdentifier];
        }

        CreditsPerson *developer = CreditsData()[indexPath.row];
        [personCell configureWithPerson:developer];
        UIImage *arrowImage = [UIImage systemImageNamed:@"arrow.up.forward"];
        if (arrowImage) {
            arrowImage = [arrowImage imageWithTintColor:[UIColor tertiaryLabelColor]
                                          renderingMode:UIImageRenderingModeAlwaysOriginal];
            personCell.accessoryView = [[UIImageView alloc] initWithImage:arrowImage];
        }
        return personCell;
    }

    NSString *reuseIdentifier = @"Cell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:reuseIdentifier];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:reuseIdentifier];
    }
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    if ([sectionTitle isEqualToString:@"Acknowledgements"]) {
        cell.textLabel.text = @"Licensing";
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];

    NSString *sectionTitle = self.sectionTitles[indexPath.section];
    if ([sectionTitle isEqualToString:@"Credits"]) {
        CreditsPerson *developer = CreditsData()[indexPath.row];
        if (developer.socialLink) {
            [[UIApplication sharedApplication] openURL:developer.socialLink options:@{} completionHandler:nil];
        }
    } else if ([sectionTitle isEqualToString:@"Acknowledgements"]) {
        LicensesViewController *licenseView = [[LicensesViewController alloc] init];
        [self.navigationController pushViewController:licenseView animated:YES];
    }
}

@end
