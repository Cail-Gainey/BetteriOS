// 跳转请求与历史记录的数据模型序列化。
#import "AJTypes.h"
@implementation AJJumpRequest
@end

@implementation AJLogEntry

- (NSDictionary<NSString *, id> *)toDictionary {
    return @{
        @"sourceBundleID": self.sourceBundleID ?: @"",
        @"sourceAppName":  self.sourceAppName ?: @"",
        @"targetBundleID": self.targetBundleID ?: @"",
        @"targetAppName":  self.targetAppName ?: @"",
        @"urlString":      self.urlString ?: @"",
        @"jumpKind":       @(self.jumpKind),
        @"outcome":        @(self.outcome),
        @"timestamp":      @(self.timestamp),
    };
}

+ (nullable instancetype)fromDictionary:(NSDictionary *)dict {
    if (![dict isKindOfClass:NSDictionary.class]) return nil;
    NSString *targetID = [dict[@"targetBundleID"] isKindOfClass:NSString.class] ? dict[@"targetBundleID"] : @"";
    if (targetID.length == 0) return nil;
    AJLogEntry *entry = [[AJLogEntry alloc] init];
    entry.sourceBundleID = [dict[@"sourceBundleID"] isKindOfClass:NSString.class] ? dict[@"sourceBundleID"] : @"";
    entry.sourceAppName  = [dict[@"sourceAppName"] isKindOfClass:NSString.class] ? dict[@"sourceAppName"] : entry.sourceBundleID;
    entry.targetBundleID = targetID;
    entry.targetAppName  = [dict[@"targetAppName"] isKindOfClass:NSString.class] ? dict[@"targetAppName"] : targetID;
    NSString *url = [dict[@"urlString"] isKindOfClass:NSString.class] ? dict[@"urlString"] : nil;
    entry.urlString = url.length > 0 ? url : nil;
    entry.jumpKind  = [dict[@"jumpKind"] respondsToSelector:@selector(integerValue)] ? (AJJumpKind)[dict[@"jumpKind"] integerValue] : AJJumpKindURLScheme;
    entry.outcome   = [dict[@"outcome"] respondsToSelector:@selector(integerValue)] ? (AJLogOutcome)[dict[@"outcome"] integerValue] : AJLogOutcomeBlocked;
    entry.timestamp = [dict[@"timestamp"] respondsToSelector:@selector(doubleValue)] ? [dict[@"timestamp"] doubleValue] : 0;
    return entry;
}

@end
