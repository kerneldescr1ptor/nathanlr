//
//  JailbreakViewController.h
//  nathanlr (Objective-C port of JailbreakViewController.swift)
//

#import <UIKit/UIKit.h>
#import "ToolbarButton.h"
#import "Logger.h"

@interface JailbreakViewController : UIViewController <UITableViewDelegate, UITableViewDataSource, LoggerDelegate, JBButtonDelegate>
@end
