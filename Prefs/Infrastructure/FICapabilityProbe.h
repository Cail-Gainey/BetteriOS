// 能力探测通知通道，不持有业务状态或页面。
#pragma once
#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
/** 管理跨进程探测令牌与通知生命周期。 */
@interface FICapabilityProbe : NSObject
/** 注册所选模块的响应监听，回调固定在主队列。 */
- (void)startForFeatures:(NSArray<NSDictionary *> *)features handler:(void (^)(uint64_t state, NSDictionary *feature))handler;
/** 保持请求令牌有效，写入本次序号后发送通知。 */
- (BOOL)sendSequence:(uint64_t)sequence forIdentifier:(NSString *)identifier;
@end
NS_ASSUME_NONNULL_END
