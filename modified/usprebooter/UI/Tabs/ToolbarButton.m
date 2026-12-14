//
//  ToolbarButton.m
//  nathanlr (Objective-C port of ToolbarButton.swift)
//

#import "ToolbarButton.h"
#import "Logger.h"

@interface jbButton ()
@property (nonatomic, strong) UIActivityIndicatorView *activityIndicator;
@end

@implementation jbButton

- (instancetype)initWithState:(ButtonState)state {
    if (self = [super initWithFrame:CGRectMake(0, 0, 170, 40)]) {
        _currentState = state;
        [self configureButtonForState:state];
        [self addTarget:self action:@selector(jbTapped) forControlEvents:UIControlEventTouchUpInside];
    }
    return self;
}

- (void)configureButtonForState:(ButtonState)state {
    self.layer.cornerRadius = 10;
    self.clipsToBounds = YES;
    [self setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.layer.borderWidth = 0;
    self.layer.borderColor = [UIColor clearColor].CGColor;
    [self.activityIndicator removeFromSuperview];
    self.activityIndicator = nil;

    switch (state) {
        case ButtonStateDone:
            self.enabled = YES;
            self.backgroundColor = [UIColor systemGreenColor];
            [self setTitle:@"Userspace Reboot" forState:UIControlStateNormal];
            break;
        case ButtonStateJailbreak:
            self.enabled = YES;
            self.backgroundColor = [UIColor systemGreenColor];
            [self setTitle:@"Jailbreak" forState:UIControlStateNormal];
            break;
        case ButtonStateBootstrap:
            self.enabled = YES;
            self.backgroundColor = [UIColor systemGreenColor];
            [self setTitle:@"Bootstrap" forState:UIControlStateNormal];
            break;
        case ButtonStateBootstrapping:
            self.enabled = NO;
            self.backgroundColor = [[UIColor systemGreenColor] colorWithAlphaComponent:0.2];
            [self setTitle:@"" forState:UIControlStateNormal];
            self.layer.borderWidth = 1;
            self.layer.borderColor = [[UIColor systemGreenColor] colorWithAlphaComponent:0.6].CGColor;
            [self showLoadingIndicator];
            break;
        case ButtonStateJailbroken:
            self.enabled = NO;
            self.backgroundColor = [UIColor systemGrayColor];
            [self setTitle:@"Jailbroken" forState:UIControlStateNormal];
            break;
        case ButtonStateJailbreaking:
            self.enabled = NO;
            self.backgroundColor = [[UIColor systemGreenColor] colorWithAlphaComponent:0.2];
            [self setTitle:@"" forState:UIControlStateNormal];
            self.layer.borderWidth = 1;
            self.layer.borderColor = [[UIColor systemGreenColor] colorWithAlphaComponent:0.6].CGColor;
            [self showLoadingIndicator];
            break;
        case ButtonStateError:
            self.enabled = NO;
            self.backgroundColor = [[UIColor systemOrangeColor] colorWithAlphaComponent:0.2];
            [self setTitle:@"Error" forState:UIControlStateNormal];
            [self setTitleColor:[UIColor systemOrangeColor] forState:UIControlStateNormal];
            self.layer.borderWidth = 1;
            self.layer.borderColor = [[UIColor systemOrangeColor] colorWithAlphaComponent:0.6].CGColor;
            break;
        case ButtonStateUnsupported:
            self.enabled = NO;
            self.backgroundColor = [UIColor systemGrayColor];
            [self setTitle:@"Unsupported" forState:UIControlStateNormal];
            break;
        case ButtonStateOpenDopamine:
            self.enabled = YES;
            self.backgroundColor = [UIColor systemGreenColor];
            [self setTitle:@"Open Dopamine" forState:UIControlStateNormal];
            break;
    }
}

- (void)showLoadingIndicator {
    self.activityIndicator = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    self.activityIndicator.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:self.activityIndicator];

    [NSLayoutConstraint activateConstraints:@[
        [self.activityIndicator.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
        [self.activityIndicator.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
    ]];

    [self.activityIndicator startAnimating];
}

- (void)jbTapped {
    UINotificationFeedbackGenerator *generator = [[UINotificationFeedbackGenerator alloc] init];
    [generator notificationOccurred:UINotificationFeedbackTypeSuccess];

    switch (self.currentState) {
        case ButtonStateDone:
            [self.delegate jbButtonDidFinishAction:self];
            break;
        case ButtonStateJailbreak:
            [[Logger shared] logWithType:LogTypeStandard
                                subTitle:@"Jailbreaking...\n(If still in normal mode after, please try again)"];
            [self.delegate jbButtonDidFinishAction:self];
            break;
        case ButtonStateBootstrap:
            [[Logger shared] logWithType:LogTypeStandard subTitle:@"Bootstrapping..."];
            [self.delegate bButtonDidFinishAction:self];
            break;
        case ButtonStateOpenDopamine:
            [[Logger shared] logWithType:LogTypeStandard subTitle:@"Opening Dopamine..."];
            [self.delegate jbButtonDidFinishAction:self];
            break;
        default:
            break;
    }
}

- (void)updateButtonState:(ButtonState)newState {
    self.currentState = newState;
    [self configureButtonForState:newState];
}

@end
