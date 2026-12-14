//
//  Logger.m
//  nathanlr (Objective-C port of Logger.swift)
//

#import "Logger.h"

@implementation InfoLogModel
- (instancetype)initWithLogType:(LogType)logType subTitle:(NSString *)subTitle {
    if (self = [super init]) {
        _logType = logType;
        _subTitleLabel = [subTitle copy];
    }
    return self;
}
- (NSString *)logTypeTitle {
    switch (self.logType) {
        case LogTypeStandard: return @"Info";
        case LogTypeError:    return @"Error";
        case LogTypeWarning:  return @"Warning";
        case LogTypeSuccess:  return @"Success";
        case LogTypeName:     return @"NathanLR";
    }
    return @"Info";
}
@end

@implementation Logger
+ (Logger *)shared {
    static Logger *shared = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        shared = [[Logger alloc] init];
    });
    return shared;
}
- (instancetype)init {
    if (self = [super init]) {
        _data = [NSMutableArray array];
    }
    return self;
}
- (void)logWithType:(LogType)logType subTitle:(NSString *)subTitle {
    InfoLogModel *newLog = [[InfoLogModel alloc] initWithLogType:logType subTitle:subTitle];
    [self.data addObject:newLog];
    [self.delegate didAddNewLog];
}
@end

@interface CustomTableViewCell ()
@property (nonatomic, strong) UIView *backView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subTitleLabel;
@end

@implementation CustomTableViewCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    if (self = [super initWithStyle:style reuseIdentifier:reuseIdentifier]) {
        [self setupViews];
        [self setupConstraints];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)aDecoder {
    if (self = [super initWithCoder:aDecoder]) {
        [self setupViews];
        [self setupConstraints];
    }
    return self;
}

- (void)setupViews {
    self.contentView.backgroundColor = [UIColor clearColor];
    self.backgroundColor = [UIColor clearColor];

    self.backView = [[UIView alloc] init];
    self.backView.layer.cornerRadius = 15;
    self.backView.clipsToBounds = YES;
    self.backView.layer.borderWidth = 1.0;
    self.backView.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:self.backView];

    self.titleLabel = [[UILabel alloc] init];
    self.titleLabel.textAlignment = NSTextAlignmentLeft;
    self.titleLabel.font = [UIFont boldSystemFontOfSize:14];
    self.titleLabel.textColor = [UIColor labelColor];
    self.titleLabel.numberOfLines = 0;
    self.titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self.backView addSubview:self.titleLabel];

    self.subTitleLabel = [[UILabel alloc] init];
    self.subTitleLabel.textAlignment = NSTextAlignmentLeft;
    self.subTitleLabel.font = [UIFont systemFontOfSize:12];
    self.subTitleLabel.textColor = [UIColor secondaryLabelColor];
    self.subTitleLabel.numberOfLines = 0;
    self.subTitleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self.backView addSubview:self.subTitleLabel];
}

- (void)setupConstraints {
    [NSLayoutConstraint activateConstraints:@[
        [self.backView.topAnchor constraintEqualToAnchor:self.topAnchor constant:6],
        [self.backView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:10],
        [self.backView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-10],
        [self.backView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-6],

        [self.titleLabel.topAnchor constraintEqualToAnchor:self.backView.topAnchor constant:23],
        [self.titleLabel.leadingAnchor constraintEqualToAnchor:self.backView.leadingAnchor constant:16],
        [self.titleLabel.trailingAnchor constraintEqualToAnchor:self.backView.trailingAnchor constant:-16],

        [self.subTitleLabel.topAnchor constraintEqualToAnchor:self.titleLabel.bottomAnchor constant:6],
        [self.subTitleLabel.leadingAnchor constraintEqualToAnchor:self.backView.leadingAnchor constant:16],
        [self.subTitleLabel.trailingAnchor constraintEqualToAnchor:self.backView.trailingAnchor constant:-16],
        [self.subTitleLabel.bottomAnchor constraintEqualToAnchor:self.backView.bottomAnchor constant:-24],
    ]];
}

- (void)didMoveToSuperview {
    [super didMoveToSuperview];
    self.selectionStyle = UITableViewCellSelectionStyleNone;
}

- (void)configureWithInfoLog:(InfoLogModel *)infoLog {
    self.titleLabel.text = [infoLog logTypeTitle];
    self.subTitleLabel.text = infoLog.subTitleLabel;

    switch (infoLog.logType) {
        case LogTypeStandard:
        case LogTypeName:
            self.backView.backgroundColor = [[UIColor secondarySystemBackgroundColor] colorWithAlphaComponent:0.4];
            self.backView.layer.borderColor = [UIColor secondarySystemBackgroundColor].CGColor;
            break;
        case LogTypeError:
            self.backView.backgroundColor = [[UIColor systemRedColor] colorWithAlphaComponent:0.3];
            self.backView.layer.borderColor = [UIColor systemRedColor].CGColor;
            break;
        case LogTypeWarning:
            self.backView.backgroundColor = [[UIColor systemYellowColor] colorWithAlphaComponent:0.3];
            self.backView.layer.borderColor = [UIColor systemYellowColor].CGColor;
            break;
        case LogTypeSuccess:
            self.backView.backgroundColor = [[UIColor systemGreenColor] colorWithAlphaComponent:0.3];
            self.backView.layer.borderColor = [UIColor systemGreenColor].CGColor;
            break;
    }
}

@end
