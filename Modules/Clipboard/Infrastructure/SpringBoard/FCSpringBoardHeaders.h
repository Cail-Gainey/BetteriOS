// 剪贴板模块：迁移原实现，保留读写策略、异步回调与异常回退。
#ifndef FC_SPRINGBOARD_HEADERS_H
#define FC_SPRINGBOARD_HEADERS_H

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/** 声明系统 UIImage 所需接口，避免依赖完整私有头文件。 */
@interface UIImage (FCPrivateIcons)
/** 声明系统应用图标接口，调用前检查可用性。 */
+ (nullable UIImage *)_applicationIconImageForBundleIdentifier:(NSString *)bundleIdentifier
                                                        format:(int)format
                                                         scale:(CGFloat)scale;
@end

/** 声明系统 FCLSApplicationProxy 所需接口，避免依赖完整私有头文件。 */
@interface FCLSApplicationProxy : NSObject
/** 声明系统 applicationProxyForIdentifier 接口，调用前校验类型与可用性。 */
+ (nullable instancetype)applicationProxyForIdentifier:(NSString *)identifier;
/** 查询应用本地化名称。 */
- (nullable NSString *)localizedName;
/** 查询应用显示名称。 */
- (nullable NSString *)itemName;
@property (nonatomic, readonly, nullable) NSString *bundleIdentifier;
@end

/** 声明系统 FCSBLockScreenManager 所需接口，避免依赖完整私有头文件。 */
@interface FCSBLockScreenManager : NSObject
/** 声明系统 sharedInstance 接口，调用前校验类型与可用性。 */
+ (nullable instancetype)sharedInstance;
/** 声明系统 sharedInstanceIfExists 接口，调用前校验类型与可用性。 */
+ (nullable instancetype)sharedInstanceIfExists;
@property (nonatomic, readonly) BOOL isUILocked;
@property (nonatomic, readonly) BOOL isLockScreenVisible;
@end

/** 声明系统 SpringBoard 所需接口，避免依赖完整私有头文件。 */
@interface SpringBoard : UIApplication
/** 声明系统 applicationDidFinishLaunching 接口，调用前校验类型与可用性。 */
- (void)applicationDidFinishLaunching:(id)application;
@end

NS_ASSUME_NONNULL_END

#endif /* FC_SPRINGBOARD_HEADERS_H */
