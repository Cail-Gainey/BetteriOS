// 注销系统调用集中在基础设施层，不执行 shell 命令。
#pragma once
#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
/** 向系统发送注销动作，并将缺失能力、拒绝或超时转为可显示的错误。 */
@interface FIRespringService : NSObject
/** 请求注销；回调最多执行一次，成功表示系统接受请求，不代表已完成注销。 */
- (void)requestWithCompletion:(void (^)(NSError * _Nullable error))completion;
@end
NS_ASSUME_NONNULL_END
