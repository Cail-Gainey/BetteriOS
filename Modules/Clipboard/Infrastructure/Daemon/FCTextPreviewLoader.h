// 在独立询问队列为当前请求取得文本，保留原实现的显示截断规则。
#pragma once
#import <Foundation/Foundation.h>
#import "../../Shared/FCTypes.h"
NS_ASSUME_NONNULL_BEGIN
/** 优先读取内存文本，必要时有界加载文本表示；失败、非文本或超时返回 nil。
 * @param collection 本次写入集合或 UUID 已确认的读取快照。
 * @param itemIndex 请求中的项目编号。
 * @returns 最多 100 个完整字符簇的显示文本，不修改原数据。
 */
NSString * _Nullable FCLoadTextPreviewFromCollection(id _Nullable collection, NSUInteger itemIndex);
/** 获取文本并返回不含正文的失败阶段，失败时仍遵守半秒等待上限。 */
NSString * _Nullable FCLoadTextPreviewFromCollectionWithStatus(id _Nullable collection, NSUInteger itemIndex, FCPreviewStatus * _Nullable status);
NS_ASSUME_NONNULL_END
