// 剪贴板模块：迁移原实现，保留读写策略、异步回调与异常回退。
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// Coordinates incoming clipboard prompt IPC requests inside SpringBoard,
/// presents the native 4-button alert window cleanly on the active UIWindowScene,
/// handles lockscreen auto-block, logs results, and replies back to `pasted`.
/** 调度剪贴板询问、锁屏处理与结果响应。 */
@interface FCPromptManager : NSObject

/** 返回进程内共享弹窗调度器。 */
+ (instancetype)sharedManager;
/** 启动配置与询问监听，重复调用不重复注册。 */
- (void)startListening;

@end

NS_ASSUME_NONNULL_END
