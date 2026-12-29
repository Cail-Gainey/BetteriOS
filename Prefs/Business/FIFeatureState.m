// 能力未知、缺失与确认分别处理；过期响应不能覆盖新探测。
#import "FIFeatureState.h"
#import "../Infrastructure/FICapabilityProbe.h"
#import "../Infrastructure/FIRespringService.h"
#import "../../Common/FIFeatureCatalog.h"
@interface FIFeatureState ()
@property (nonatomic, strong) FICapabilityProbe *probe;
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSNumber *> *capabilities;
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSNumber *> *probeSequences;
@property (nonatomic, strong) NSMutableSet<NSString *> *probeAnswered;
@end
@implementation FIFeatureState
- (void)requestRespringWithCompletion:(void (^)(NSError * _Nullable))completion {
    [[FIRespringService new] requestWithCompletion:^(NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ completion(error); });
    }];
}
- (instancetype)init {
    if ((self = [super init])) {
        _probe = [FICapabilityProbe new];
        _capabilities = [NSMutableDictionary dictionary];
        _probeSequences = [NSMutableDictionary dictionary];
        _probeAnswered = [NSMutableSet set];
    }
    return self;
}
- (void)startWithChangeHandler:(void (^)(void))handler {
    __weak typeof(self) weakSelf = self;
    [self.probe startForFeatures:FIBuiltFeatures() handler:^(uint64_t state, NSDictionary *feature) {
        if ([weakSelf acceptProbeState:state forFeature:feature]) handler();
    }];
}
- (uint64_t)beginProbeForFeature:(NSDictionary *)feature {
    uint64_t sequence = 0;
    arc4random_buf(&sequence, sizeof(sequence));
    sequence = (sequence & 0x00FFFFFFFFFFFFFFULL) | 1;
    NSString *identifier = feature[@"identifier"];
    self.probeSequences[identifier] = @(sequence);
    [self.probeAnswered removeObject:identifier];
    [self.capabilities removeObjectForKey:identifier];
    return sequence;
}
- (void)dispatchProbeForIdentifier:(NSString *)identifier sequence:(uint64_t)sequence {
    if (self.probeSequences[identifier].unsignedLongLongValue != sequence) return;
    [self.probe sendSequence:sequence forIdentifier:identifier];
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 400 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
        typeof(self) strongSelf = weakSelf;
        if (!strongSelf || strongSelf.probeSequences[identifier].unsignedLongLongValue != sequence
            || [strongSelf.probeAnswered containsObject:identifier]) return;
        [strongSelf.probe sendSequence:sequence forIdentifier:identifier];
    });
}
- (BOOL)acceptProbeState:(uint64_t)state forFeature:(NSDictionary *)feature {
    NSString *identifier = feature[@"identifier"];
    if (identifier.length == 0) return NO;
    uint64_t expected = self.probeSequences[identifier].unsignedLongLongValue;
    if (expected == 0 || (state >> 8) != expected || (state & 1ULL) == 0) return NO;
    [self.probeAnswered addObject:identifier];
    uint64_t required = [feature[@"probeRequiredMask"] unsignedLongLongValue];
    BOOL supported = required != 0 && (state & required) == required;
    NSNumber *previous = self.capabilities[identifier];
    self.capabilities[identifier] = @(supported);
    return !previous || previous.boolValue != supported;
}
- (BOOL)isAvailable:(NSDictionary *)feature majorVersion:(NSInteger)major {
    if (!feature || !FIFeatureSupportsMajorVersion(feature, major)) return NO;
    return [self.capabilities[feature[@"identifier"]] boolValue];
}
- (BOOL)isEnabled:(NSDictionary *)feature majorVersion:(NSInteger)major {
    return [self isAvailable:feature majorVersion:major] && FIFeatureIsEnabled(feature);
}
- (BOOL)setEnabled:(BOOL)enabled forFeature:(NSDictionary *)feature majorVersion:(NSInteger)major {
    if (!feature || (enabled && ![self isAvailable:feature majorVersion:major])) return NO;
    id raw = FIReadPreferenceObject(feature[@"domain"], feature[@"user"], feature[@"configKey"]);
    NSMutableDictionary *config = [raw isKindOfClass:NSDictionary.class] ? [raw mutableCopy] : [NSMutableDictionary dictionary];
    config[@"enabled"] = @(enabled);
    return FIWritePreferenceObjectAndNotify(feature[@"domain"], feature[@"user"], feature[@"configKey"], config, feature[@"notification"]);
}
@end
