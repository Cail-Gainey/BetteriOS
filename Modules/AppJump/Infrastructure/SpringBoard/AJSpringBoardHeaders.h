// 应用跳转模块：SpringBoard 与 FrontBoard 私有类最小声明。
#ifndef AJ_SPRINGBOARD_HEADERS_H
#define AJ_SPRINGBOARD_HEADERS_H

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/** FrontBoard 串行调度队列最小接口。 */
@interface AJFBSSerialQueue : NSObject
/** 声明系统 performAsync 接口，调用前校验类型与可用性。 */
- (void)performAsync:(void (^)(void))block;
@end

/** FrontBoard 进程描述最小接口。 */
@interface AJFBProcess : NSObject
@property (nonatomic, readonly, copy, nullable) NSString *bundleIdentifier;
@property (nonatomic, readonly) pid_t pid;
@end

/** FrontBoard 打开应用选项最小接口。 */
@interface AJFBSOpenApplicationOptions : NSObject
@property (nonatomic, readonly, copy, nullable) NSDictionary<NSString *, id> *dictionary;
@property (nonatomic, readonly, nullable) NSURL *url;
@end

/** FrontBoard 系统服务最小接口。 */
@interface FBSystemService : NSObject
@property (nonatomic, readonly, nullable) AJFBSSerialQueue *queue;
/** 声明系统 _activateBundleID 接口，调用前校验类型与可用性。 */
- (void)_activateBundleID:(nullable NSString *)bundleID
                requestID:(nullable id)requestID
                isTrusted:(BOOL)isTrusted
                  options:(nullable id)options
                   source:(nullable id)source
           originalSource:(nullable id)originalSource
               withResult:(nullable void (^)(NSError * _Nullable error))result;
@end

/** 锁屏状态管理器最小接口。 */
@interface AJSBLockScreenManager : NSObject
/** 声明系统 sharedInstance 接口，调用前校验类型与可用性。 */
+ (nullable instancetype)sharedInstance;
/** 声明系统 sharedInstanceIfExists 接口，调用前校验类型与可用性。 */
+ (nullable instancetype)sharedInstanceIfExists;
@property (nonatomic, readonly) BOOL isUILocked;
@property (nonatomic, readonly) BOOL isLockScreenVisible;
@end

/** LaunchServices 应用代理最小接口。 */
@interface AJLSApplicationProxy : NSObject
/** 声明系统 applicationProxyForIdentifier 接口，调用前校验类型与可用性。 */
+ (nullable instancetype)applicationProxyForIdentifier:(NSString *)identifier;
/** 查询应用本地化名称。 */
- (nullable NSString *)localizedName;
/** 查询应用显示名称。 */
- (nullable NSString *)itemName;
@end

/** 私有应用图标获取接口，运行时须先校验 respondsToSelector。 */
@interface UIImage (AJPrivateIcons)
/** 声明系统应用图标接口，调用前检查可用性。 */
+ (nullable UIImage *)_applicationIconImageForBundleIdentifier:(NSString *)bundleIdentifier
                                                        format:(int)format
                                                         scale:(CGFloat)scale;
@end

/** 声明系统 SpringBoard 所需接口，避免依赖完整私有头文件。 */
@interface SpringBoard : UIApplication
/** 声明系统 applicationDidFinishLaunching 接口，调用前校验类型与可用性。 */
- (void)applicationDidFinishLaunching:(id)application;
@end

NS_ASSUME_NONNULL_END

#endif /* AJ_SPRINGBOARD_HEADERS_H */
