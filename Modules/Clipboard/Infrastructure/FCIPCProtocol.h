// 剪贴板模块：迁移原实现，保留读写策略、异步回调与异常回退。
#import <Foundation/Foundation.h>
#import "../Shared/FCModels.h"

NS_ASSUME_NONNULL_BEGIN

/// Low-level sandbox-safe IPC helpers over CFPreferences (`com.apple.Pasteboard`) + Darwin notifications.
/** 负责隔离真实和测试请求的偏好与通知传输。 */
@interface FCIPCProtocol : NSObject

/** 将真实请求写入独立偏好槽位。 */
+ (void)writePendingRequest:(FCPromptRequest *)request;
/** 通过通知状态发布请求元数据，供偏好写入受限时读取；不发布剪贴板预览。
 * @param request 本次真实请求。
 * @returns 元数据是否完整发布。
 */
+ (BOOL)publishRequestMetadata:(FCPromptRequest *)request;
/** 读取真实请求载荷。 */
+ (nullable FCPromptRequest *)readPendingRequest;
/** 仅返回与本次通知序号一致的真实请求，拒绝过期或测试载荷。 */
+ (nullable FCPromptRequest *)readPendingRequestForSequence:(uint64_t)sequence;

/** 测试请求使用独立槽位，避免覆盖正在等待用户决策的真实请求。 */
+ (void)writePendingTestRequest:(FCPromptRequest *)request;
/** 读取独立测试请求槽位。 */
+ (nullable FCPromptRequest *)readPendingTestRequest;
/** 仅返回与本次通知序号一致的测试请求。 */
+ (nullable FCPromptRequest *)readPendingTestRequestForSequence:(uint64_t)sequence;

/** 将用户决策写入响应槽位。 */
+ (void)writePendingResponse:(FCPromptResponse *)response;
/** 读取响应载荷。 */
+ (nullable FCPromptResponse *)readPendingResponse;

/// Packs (requestSeq, decision) into a single uint64 for ultra-fast notify_set_state / notify_get_state.
/** 将请求序号和决策编码为通知状态值。 */
+ (uint64_t)packResponseStateWithSeq:(uint64_t)seq decision:(FCPromptDecision)decision;
/** 从通知状态值解码请求序号和决策。 */
+ (void)unpackResponseState:(uint64_t)state outSeq:(uint64_t *)outSeq outDecision:(FCPromptDecision *)outDecision;

@end

NS_ASSUME_NONNULL_END
