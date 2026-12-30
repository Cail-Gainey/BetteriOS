// 只拦截便捷访问激活，关闭模块时完整调用系统原实现。
#import <Foundation/Foundation.h>
#import <notify.h>
#import <stdatomic.h>
#import "../../Infrastructure/RDConfigStore.h"
#import "../../Infrastructure/SpringBoard/RDSpringBoardHeaders.h"
#import "../../../../Common/FIFeatureCatalog.h"

static _Atomic BOOL gRDHooksInstalled = NO;
static int gRDProbeRequestToken = NOTIFY_TOKEN_INVALID;
static int gRDProbeResponseToken = NOTIFY_TOKEN_INVALID;

%group RDReachabilityHooks

%hook SBReachabilityManager

- (BOOL)canActivateReachability {
    if (atomic_load(&gRDHooksInstalled) && [RDConfigStore sharedStore].enabled) return NO;
    return %orig;
}

- (void)_activateReachability:(id)gesture {
    if (atomic_load(&gRDHooksInstalled) && [RDConfigStore sharedStore].enabled) return;
    %orig;
}

%end

%end

%ctor {
    @autoreleasepool {
        NSDictionary *feature = FIReachabilityFeature();
        if (!FIFeatureSupportsMajorVersion(feature, NSProcessInfo.processInfo.operatingSystemVersion.majorVersion)) return;
        [[RDConfigStore sharedStore] startListening];
        Class managerClass = NSClassFromString(@"SBReachabilityManager");
        BOOL compatible = RDHasCoreHookCapabilities(managerClass);
        if (compatible) {
            Method canActivate = class_getInstanceMethod(managerClass, @selector(canActivateReachability));
            Method activate = class_getInstanceMethod(managerClass, @selector(_activateReachability:));
            IMP originalCanActivate = method_getImplementation(canActivate);
            IMP originalActivate = method_getImplementation(activate);
            // 开关关闭时仍安装可直通的 Hook，以便再次开启无需注销。
            %init(RDReachabilityHooks);
            atomic_store(&gRDHooksInstalled,
                method_getImplementation(class_getInstanceMethod(managerClass, @selector(canActivateReachability))) != originalCanActivate
                && method_getImplementation(class_getInstanceMethod(managerClass, @selector(_activateReachability:))) != originalActivate);
        } else {
            NSLog(@"[BetteriOS.Reachability] 缺少兼容的便捷访问接口，跳过安装 Hook");
        }

        // 关闭或接口缺失时仍响应探测；首页只接受本次序号和已安装的完整能力。
        uint32_t status = notify_register_check("com.gainey.betterios.reachability.daemonProbeResponse", &gRDProbeResponseToken);
        if (status != NOTIFY_STATUS_OK) {
            NSLog(@"[BetteriOS.Reachability] 注册能力响应失败：%u", status);
            return;
        }
        status = notify_register_dispatch("com.gainey.betterios.reachability.daemonProbeRequest", &gRDProbeRequestToken,
            dispatch_get_main_queue(), ^(int token) {
                uint64_t sequence = 0;
                if (notify_get_state(token, &sequence) != NOTIFY_STATUS_OK || sequence == 0
                    || sequence > 0x00FFFFFFFFFFFFFFULL) return;
                uint64_t capabilities = 1ULL | (compatible ? 1ULL << 2 : 0)
                    | (atomic_load(&gRDHooksInstalled) ? 1ULL << 1 : 0);
                if (notify_set_state(gRDProbeResponseToken, (sequence << 8) | capabilities) == NOTIFY_STATUS_OK) {
                    notify_post("com.gainey.betterios.reachability.daemonProbeResponse");
                }
            });
        if (status != NOTIFY_STATUS_OK) {
            notify_cancel(gRDProbeResponseToken);
            gRDProbeResponseToken = NOTIFY_TOKEN_INVALID;
            NSLog(@"[BetteriOS.Reachability] 注册能力请求失败：%u", status);
        }
    }
}
