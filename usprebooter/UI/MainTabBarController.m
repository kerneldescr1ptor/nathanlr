//
//  MainTabBarController.m
//  nathanlr (Objective-C port of MainTabBarController.swift)
//

#import "MainTabBarController.h"
#import "JailbreakViewController.h"
#import "OptionsViewController.h"

@implementation MainTabBarController

- (void)viewDidLoad {
    [super viewDidLoad];

    JailbreakViewController *firstVC = [[JailbreakViewController alloc] init];
    OptionsViewController *secondVC = [[OptionsViewController alloc] init];

    firstVC.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Jailbreak"
                                                       image:[UIImage systemImageNamed:@"sparkles"]
                                                         tag:0];
    secondVC.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Options/Credits"
                                                        image:[UIImage systemImageNamed:@"gear"]
                                                          tag:1];

    [self setViewControllers:@[firstVC, secondVC] animated:NO];
    self.selectedIndex = 0;
}

@end
