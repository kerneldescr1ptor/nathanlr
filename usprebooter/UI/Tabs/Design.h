//
//  Design.h
//  nathanlr (Objective-C port of Design.swift)
//

#import <UIKit/UIKit.h>

@interface CustomSectionHeader : UIView
@property (nonatomic, copy) NSString *title;
- (instancetype)initWithTitle:(NSString *)title;
@end

@interface CreditsPerson : NSObject
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSString *role;
@property (nonatomic, strong) NSURL *pfpURL;
@property (nonatomic, strong) NSURL *socialLink;
- (instancetype)initWithName:(NSString *)name
                        role:(NSString *)role
                      pfpURL:(NSURL *)pfpURL
                  socialLink:(NSURL *)socialLink;
@end

@interface PersonCell : UITableViewCell
@property (nonatomic, strong) UIImageView *personImageView;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *roleLabel;
- (void)configureWithPerson:(CreditsPerson *)person;
@end

UIView *createAccessoryView(NSString *systemImageName);

@interface UIColor (Hex)
+ (UIColor *)colorWithHex:(NSString *)hex;
+ (UIColor *)colorWithHex:(NSString *)hex alpha:(CGFloat)alpha;
@end
