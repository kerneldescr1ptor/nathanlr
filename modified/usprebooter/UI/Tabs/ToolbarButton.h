//
//  ToolbarButton.h
//  nathanlr (Objective-C port of ToolbarButton.swift)
//

#import <UIKit/UIKit.h>

typedef NS_ENUM(NSInteger, ButtonState) {
    ButtonStateDone = 0,
    ButtonStateJailbreak,
    ButtonStateJailbroken,
    ButtonStateJailbreaking,
    ButtonStateBootstrap,
    ButtonStateBootstrapping,
    ButtonStateError,
    ButtonStateUnsupported,
    ButtonStateOpenDopamine,
};

@class jbButton;

@protocol JBButtonDelegate <NSObject>
- (void)jbButtonDidFinishAction:(jbButton *)button;
- (void)bButtonDidFinishAction:(jbButton *)button;
@end

@interface jbButton : UIButton
@property (nonatomic, weak) id<JBButtonDelegate> delegate;
@property (nonatomic, assign) ButtonState currentState;
- (instancetype)initWithState:(ButtonState)state;
- (void)updateButtonState:(ButtonState)newState;
@end
