//
//  LicensesViewController.m
//  nathanlr (Objective-C port of LicensesViewController.swift)
//

#import "LicensesViewController.h"

@interface TextViewController : UIViewController
@property (nonatomic, copy) NSString *textContent;
@property (nonatomic, copy) NSString *titleText;
@end

@interface LicensesViewController ()
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) NSArray<NSString *> *fileNames;
@end

@implementation LicensesViewController

- (void)viewDidLoad {
    [super viewDidLoad];

    self.title = @"Licenses";

    NSError *error = nil;
    NSArray<NSString *> *contents = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:[[NSBundle mainBundle] bundlePath]
                                                                                        error:&error];
    if (contents) {
        NSPredicate *predicate = [NSPredicate predicateWithBlock:^BOOL(NSString *name, NSDictionary *bindings) {
            return [name hasSuffix:@".md"];
        }];
        self.fileNames = [contents filteredArrayUsingPredicate:predicate];
    } else {
        self.fileNames = @[];
    }

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleGrouped];
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    self.tableView.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.tableView];

    [NSLayoutConstraint activateConstraints:@[
        [self.tableView.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [self.tableView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.tableView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.tableView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)self.fileNames.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSString *reuseIdentifier = @"Cell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:reuseIdentifier];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier];
    }
    cell.textLabel.text = self.fileNames[indexPath.row];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];

    NSString *selectedFileName = self.fileNames[indexPath.row];
    NSString *fileContents = [self loadFileContents:selectedFileName];
    if (fileContents) {
        TextViewController *textViewController = [[TextViewController alloc] init];
        textViewController.textContent = fileContents;
        textViewController.titleText = selectedFileName;
        [self.navigationController pushViewController:textViewController animated:YES];
    }
}

- (NSString *)loadFileContents:(NSString *)fileName {
    NSString *filePath = [[[NSBundle mainBundle] bundlePath] stringByAppendingPathComponent:fileName];
    return [NSString stringWithContentsOfFile:filePath encoding:NSUTF8StringEncoding error:nil];
}

@end

@implementation TextViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = self.titleText;

    UITextView *textView = [[UITextView alloc] init];
    textView.text = self.textContent;
    textView.editable = NO;
    textView.translatesAutoresizingMaskIntoConstraints = NO;
    textView.font = [UIFont monospacedSystemFontOfSize:12.0 weight:UIFontWeightRegular];
    [self.view addSubview:textView];

    [NSLayoutConstraint activateConstraints:@[
        [textView.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [textView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [textView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [textView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];
}

@end
