// 写入预览通过本次请求携带的端点读取数据，不提前提交剪贴板写入。
#pragma once
#import <Foundation/Foundation.h>
#import "../../Shared/FCTypes.h"

NS_ASSUME_NONNULL_BEGIN
/** Pasteboard 数据提供者已知的文本加载与资源清理协议。 */
@protocol FCWritePreviewDataProvider
/** 请求指定项目和类型；四个返回参数分别为数据、资源包装、错误及清理标识。 */
- (void)loadRepresentationForItemAtIndex:(unsigned long long)index
                                  type:(NSString *)type
                       completionBlock:(void (^)(NSData * _Nullable data,
                                                  id _Nullable securityWrapper,
                                                  NSError * _Nullable error,
                                                  NSUUID * _Nullable cleanupUUID))completion;
/** 通知提供者释放指定请求的临时资源。 */
- (void)callCleanupBlockWithUUID:(NSUUID *)uuid;
@end

/** 在共享半秒期限内读取本次写入的文本；不修改原集合，也不调用原写入操作。 */
NSString * _Nullable FCLoadWriteTextPreview(NSXPCListenerEndpoint * _Nullable endpoint,
                                          id _Nullable collection,
                                          NSUInteger itemIndex,
                                          FCPreviewStatus * _Nullable status);
NS_ASSUME_NONNULL_END
