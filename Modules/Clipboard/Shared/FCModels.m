// 模块数据模型的属性列表序列化与反序列化。
#import "FCModels.h"
@implementation FCAppRule

+ (instancetype)ruleWithRead:(FCPolicy)readPolicy write:(FCPolicy)writePolicy {
    FCAppRule *rule = [[FCAppRule alloc] init];
    rule.readPolicy = readPolicy;
    rule.writePolicy = writePolicy;
    return rule;
}

+ (instancetype)defaultFollowingRule {
    return [self ruleWithRead:FCPolicyFollowDefault write:FCPolicyFollowDefault];
}

- (NSDictionary<NSString *, NSNumber *> *)toDictionary {
    return @{
        @"read": @(self.readPolicy),
        @"write": @(self.writePolicy),
    };
}

+ (instancetype)fromDictionary:(nullable NSDictionary *)dict {
    if (![dict isKindOfClass:[NSDictionary class]]) {
        return [self defaultFollowingRule];
    }
    NSNumber *r = dict[@"read"];
    NSNumber *w = dict[@"write"];
    FCPolicy rp = [r isKindOfClass:[NSNumber class]] ? (FCPolicy)r.integerValue : FCPolicyFollowDefault;
    FCPolicy wp = [w isKindOfClass:[NSNumber class]] ? (FCPolicy)w.integerValue : FCPolicyFollowDefault;
    return [self ruleWithRead:rp write:wp];
}

- (BOOL)isDefault {
    return (self.readPolicy == FCPolicyFollowDefault && self.writePolicy == FCPolicyFollowDefault);
}

@end

@implementation FCLogEntry

- (NSDictionary *)toDictionary {
    NSMutableDictionary *d = [NSMutableDictionary dictionaryWithCapacity:7];
    d[@"bundleID"]  = self.bundleID ?: @"";
    d[@"appName"]   = self.appName ?: (self.bundleID ?: @"未知应用");
    d[@"operation"] = @(self.operation);
    d[@"outcome"]   = @(self.outcome);
    d[@"dataType"]  = self.dataType ?: @"";
    d[@"timestamp"] = @(self.timestamp);
    if (self.preview.length > 0) {
        d[@"preview"] = self.preview;
    }
    return [d copy];
}

+ (nullable instancetype)fromDictionary:(nullable NSDictionary *)dict {
    if (![dict isKindOfClass:[NSDictionary class]]) return nil;
    FCLogEntry *e = [[FCLogEntry alloc] init];
    e.bundleID  = [dict[@"bundleID"] isKindOfClass:[NSString class]] ? dict[@"bundleID"] : @"";
    e.appName   = [dict[@"appName"] isKindOfClass:[NSString class]] ? dict[@"appName"] : e.bundleID;
    e.operation = [dict[@"operation"] isKindOfClass:[NSNumber class]] ? (FCOperationType)[dict[@"operation"] integerValue] : FCOperationRead;
    e.outcome   = [dict[@"outcome"] isKindOfClass:[NSNumber class]] ? (FCLogOutcome)[dict[@"outcome"] integerValue] : FCLogOutcomeBlocked;
    e.dataType  = [dict[@"dataType"] isKindOfClass:[NSString class]] ? dict[@"dataType"] : @"";
    e.preview   = [dict[@"preview"] isKindOfClass:[NSString class]] ? dict[@"preview"] : nil;
    e.timestamp = [dict[@"timestamp"] isKindOfClass:[NSNumber class]] ? [dict[@"timestamp"] doubleValue] : 0;
    return e;
}

@end

@implementation FCPromptRequest

