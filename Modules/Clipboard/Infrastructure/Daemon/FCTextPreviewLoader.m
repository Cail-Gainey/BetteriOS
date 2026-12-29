// PBItemRepresentation 的系统实现通过加载回调返回数据，并不保证存在 data 属性。
#import "FCTextPreviewLoader.h"
#import "FCInlineTextPreview.h"
#import "../../../../Common/FICompatibility.h"

@protocol FCPreviewDataLoading <NSObject>
/** 声明系统文本表示加载接口；调用前核对方法签名。 */
- (id)loadDataWithCompletion:(void (^)(id data, NSError *error))completion;
@end

NSString * _Nullable FCLoadTextPreviewFromCollection(id _Nullable collection, NSUInteger itemIndex) {
    return FCLoadTextPreviewFromCollectionWithStatus(collection, itemIndex, NULL);
}

NSString * _Nullable FCLoadTextPreviewFromCollectionWithStatus(id _Nullable collection, NSUInteger itemIndex, FCPreviewStatus * _Nullable status) {
    if (status) *status = FCPreviewUnavailable;
    if (!collection) return nil;
    NSObject *gate = [NSObject new];
    dispatch_semaphore_t semaphore = dispatch_semaphore_create(0);
    __block BOOL finished = NO;
    __block NSString *preview = nil;
    __block NSProgress *progress = nil;
    __block FCPreviewStatus stage = FCPreviewUnavailable;

    // 连表示查询与加载方法本身也移出调用线程，避免提供者异常阻塞原 XPC 请求。
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        @synchronized (gate) { if (finished) return; }
        @try {
            NSString *inlineText = FCInlinePreviewFromCollection(collection, itemIndex);
            if (inlineText.length) {
                @synchronized (gate) { if (!finished) { preview = inlineText; stage = FCPreviewReady; } }
                dispatch_semaphore_signal(semaphore);
                return;
            }
            if (![collection respondsToSelector:@selector(items)]) { dispatch_semaphore_signal(semaphore); return; }
            id items = [(id<FCInlineTextCollection>)collection items];
            if (![items isKindOfClass:NSArray.class] || itemIndex >= [items count]) { dispatch_semaphore_signal(semaphore); return; }
            id item = items[itemIndex];
            if (![item respondsToSelector:@selector(availableTypes)] ||
                ![item respondsToSelector:@selector(representationConformingToType:)]) { dispatch_semaphore_signal(semaphore); return; }
            id types = [(id<FCInlineTextItem>)item availableTypes];
            if (![types isKindOfClass:NSArray.class]) { dispatch_semaphore_signal(semaphore); return; }
            for (id type in types) {
                if (![type isKindOfClass:NSString.class]) continue;
                NSString *lower = [type lowercaseString];
                if (![lower containsString:@"plain-text"] && ![lower isEqualToString:@"public.text"] && ![lower isEqualToString:@"public.url"]) continue;
                id representation = [(id<FCInlineTextItem>)item representationConformingToType:type];
                SEL selector = @selector(loadDataWithCompletion:);
                if (![representation respondsToSelector:selector]) {
                    @synchronized (gate) { if (stage != FCPreviewInvalidSignature) stage = FCPreviewMissingLoader; }
                    continue;
                }
                NSMethodSignature *signature = [representation methodSignatureForSelector:selector];
                const char *returnType = signature.methodReturnType;
                const char *completionType = signature.numberOfArguments == 3 ? [signature getArgumentTypeAtIndex:2] : NULL;
                // id、block 及带类名的对象具有相同指针 ABI；剥离限定符后仍严格拒绝非对象类型。
                while (returnType && *returnType && strchr("rnNoORV", *returnType)) returnType++;
                while (completionType && *completionType && strchr("rnNoORV", *completionType)) completionType++;
                if (!signature || signature.numberOfArguments != 3 || !returnType || *returnType != '@' ||
                    !completionType || *completionType != '@') {
                    @synchronized (gate) { stage = FCPreviewInvalidSignature; }
                    NSLog(@"[BetteriOS.Clipboard] preview-load signature-rejected class=%@ return=%s completion=%s args=%lu",
                          NSStringFromClass([representation class]), returnType ?: "nil", completionType ?: "nil",
                          (unsigned long)signature.numberOfArguments);
                    continue;
                }
                @synchronized (gate) { if (finished) return; }
                id operation = [(id<FCPreviewDataLoading>)representation loadDataWithCompletion:^(id data, NSError *error) {
                    // 私有回调内部签名缺少公开依据，只记录类型以便实机核对，不记录正文。
                    NSLog(@"[BetteriOS.Clipboard] preview-load replyData=%@ replyError=%@",
                          data ? NSStringFromClass([data class]) : @"nil", error ? NSStringFromClass([error class]) : @"nil");
                    NSString *candidate = error ? nil : FCTextPreviewFromData(data, type);
                    @synchronized (gate) { if (!finished) { preview = candidate; stage = candidate.length ? FCPreviewReady : FCPreviewProviderFailed; } }
                    dispatch_semaphore_signal(semaphore);
                }];
                NSProgress *loadingProgress = [operation isKindOfClass:NSProgress.class] ? operation : nil;
                BOOL cancel = NO;
                @synchronized (gate) { progress = loadingProgress; cancel = finished; }
                if (cancel) [loadingProgress cancel];
                return;
            }
        } @catch (NSException *exception) {
            @synchronized (gate) { stage = FCPreviewProviderFailed; }
            static dispatch_once_t once;
            FILogCompatibilityException(exception, @"加载本次请求的文本预览", &once);
        }
        dispatch_semaphore_signal(semaphore);
    });

    long timedOut = dispatch_semaphore_wait(semaphore, dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 2));
    NSString *result;
    NSProgress *pending;
    @synchronized (gate) {
        finished = YES;
        result = timedOut == 0 ? preview : nil;
        pending = progress;
        if (status) *status = timedOut == 0 ? stage : FCPreviewTimedOut;
    }
    if (timedOut != 0) [pending cancel];
    return result;
}
