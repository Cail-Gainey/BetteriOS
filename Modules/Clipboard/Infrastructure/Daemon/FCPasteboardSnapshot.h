// 在 pasted 的模型工作队列读取已缓存快照，匹配请求 UUID 后才返回文本。
#pragma once
#import "FCInlineTextPreview.h"
#import "../../../../Common/FICompatibility.h"

/** 声明 pasted 内存模型的快照查询接口。 */
@interface FCPreviewModel : NSObject
/** 获取当前进程的共享剪贴板模型。 */
+ (instancetype)sharedModel;
@property (nonatomic, readonly) dispatch_queue_t workQueue;
@property (nonatomic, readonly) NSDictionary *workQueue_pasteboardCache;
@end
@protocol FCPreviewCollectionIdentity <NSObject>
/** 查询集合 UUID，匹配本次请求版本。 */
- (id)UUID;
/** 查询旧版集合 UUID，匹配本次请求版本。 */
- (id)uuid;
@end

/** 从缓存挑选 UUID 一致的集合，供内存预览和有界文本加载共用。 */
static inline id FCCollectionForSnapshotCache(NSDictionary *cache, NSString *uuid) {
    if (![cache isKindOfClass:NSDictionary.class] || uuid.length == 0) return nil;
    for (id collection in cache.allValues) {
        id identity = nil;
        if ([collection respondsToSelector:@selector(UUID)]) identity = [(id<FCPreviewCollectionIdentity>)collection UUID];
        else if ([collection respondsToSelector:@selector(uuid)]) identity = [(id<FCPreviewCollectionIdentity>)collection uuid];
        NSString *identifier = [identity isKindOfClass:NSUUID.class] ? [identity UUIDString] : identity;
        if ([identifier isKindOfClass:NSString.class] && [identifier caseInsensitiveCompare:uuid] == NSOrderedSame) {
            return collection;
        }
    }
    return nil;
}

/** 仅返回请求 UUID 对应的内存文本，不读取其他剪贴板版本。 */
static inline NSString *FCPreviewForSnapshotCache(NSDictionary *cache, NSString *uuid, NSUInteger itemIndex) {
    return FCInlinePreviewFromCollection(FCCollectionForSnapshotCache(cache, uuid), itemIndex);
}

/** 仅在独立询问队列查询请求快照；等待最多半秒，晚到结果不会写回已结束查询。 */
static inline id FCPasteboardSnapshotForRequest(NSString *uuid) {
    if (uuid.length == 0) return nil;
    Class modelClass = NSClassFromString(@"PBPasteboardModel");
    if (![modelClass respondsToSelector:@selector(sharedModel)]) return nil;
    FCPreviewModel *model = [(id)modelClass sharedModel];
    if (![model respondsToSelector:@selector(workQueue)] || ![model respondsToSelector:@selector(workQueue_pasteboardCache)]) return nil;
    dispatch_queue_t queue = model.workQueue;
    if (!queue) return nil;
    NSObject *gate = [NSObject new];
    __block BOOL finished = NO;
    __block id collection = nil;
    dispatch_semaphore_t semaphore = dispatch_semaphore_create(0);
    dispatch_async(queue, ^{
        id candidate = nil;
        @try { candidate = FCCollectionForSnapshotCache(model.workQueue_pasteboardCache, uuid); }
        @catch (NSException *exception) {
            static dispatch_once_t once;
            FILogCompatibilityException(exception, @"读取请求对应的内存快照", &once);
        }
        @synchronized (gate) { if (!finished) collection = candidate; }
        dispatch_semaphore_signal(semaphore);
    });
    dispatch_semaphore_wait(semaphore, dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 2));
    @synchronized (gate) { finished = YES; return collection; }
}

/** 从已匹配的快照读取内存文本；兼容原有不加载提供者的调用方。 */
static inline NSString *FCPasteboardInlineSnapshot(NSString *uuid, NSUInteger itemIndex) {
    return FCInlinePreviewFromCollection(FCPasteboardSnapshotForRequest(uuid), itemIndex);
}
