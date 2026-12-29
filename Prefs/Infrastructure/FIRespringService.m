// 使用系统动作接口请求注销，调用前校验私有方法形态。
#import "FIRespringService.h"
#import "../../Common/FICompatibility.h"
#import <dlfcn.h>

/** 声明已核对的系统注销动作工厂。 */
@interface FISBSRelaunchAction : NSObject
+ (id)actionWithReason:(NSString *)reason options:(NSUInteger)options targetURL:(nullable NSURL *)url;
@end
/** 声明已核对的系统动作分发接口。 */
@interface FIFBSSystemService : NSObject
+ (id)sharedService;
- (void)sendActions:(NSSet *)actions withResult:(void (^)(NSError * _Nullable error))completion;
@end

/** 剥离限定符后检查对象或整数类型；同一规则用于返回值和参数。 */
static BOOL FIRespringTypeMatches(const char *type, const char *allowed) {
    while (type && *type && strchr("rnNoORV", *type)) type++;
    return type && *type && strchr(allowed, *type) != NULL;
}

/** 返回不包含系统实现细节的注销错误。 */
static NSError *FIRespringError(NSInteger code, NSString *message) {
    return [NSError errorWithDomain:@"com.gainey.betterios.respring" code:code
                          userInfo:@{NSLocalizedDescriptionKey: message}];
}

@implementation FIRespringService
- (void)requestWithCompletion:(void (^)(NSError * _Nullable))completion {
    NSObject *gate = [NSObject new];
    __block BOOL finished = NO;
    void (^finish)(NSError *) = ^(NSError *error) {
        @synchronized (gate) {
            if (finished) return;
            finished = YES;
        }
        completion(error);
    };
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        finish(FIRespringError(3, @"系统未响应注销请求，请稍后重试。"));
    });
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        @try {
            static dispatch_once_t once;
            dispatch_once(&once, ^{
                // 明确加载系统框架，避免仅动态类查找时被链接器移除未引用的框架。
                if (!NSClassFromString(@"SBSRelaunchAction")) dlopen("/System/Library/PrivateFrameworks/SpringBoardServices.framework/SpringBoardServices", RTLD_LAZY | RTLD_LOCAL);
                if (!NSClassFromString(@"FBSSystemService")) dlopen("/System/Library/PrivateFrameworks/FrontBoardServices.framework/FrontBoardServices", RTLD_LAZY | RTLD_LOCAL);
            });
            Class actionClass = NSClassFromString(@"SBSRelaunchAction");
            Class serviceClass = NSClassFromString(@"FBSSystemService");
            Method factory = actionClass ? class_getClassMethod(actionClass, @selector(actionWithReason:options:targetURL:)) : NULL;
            Method shared = serviceClass ? class_getClassMethod(serviceClass, @selector(sharedService)) : NULL;
            Method send = serviceClass ? class_getInstanceMethod(serviceClass, @selector(sendActions:withResult:)) : NULL;
            BOOL available = factory && shared && send && method_getNumberOfArguments(factory) == 5
                && method_getNumberOfArguments(shared) == 2 && method_getNumberOfArguments(send) == 4
                && FIMethodHasWordArguments(send, 2);
            if (available) {
                char *factoryReturn = method_copyReturnType(factory);
                char *sharedReturn = method_copyReturnType(shared);
                available = FIRespringTypeMatches(factoryReturn, "@") && FIRespringTypeMatches(sharedReturn, "@");
                free(factoryReturn); free(sharedReturn);
                for (unsigned int index = 2; available && index < 5; index++) {
                    char *type = method_copyArgumentType(factory, index);
                    available = FIRespringTypeMatches(type, index == 3 ? "cCsSiIlLqQ" : "@");
                    free(type);
                }
                for (unsigned int index = 2; available && index < 4; index++) {
                    char *type = method_copyArgumentType(send, index);
                    available = FIRespringTypeMatches(type, "@");
                    free(type);
                }
            }
            if (!available) { finish(FIRespringError(1, @"当前系统暂不支持此注销操作。")); return; }
            @synchronized (gate) { if (finished) return; }
            // 补充头文件明确 4 为淡出过渡；不附带返回设置页面的 URL。
            FISBSRelaunchAction *action = [(id)actionClass actionWithReason:@"RestartRenderServer" options:4 targetURL:nil];
            FIFBSSystemService *service = [(id)serviceClass sharedService];
            // 系统工厂若迟到返回，已结束的请求不能再发出注销动作。
            @synchronized (gate) { if (finished) return; }
            if (!action || !service) { finish(FIRespringError(2, @"系统无法创建注销请求，请稍后重试。")); return; }
            [service sendActions:[NSSet setWithObject:action] withResult:^(NSError *error) {
                if ([error isKindOfClass:NSError.class]) NSLog(@"[BetteriOS] 注销被系统拒绝：%@ (%ld)", error.domain, (long)error.code);
                finish(error ? FIRespringError(2, @"系统未接受注销请求，请稍后重试。") : nil);
            }];
        } @catch (NSException *exception) {
            static dispatch_once_t once;
            FILogCompatibilityException(exception, @"请求注销", &once);
            finish(FIRespringError(2, @"系统无法执行注销请求，请稍后重试。"));
        }
    });
}
@end
