//
//  Logger.h
//  nathanlr (Objective-C port of Logger.swift)
//

#import <UIKit/UIKit.h>

typedef NS_ENUM(NSInteger, LogType) {
    LogTypeStandard = 0,
    LogTypeError,
    LogTypeWarning,
    LogTypeSuccess,
    LogTypeName,
};

@interface InfoLogModel : NSObject
@property (nonatomic, assign) LogType logType;
@property (nonatomic, copy) NSString *subTitleLabel;
- (instancetype)initWithLogType:(LogType)logType subTitle:(NSString *)subTitle;
- (NSString *)logTypeTitle;
@end

@protocol LoggerDelegate <NSObject>
- (void)didAddNewLog;
@end

@interface Logger : NSObject
@property (class, nonatomic, readonly) Logger *shared;
@property (nonatomic, weak) id<LoggerDelegate> delegate;
@property (nonatomic, strong) NSMutableArray<InfoLogModel *> *data;
- (void)logWithType:(LogType)logType subTitle:(NSString *)subTitle;
@end

@interface CustomTableViewCell : UITableViewCell
- (void)configureWithInfoLog:(InfoLogModel *)infoLog;
@end
