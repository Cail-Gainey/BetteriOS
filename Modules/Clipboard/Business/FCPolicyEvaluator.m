// 保持系统豁免与应用规则的完整判定流程。
#import "FCPolicyEvaluator.h"
@interface FCPolicyEvaluator ()
@property (nonatomic, strong) FCConfigStore *store;
@property (nonatomic, strong) NSSet<NSString *> *criticalProcesses;
@property (nonatomic, strong) NSSet<NSString *> *systemServiceNames;
@end
@implementation FCPolicyEvaluator
- (instancetype)initWithStore:(FCConfigStore *)store {
    if ((self = [super init])) {
        _store = store;
        // 必须保留的系统进程与按职责限定的后台服务。
        _criticalProcesses = [NSSet setWithArray:@[
            @"com.apple.springboard",
            @"com.apple.SpringBoard",
            @"com.apple.pasteboard.pasted",
            @"com.apple.Pasteboard",
            @"com.apple.backboardd",
            @"com.apple.Preferences",
            @"com.apple.InputUI",
            @"com.apple.UIKit.KeyboardManagement",
            @"com.apple.AccessibilityUIServer",
            @"com.apple.UserNotificationsUI",
            @"com.apple.loginwindow",
        ]];
        // 限定建议、智能分析和跨设备后台服务，不扩大为所有 Apple 应用。
        _systemServiceNames = [NSSet setWithArray:@[
            @"suggestd", @"duetexpertd", @"coreduetd", @"knowledge-agent",
            @"proactiveeventtrackerd", @"contextstored", @"intelligenced",
            @"assistantd", @"siriknowledged", @"sharingd", @"useractivityd",
        ]];
    }
    return self;
}
- (FCPolicy)effectivePolicyForBundleID:(NSString *)bundleID operation:(FCOperationType)operation {
    NSDictionary *snapshot = [self.store configurationSnapshotForBundleID:bundleID];
    if (![snapshot[@"enabled"] boolValue]) return FCPolicyAlwaysAllow;
    NSString *ruleKey = operation == FCOperationWrite ? @"writePolicy" : @"readPolicy";
    FCPolicy specific = [snapshot[ruleKey] integerValue];
    if (specific != FCPolicyFollowDefault) return specific;
    NSString *defaultKey = operation == FCOperationWrite ? @"defaultWritePolicy" : @"defaultReadPolicy";
    return [snapshot[defaultKey] integerValue];
}


- (BOOL)isCriticalSystemProcess:(NSString *)bundleID {
    if (bundleID.length == 0) return NO;
    return [self.criticalProcesses containsObject:bundleID];
}

- (BOOL)shouldIgnoreBundleID:(NSString *)bundleID isApplication:(BOOL)isApp {
    return [self shouldIgnoreBundleID:bundleID processName:nil isApplication:isApp];
}

- (BOOL)shouldIgnoreBundleID:(NSString *)bundleID processName:(nullable NSString *)processName isApplication:(BOOL)isApp {
    if (bundleID.length == 0) return YES;
    if ([self isCriticalSystemProcess:bundleID]) {
        return YES;
    }
    // 普通应用沿用显式规则优先级；开启服务过滤后，先放行已识别系统服务。
    NSDictionary *snapshot = [self.store configurationSnapshotForBundleID:bundleID];
    BOOL hasExplicitRule = [snapshot[@"hasExplicitRule"] boolValue];
    BOOL ignoreDaemons = [snapshot[@"ignoreSystemDaemons"] boolValue];
    BOOL filterServices = [snapshot[@"filterSystemServices"] boolValue];
    if (filterServices) {
        BOOL appleIdentity = [bundleID hasPrefix:@"com.apple."];
        if (appleIdentity && [self.systemServiceNames containsObject:bundleID.pathExtension.lowercaseString]) return YES;

        // 进程名只辅助非应用身份，不能因普通应用名称相似而绕过其规则。
        if (!isApp) {
            NSString *name = processName.lastPathComponent.lowercaseString;
            if ([name hasPrefix:@"com.apple."]) name = name.pathExtension;
            if (appleIdentity && name.length > 0 && [self.systemServiceNames containsObject:name]) return YES;
            if ([self.systemServiceNames containsObject:bundleID.lowercaseString]) return YES;

            NSArray<NSString *> *parts = [bundleID componentsSeparatedByString:@"."];
            if (parts.count >= 3 && [parts[0] isEqualToString:@"pid"]) {
                long long pid = parts[1].longLongValue;
                if (pid > 0 && [parts[1] isEqualToString:[NSString stringWithFormat:@"%lld", pid]]) {
                    NSString *fallbackName = [[parts subarrayWithRange:NSMakeRange(2, parts.count - 2)] componentsJoinedByString:@"."].lowercaseString;
                    if ([fallbackName hasPrefix:@"com.apple."]) fallbackName = fallbackName.pathExtension;
                    if ([self.systemServiceNames containsObject:fallbackName] ||
                        (name.length > 0 && [self.systemServiceNames containsObject:name])) return YES;
                }
            }
        }
    }
    if (hasExplicitRule) {
        return NO;
    }
    if (ignoreDaemons && !isApp) {
        // Non-GUI system daemons (e.g. sharingd for Universal Clipboard, useractivityd, etc.)
        return YES;
    }
    return NO;
}

@end
