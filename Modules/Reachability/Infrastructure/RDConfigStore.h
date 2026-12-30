// 禁用便捷访问模块只持有独立配置开关，不修改系统的辅助功能偏好。
#pragma once
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/** 缓存禁用下拉半屏开关，并监听设置变更以实时恢复或拦截系统行为。 */
@interface RDConfigStore : NSObject
@property (atomic, assign, readonly) BOOL enabled;
/** 返回进程内共享配置。 */
+ (instancetype)sharedStore;
/** 从模块独立偏好域加载开关，缺失或非法配置使用功能目录默认值。 */
- (void)reload;
/** 注册配置通知；重复调用不会增加监听。 */
- (void)startListening;
@end

NS_ASSUME_NONNULL_END
