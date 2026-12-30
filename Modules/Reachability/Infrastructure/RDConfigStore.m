// 配置读写沿用公共偏好通道，运行时通过原子属性读取已缓存的开关。
#import "RDConfigStore.h"
#import "../../../Common/FIFeatureCatalog.h"
#import <notify.h>

@interface RDConfigStore ()
@property (atomic, assign, readwrite) BOOL enabled;
@property (nonatomic, assign) int configToken;
@end

@implementation RDConfigStore
+ (instancetype)sharedStore {
    static RDConfigStore *store;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ store = [self new]; });
    return store;
}
- (instancetype)init {
    if ((self = [super init])) {
        _configToken = NOTIFY_TOKEN_INVALID;
        [self reload];
    }
    return self;
}
- (void)dealloc {
    if (_configToken != NOTIFY_TOKEN_INVALID) notify_cancel(_configToken);
}
- (void)reload {
    self.enabled = FIFeatureIsEnabled(FIReachabilityFeature());
}
- (void)startListening {
    if (self.configToken != NOTIFY_TOKEN_INVALID) return;
    NSString *notification = FIReachabilityFeature()[@"notification"];
    __weak typeof(self) weakSelf = self;
    int token = NOTIFY_TOKEN_INVALID;
    uint32_t status = notify_register_dispatch(notification.UTF8String, &token, dispatch_get_main_queue(), ^(int received) {
        [weakSelf reload];
    });
    if (status == NOTIFY_STATUS_OK) self.configToken = token;
    else NSLog(@"[BetteriOS.Reachability] 注册配置通知失败：%u", status);
}
@end
