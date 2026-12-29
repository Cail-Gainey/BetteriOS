// 首页的模块状态与开关业务，不引用 UIKit 或页面。
#pragma once
#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
/** 管理模块能力三态、探测序号和唯一配置开关。 */
@interface FIFeatureState : NSObject
/** 注册响应监听；有效能力变化后通知页面刷新。 */
- (void)startWithChangeHandler:(void (^)(void))handler;
/** 新建探测序号并撤销旧能力确认。 */
- (uint64_t)beginProbeForFeature:(NSDictionary *)feature;
/** 发送探测，未应答时只进行一次有界重试。 */
- (void)dispatchProbeForIdentifier:(NSString *)identifier sequence:(uint64_t)sequence;
/** 校验序号、存活位与模块要求；返回可用状态是否变化。 */
- (BOOL)acceptProbeState:(uint64_t)state forFeature:(NSDictionary *)feature;
/** 只有系统及本次核心能力均确认时才允许启用。 */
- (BOOL)isAvailable:(NSDictionary *)feature majorVersion:(NSInteger)major;
/** 读取配置开关；不可用时按关闭显示。 */
- (BOOL)isEnabled:(NSDictionary *)feature majorVersion:(NSInteger)major;
/** 修改唯一模块配置，拒绝开启不可用模块，返回持久化结果。 */
- (BOOL)setEnabled:(BOOL)enabled forFeature:(NSDictionary *)feature majorVersion:(NSInteger)major;
/** 请求注销以应用模块开关变更，结果固定回到主线程供页面反馈。 */
- (void)requestRespringWithCompletion:(void (^)(NSError * _Nullable error))completion;
@end
NS_ASSUME_NONNULL_END