- (NSDictionary *)toDictionary {
    NSMutableDictionary *d = [NSMutableDictionary dictionaryWithCapacity:10];
    d[@"seq"]            = @(self.requestSeq);
    d[@"requestID"]      = self.requestID ?: [[NSUUID UUID] UUIDString];
    d[@"bundleID"]       = self.bundleID ?: @"";
    d[@"operation"]      = @(self.operation);
    d[@"dataType"]       = self.dataType ?: @"";
    d[@"timeoutSeconds"] = @(self.timeoutSeconds > 0 ? self.timeoutSeconds : FCDefaultPromptTimeoutSeconds);
    d[@"isTestPrompt"]   = @(self.isTestPrompt);
    d[@"timestamp"]      = @(self.timestamp);
    d[@"previewStatus"]  = @(self.previewStatus);
    if (self.fallbackAppName.length > 0) {
        d[@"fallbackAppName"] = self.fallbackAppName;
    }
    if (self.preview.length > 0) {
        d[@"preview"] = self.preview;
    }
    return [d copy];
}

+ (nullable instancetype)fromDictionary:(nullable NSDictionary *)dict {
    if (![dict isKindOfClass:[NSDictionary class]]) return nil;
    NSString *reqID = dict[@"requestID"];
    NSString *bid   = dict[@"bundleID"];
    if (![reqID isKindOfClass:[NSString class]] || ![bid isKindOfClass:[NSString class]]) {
        return nil;
    }
    FCPromptRequest *req = [[FCPromptRequest alloc] init];
    req.requestSeq      = [dict[@"seq"] isKindOfClass:[NSNumber class]] ? [dict[@"seq"] unsignedLongLongValue] : 0;
    req.requestID       = reqID;
    req.bundleID        = bid;
    req.fallbackAppName = [dict[@"fallbackAppName"] isKindOfClass:[NSString class]] ? dict[@"fallbackAppName"] : nil;
    req.operation       = [dict[@"operation"] isKindOfClass:[NSNumber class]] ? (FCOperationType)[dict[@"operation"] integerValue] : FCOperationRead;
    req.dataType        = [dict[@"dataType"] isKindOfClass:[NSString class]] ? dict[@"dataType"] : @"";
    req.preview         = [dict[@"preview"] isKindOfClass:[NSString class]] ? dict[@"preview"] : nil;
    NSInteger status = [dict[@"previewStatus"] isKindOfClass:NSNumber.class] ? [dict[@"previewStatus"] integerValue] : FCPreviewUnknown;
    req.previewStatus = status >= FCPreviewUnknown && status <= FCPreviewConnectionFailed ? status : FCPreviewUnknown;
    req.timeoutSeconds  = [dict[@"timeoutSeconds"] isKindOfClass:[NSNumber class]]
        ? [dict[@"timeoutSeconds"] integerValue] : FCDefaultPromptTimeoutSeconds;
    req.isTestPrompt    = [dict[@"isTestPrompt"] isKindOfClass:[NSNumber class]] ? [dict[@"isTestPrompt"] boolValue] : NO;
    req.timestamp       = [dict[@"timestamp"] isKindOfClass:[NSNumber class]] ? [dict[@"timestamp"] doubleValue] : 0;
    return req;
}

@end

@implementation FCPromptResponse

- (NSDictionary *)toDictionary {
    return @{
        @"seq": @(self.requestSeq),
        @"requestID": self.requestID ?: @"",
        @"decision": @(self.decision),
    };
}

+ (nullable instancetype)fromDictionary:(nullable NSDictionary *)dict {
    if (![dict isKindOfClass:[NSDictionary class]]) return nil;
    NSString *reqID = dict[@"requestID"];
    if (![reqID isKindOfClass:[NSString class]]) return nil;
    FCPromptResponse *resp = [[FCPromptResponse alloc] init];
    resp.requestSeq = [dict[@"seq"] isKindOfClass:[NSNumber class]] ? [dict[@"seq"] unsignedLongLongValue] : 0;
    resp.requestID  = reqID;
    resp.decision   = [dict[@"decision"] isKindOfClass:[NSNumber class]] ? (FCPromptDecision)[dict[@"decision"] integerValue] : FCPromptDecisionTimeout;
    return resp;
}

@end
