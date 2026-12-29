// Darwin 令牌由通道持有，释放时统一取消。
#import "FICapabilityProbe.h"
#import <notify.h>
@interface FICapabilityProbe ()
@property (nonatomic, strong) NSMutableArray<NSNumber *> *responseTokens;
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSNumber *> *requestTokens;
@end
@implementation FICapabilityProbe
- (instancetype)init {
    if ((self = [super init])) {
        _responseTokens = [NSMutableArray array];
        _requestTokens = [NSMutableDictionary dictionary];
    }
    return self;
}
- (void)dealloc {
    for (NSNumber *token in self.responseTokens) notify_cancel(token.intValue);
    for (NSNumber *token in self.requestTokens.allValues) notify_cancel(token.intValue);
}
- (void)startForFeatures:(NSArray<NSDictionary *> *)features handler:(void (^)(uint64_t, NSDictionary *))handler {
    if (self.responseTokens.count > 0) return;
    for (NSDictionary *feature in features) {
        NSString *name = [NSString stringWithFormat:@"com.gainey.betterios.%@.daemonProbeResponse", feature[@"identifier"]];
        int token = NOTIFY_TOKEN_INVALID;
        uint32_t status = notify_register_dispatch(name.UTF8String, &token, dispatch_get_main_queue(), ^(int received) {
            uint64_t state = 0;
            if (notify_get_state(received, &state) == NOTIFY_STATUS_OK) handler(state, feature);
        });
        if (status == NOTIFY_STATUS_OK) [self.responseTokens addObject:@(token)];
        else NSLog(@"[BetteriOS] 注册能力响应失败：%@，%u", name, status);
    }
}
- (BOOL)sendSequence:(uint64_t)sequence forIdentifier:(NSString *)identifier {
    NSString *name = [NSString stringWithFormat:@"com.gainey.betterios.%@.daemonProbeRequest", identifier];
    NSNumber *cached = self.requestTokens[identifier];
    int token = cached ? cached.intValue : NOTIFY_TOKEN_INVALID;
    if (token == NOTIFY_TOKEN_INVALID) {
        if (notify_register_check(name.UTF8String, &token) != NOTIFY_STATUS_OK) return NO;
        self.requestTokens[identifier] = @(token);
    }
    return notify_set_state(token, sequence) == NOTIFY_STATUS_OK && notify_post(name.UTF8String) == NOTIFY_STATUS_OK;
}
@end
