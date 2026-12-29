// 剪贴板模块：迁移原实现，保留读写策略、异步回调与异常回退。
#import <Foundation/Foundation.h>
#import "../Shared/FCTypes.h"

NS_ASSUME_NONNULL_BEGIN

typedef void (^FCDecisionCallback)(BOOL allowed, FCLogOutcome outcome);

/// Daemon-side coordinator in `pasted`:
/// - Evaluates per-app & global rules (including single-use AllowOnce/BlockOnce auto-revert)
/// - Coalesces concurrent requests from the same app + operation onto a single popup
/// - Caches short-lived "once" grace/cooldown windows to prevent multi-representation popup spam
/// - Communicates asynchronously with SpringBoard (never blocking pasted's XPC queue!)
/// - Falls back to CFUserNotification if SpringBoard does not ACK (e.g. Safe Mode)
/** 协调剪贴板业务决策、并发询问和通信回退。 */
@interface FCDaemonIPC : NSObject

/** 返回进程内剪贴板决策与通信协调器。 */
+ (instancetype)sharedIPC;

/** 记录实际安装的 Hook 数量，供测试入口验证真实拦截链路。
 * @param count 已安装的 Hook 数量。
 */
- (void)setInstalledHookCount:(NSUInteger)count;

/** 绑定只读能力检查，功能关闭时也能响应设置页的一次性探测。 */
- (void)setCapabilityProvider:(FCDaemonProbeStatus (^)(void))provider;

/// Evaluates an incoming clipboard operation asynchronously.
/// `callback` may be invoked immediately (sync) for fast-path Allow/Block rules,
/// or asynchronously on a background queue once the user answers the popup.
/** 按规则、临时窗口及并发合并判定读写请求，异步完成用户询问。 */
- (void)evaluateOperation:(FCOperationType)operation
                 bundleID:(NSString *)bundleID
          fallbackAppName:(nullable NSString *)fallbackAppName
            isApplication:(BOOL)isApplication
           pasteboardUUID:(nullable NSString *)pasteboardUUID
                itemIndex:(NSUInteger)itemIndex
                 dataType:(nullable NSString *)dataType
                  preview:(nullable NSString *)preview
           itemCollection:(nullable id)itemCollection
          providerEndpoint:(nullable NSXPCListenerEndpoint *)providerEndpoint
          isAuthenticated:(BOOL)isAuthenticated
               completion:(FCDecisionCallback)callback;

/// Caches the most recent allowed write text preview in memory for subsequent Read prompts.
/** 更新最近允许写入的内存预览缓存。 */
- (void)updateLastClipboardPreview:(nullable NSString *)preview dataType:(nullable NSString *)dataType;
/** 读取内存预览缓存，不查询应用剪贴板。 */
- (nullable NSString *)cachedClipboardPreview;

/// Tracks a brief read-approval token for iOS 16 native paste prompt de-duplication.
/** 判断指定进程是否已有近期读取授权。 */
- (BOOL)hasRecentReadApprovalForPID:(pid_t)pid;
/** 记录指定进程的近期读取授权。 */
- (void)markRecentReadApprovalForPID:(pid_t)pid;

@end

NS_ASSUME_NONNULL_END
