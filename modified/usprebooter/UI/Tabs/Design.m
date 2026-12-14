//
//  Design.m
//  nathanlr (Objective-C port of Design.swift)
//

#import "Design.h"

@interface CustomSectionHeader ()
@property (nonatomic, strong) UILabel *titleLabel;
@end

@implementation CustomSectionHeader

- (instancetype)initWithTitle:(NSString *)title {
    if (self = [super initWithFrame:CGRectZero]) {
        [self setupUI];
        self.title = title;
    }
    return self;
}

- (void)setupUI {
    _titleLabel = [[UILabel alloc] init];
    _titleLabel.font = [UIFont boldSystemFontOfSize:[UIFont preferredFontForTextStyle:UIFontTextStyleHeadline].pointSize];
    _titleLabel.textColor = [UIColor labelColor];
    _titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:_titleLabel];

    [NSLayoutConstraint activateConstraints:@[
        [_titleLabel.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:15],
        [_titleLabel.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-5],
        [_titleLabel.topAnchor constraintEqualToAnchor:self.topAnchor constant:5],
        [_titleLabel.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-5],
    ]];
}

- (NSString *)title {
    return _titleLabel.text ?: @"";
}

- (void)setTitle:(NSString *)title {
    _titleLabel.text = title;
}

@end

@implementation CreditsPerson
- (instancetype)initWithName:(NSString *)name
                        role:(NSString *)role
                      pfpURL:(NSURL *)pfpURL
                  socialLink:(NSURL *)socialLink {
    if (self = [super init]) {
        _name = [name copy];
        _role = [role copy];
        _pfpURL = pfpURL;
        _socialLink = socialLink;
    }
    return self;
}
@end

@implementation PersonCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    if (self = [super initWithStyle:style reuseIdentifier:reuseIdentifier]) {
        [self setupViews];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)aDecoder {
    if (self = [super initWithCoder:aDecoder]) {
        [self setupViews];
    }
    return self;
}

- (void)setupViews {
    self.personImageView = [[UIImageView alloc] init];
    self.personImageView.translatesAutoresizingMaskIntoConstraints = NO;
    self.personImageView.contentMode = UIViewContentModeScaleAspectFit;
    self.personImageView.layer.cornerRadius = 22.5;
    self.personImageView.clipsToBounds = YES;

    self.nameLabel = [[UILabel alloc] init];
    self.nameLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    self.nameLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.nameLabel.numberOfLines = 0;
    self.nameLabel.lineBreakMode = NSLineBreakByWordWrapping;

    self.roleLabel = [[UILabel alloc] init];
    self.roleLabel.font = [UIFont systemFontOfSize:14];
    self.roleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.roleLabel.numberOfLines = 0;
    self.roleLabel.textColor = [UIColor secondaryLabelColor];
    self.roleLabel.lineBreakMode = NSLineBreakByWordWrapping;

    [self.contentView addSubview:self.personImageView];
    [self.contentView addSubview:self.nameLabel];
    [self.contentView addSubview:self.roleLabel];

    [NSLayoutConstraint activateConstraints:@[
        [self.personImageView.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16],
        [self.personImageView.centerYAnchor constraintEqualToAnchor:self.contentView.centerYAnchor],
        [self.personImageView.widthAnchor constraintEqualToConstant:45],
        [self.personImageView.heightAnchor constraintEqualToConstant:45],

        [self.nameLabel.leadingAnchor constraintEqualToAnchor:self.personImageView.trailingAnchor constant:16],
        [self.nameLabel.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:12],
        [self.nameLabel.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16],

        [self.roleLabel.leadingAnchor constraintEqualToAnchor:self.nameLabel.leadingAnchor],
        [self.roleLabel.topAnchor constraintEqualToAnchor:self.nameLabel.bottomAnchor constant:4],
        [self.roleLabel.trailingAnchor constraintEqualToAnchor:self.nameLabel.trailingAnchor],
        [self.roleLabel.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-12],
    ]];
}

- (void)configureWithPerson:(CreditsPerson *)person {
    self.nameLabel.text = person.name;
    self.roleLabel.text = person.role;

    if (!person.pfpURL) return;
    __weak typeof(self) weakSelf = self;
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithURL:person.pfpURL
                                                            completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (!data) return;
        UIImage *image = [UIImage imageWithData:data];
        if (!image) return;
        dispatch_async(dispatch_get_main_queue(), ^{
            weakSelf.personImageView.image = image;
        });
    }];
    [task resume];
}

@end

UIView *createAccessoryView(NSString *systemImageName) {
    UIImage *arrowImage = [UIImage systemImageNamed:systemImageName];
    if (arrowImage) {
        arrowImage = [arrowImage imageWithTintColor:[UIColor tertiaryLabelColor]
                                      renderingMode:UIImageRenderingModeAlwaysOriginal];
        return [[UIImageView alloc] initWithImage:arrowImage];
    }
    return [[UIView alloc] init];
}

@implementation UIColor (Hex)
+ (UIColor *)colorWithHex:(NSString *)hex {
    return [self colorWithHex:hex alpha:1.0];
}

+ (UIColor *)colorWithHex:(NSString *)hex alpha:(CGFloat)alpha {
    NSString *sanitized = [[hex stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]]
                           stringByReplacingOccurrencesOfString:@"#" withString:@""];
    unsigned long long rgb = 0;
    NSScanner *scanner = [NSScanner scannerWithString:sanitized];
    [scanner scanHexLongLong:&rgb];
    CGFloat red = (CGFloat)((rgb & 0xFF0000) >> 16) / 255.0;
    CGFloat green = (CGFloat)((rgb & 0x00FF00) >> 8) / 255.0;
    CGFloat blue = (CGFloat)(rgb & 0x0000FF) / 255.0;
    return [UIColor colorWithRed:red green:green blue:blue alpha:alpha];
}
@end
