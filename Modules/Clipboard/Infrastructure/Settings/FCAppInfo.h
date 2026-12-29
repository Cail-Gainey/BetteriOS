// 剪贴板模块：迁移原实现，保留读写策略、异步回调与异常回退。
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/** 查询设置页面所需的应用信息与图标。 */
@interface FCAppInfo : NSObject
@property (nonatomic, copy) NSString *bundleID;
@property (nonatomic, copy) NSString *displayName;
@property (nonatomic, assign) BOOL isSystemApp;

/** 枚举设备可见应用并按显示名称排序。 */
+ (NSArray<FCAppInfo *> *)loadInstalledApplications;
/** 读取并缓存应用图标，私有能力缺失时返回空值。 */
+ (nullable UIImage *)iconForBundleID:(NSString *)bundleID;
@end

NS_ASSUME_NONNULL_END
