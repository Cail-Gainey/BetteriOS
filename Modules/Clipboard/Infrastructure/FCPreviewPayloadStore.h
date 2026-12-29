#pragma once
#import "../Shared/FCModels.h"
#include <sys/types.h>

NS_ASSUME_NONNULL_BEGIN
/** 保存短期剪贴板预览载荷；文件权限限制访问范围，不用于认证同 UID 的进程。 */
@interface FCPreviewPayloadStore : NSObject
/** 返回使用 mobile 用户缓存目录的共享实例。 */
+ (instancetype)sharedStore;
/** 使用指定目录及文件所有者创建存储，供隔离测试使用。 */
- (instancetype)initWithDirectory:(NSString *)directory owner:(uid_t)owner;
/** 原子保存有效的真实请求；拒绝覆盖已有载荷。 */
- (BOOL)writeRequest:(FCPromptRequest *)request;
/** 读取身份完全匹配且未过期的载荷，成功后消费对应文件。 */
- (nullable FCPromptRequest *)readRequestMatchingRequest:(FCPromptRequest *)request;
/** 仅删除身份与安全属性均匹配的请求文件。 */
- (void)removeRequest:(FCPromptRequest *)request;
@end
NS_ASSUME_NONNULL_END
