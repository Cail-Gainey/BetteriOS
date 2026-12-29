// 使用独立连接访问写入请求的提供者，避免依赖尚未绑定加载器的集合。
#import "FCWritePreviewProvider.h"
#import "FCInlineTextPreview.h"

NSString *FCLoadWriteTextPreview(NSXPCListenerEndpoint *endpoint, id collection,
                                NSUInteger itemIndex, FCPreviewStatus *status) {
    dispatch_time_t deadline = dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 2);
    NSObject *gate = [NSObject new];
    dispatch_semaphore_t completed = dispatch_semaphore_create(0);
    dispatch_semaphore_t cleanupSent = dispatch_semaphore_create(0);
    __block BOOL finished = NO;
    __block BOOL cleanupQueued = NO;
    __block NSString *result = nil;
    __block FCPreviewStatus resultStatus = FCPreviewUnavailable;
    __block NSXPCConnection *connection = nil;
    void (^finish)(NSString *, FCPreviewStatus) = ^(NSString *text, FCPreviewStatus outcome) {
        @synchronized (gate) {
            if (finished) return;
            if (outcome != FCPreviewTimedOut && dispatch_time(DISPATCH_TIME_NOW, 0) >= deadline) {
                text = nil;
                outcome = FCPreviewTimedOut;
            }
            finished = YES;
            result = text;
            resultStatus = outcome;
            dispatch_semaphore_signal(completed);
        }
    };
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        NSXPCConnection *candidate = nil;
        @try {
            NSString *inlinePreview = FCInlinePreviewFromCollection(collection, itemIndex);
            if (inlinePreview.length) { finish(inlinePreview, FCPreviewReady); return; }
            id items = [collection respondsToSelector:@selector(items)] ? [(id<FCInlineTextCollection>)collection items] : nil;
            id item = [items isKindOfClass:NSArray.class] && itemIndex < [items count] ? items[itemIndex] : nil;
            id types = [item respondsToSelector:@selector(availableTypes)] ? [(id<FCInlineTextItem>)item availableTypes] : nil;
            NSString *selectedType = nil;
            if ([types isKindOfClass:NSArray.class]) {
                for (id type in types) {
                    if (![type isKindOfClass:NSString.class]) continue;
                    NSString *lower = [type lowercaseString];
                    if ([lower containsString:@"plain-text"] || [lower isEqualToString:@"public.text"] || [lower isEqualToString:@"public.url"]) {
                        selectedType = type;
                        break;
                    }
                }
            }
            if (!selectedType) { finish(nil, FCPreviewUnavailable); return; }
            if (![endpoint isKindOfClass:NSXPCListenerEndpoint.class]) { finish(nil, FCPreviewEndpointMissing); return; }
            candidate = [[NSXPCConnection alloc] initWithListenerEndpoint:endpoint];
            NSXPCInterface *interface = [NSXPCInterface interfaceWithProtocol:@protocol(FCWritePreviewDataProvider)];
            SEL selector = @selector(loadRepresentationForItemAtIndex:type:completionBlock:);
            [interface setClasses:[NSSet setWithObject:NSData.class] forSelector:selector argumentIndex:0 ofReply:YES];
            Class wrapperClass = NSClassFromString(@"PBSecurityScopedURLWrapper");
            [interface setClasses:wrapperClass ? [NSSet setWithObject:wrapperClass] : [NSSet set] forSelector:selector argumentIndex:1 ofReply:YES];
            [interface setClasses:[NSSet setWithObject:NSError.class] forSelector:selector argumentIndex:2 ofReply:YES];
            [interface setClasses:[NSSet setWithObject:NSUUID.class] forSelector:selector argumentIndex:3 ofReply:YES];
            candidate.remoteObjectInterface = interface;
            candidate.interruptionHandler = ^{ finish(nil, FCPreviewConnectionFailed); };
            candidate.invalidationHandler = ^{ finish(nil, FCPreviewConnectionFailed); };
            BOOL stopped;
            @synchronized (gate) {
                stopped = finished;
                if (!stopped) connection = candidate;
            }
            if (stopped) {
                candidate.interruptionHandler = nil;
                candidate.invalidationHandler = nil;
                [candidate invalidate];
                return;
            }
            [candidate resume];
            __weak NSXPCConnection *weakConnection = candidate;
            id<FCWritePreviewDataProvider> provider = [candidate remoteObjectProxyWithErrorHandler:^(NSError *error) {
                finish(nil, FCPreviewConnectionFailed);
            }];
            [provider loadRepresentationForItemAtIndex:itemIndex type:selectedType completionBlock:^(NSData *data, id wrapper, NSError *error, NSUUID *cleanupUUID) {
                @synchronized (gate) { if (finished) return; }
                @try {
                    NSString *preview = error ? nil : FCTextPreviewFromData(data, selectedType);
                    if ([cleanupUUID isKindOfClass:NSUUID.class]) {
                        NSXPCConnection *activeConnection = weakConnection;
                        id<FCWritePreviewDataProvider> cleanupProvider = [activeConnection remoteObjectProxyWithErrorHandler:^(NSError *cleanupError) {
                            dispatch_semaphore_signal(cleanupSent);
                        }];
                        [cleanupProvider callCleanupBlockWithUUID:cleanupUUID];
                        @synchronized (gate) { cleanupQueued = YES; }
                        // 只确认清理消息已发送，不将发送屏障等同于服务端执行完成。
                        [activeConnection scheduleSendBarrierBlock:^{ dispatch_semaphore_signal(cleanupSent); }];
                    }
                    finish(preview, error ? FCPreviewProviderFailed : (preview.length ? FCPreviewReady : FCPreviewUnavailable));
                } @catch (__unused NSException *exception) {
                    finish(nil, FCPreviewConnectionFailed);
                }
            }];
        } @catch (__unused NSException *exception) {
            candidate.interruptionHandler = nil;
            candidate.invalidationHandler = nil;
            [candidate invalidate];
            finish(nil, FCPreviewConnectionFailed);
        }
    });
    if (dispatch_semaphore_wait(completed, deadline) != 0) finish(nil, FCPreviewTimedOut);
    BOOL awaitCleanup;
    @synchronized (gate) { awaitCleanup = cleanupQueued; }
    if (awaitCleanup) dispatch_semaphore_wait(cleanupSent, deadline);
    NSXPCConnection *activeConnection;
    NSString *preview;
    FCPreviewStatus finalStatus;
    @synchronized (gate) {
        activeConnection = connection;
        connection = nil;
        preview = result;
        finalStatus = resultStatus;
    }
    activeConnection.interruptionHandler = nil;
    activeConnection.invalidationHandler = nil;
    [activeConnection invalidate];
    if (status) *status = finalStatus;
    return preview;
}
