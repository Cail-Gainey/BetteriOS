// 剪贴板模块：迁移原实现，保留读写策略、异步回调与异常回退。
#import "FCConfigStore.h"
#import "FCPreferencesIO.h"
#import <notify.h>

static const NSUInteger FCMaxLogEntries = 200;

@interface FCConfigStore ()
@property (nonatomic, strong) dispatch_queue_t lockQueue;
@property (nonatomic, strong) NSMutableDictionary<NSString *, FCAppRule *> *appRules;
@end

@implementation FCConfigStore {
    BOOL _enabled;
    FCPolicy _defaultReadPolicy;
    FCPolicy _defaultWritePolicy;
    BOOL _showContentPreview;
    NSInteger _promptTimeoutSeconds;
    NSInteger _onceGraceWindowSeconds;
    BOOL _autoBlockWhenLocked;
    BOOL _bypassIOS16NativeAlert;
    BOOL _allowAuthenticatedPaste;
    BOOL _strictBlockMetadata;
    BOOL _ignoreSystemDaemons;
    BOOL _filterSystemServices;
    BOOL _enableLogs;
}

+ (instancetype)sharedStore {
    static FCConfigStore *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[FCConfigStore alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _lockQueue = dispatch_queue_create("com.gainey.betterios.clipboard.configStore", DISPATCH_QUEUE_SERIAL);
        _appRules = [NSMutableDictionary dictionary];
        [self applyDefaultsLocked];
        [self reload];
    }
    return self;
}

- (void)applyDefaultsLocked {
    _enabled = YES;
    _defaultReadPolicy = FCPolicyAsk;
    _defaultWritePolicy = FCPolicyAsk;
    _showContentPreview = YES;
    _promptTimeoutSeconds = FCDefaultPromptTimeoutSeconds;
    _onceGraceWindowSeconds = FCDefaultGraceWindowSeconds;
    _autoBlockWhenLocked = YES;
    _bypassIOS16NativeAlert = YES;
    _allowAuthenticatedPaste = NO;
    _strictBlockMetadata = YES;
    _ignoreSystemDaemons = YES;
    _filterSystemServices = NO;
    _enableLogs = YES;
    [_appRules removeAllObjects];
}

static BOOL FCBoolVal(NSDictionary *dict, NSString *key, BOOL fallback) {
    id v = dict[key];
    return [v respondsToSelector:@selector(boolValue)] ? [v boolValue] : fallback;
}

static NSInteger FCIntVal(NSDictionary *dict, NSString *key, NSInteger fallback) {
    id v = dict[key];
    return [v respondsToSelector:@selector(integerValue)] ? [v integerValue] : fallback;
}

- (void)reload {
    id raw = FCReadPreferenceObject(FCConfigPrefKey);
    dispatch_sync(self.lockQueue, ^{
        [self applyDefaultsLocked];
        if (![raw isKindOfClass:[NSDictionary class]]) {
            return;
        }
        NSDictionary *d = (NSDictionary *)raw;
        self->_enabled                 = FCBoolVal(d, @"enabled", YES);
        self->_defaultReadPolicy       = (FCPolicy)FCIntVal(d, @"defaultReadPolicy", FCPolicyAsk);
        self->_defaultWritePolicy      = (FCPolicy)FCIntVal(d, @"defaultWritePolicy", FCPolicyAsk);
        self->_showContentPreview      = FCBoolVal(d, @"showContentPreview", YES);
        self->_promptTimeoutSeconds    = MAX(FCMinimumPromptTimeoutSeconds, MIN(FCMaximumPromptTimeoutSeconds,
                                            FCIntVal(d, @"promptTimeoutSeconds", FCDefaultPromptTimeoutSeconds)));
        self->_onceGraceWindowSeconds  = MAX(0, MIN(FCMaximumGraceWindowSeconds,
                                            FCIntVal(d, @"onceGraceWindowSeconds", FCDefaultGraceWindowSeconds)));
        self->_autoBlockWhenLocked     = FCBoolVal(d, @"autoBlockWhenLocked", YES);
        self->_bypassIOS16NativeAlert  = FCBoolVal(d, @"bypassIOS16NativeAlert", YES);
        self->_allowAuthenticatedPaste = FCBoolVal(d, @"allowAuthenticatedPaste", NO);
        self->_strictBlockMetadata     = FCBoolVal(d, @"strictBlockMetadata", YES);
        self->_ignoreSystemDaemons     = FCBoolVal(d, @"ignoreSystemDaemons", YES);
        self->_filterSystemServices    = FCBoolVal(d, @"filterSystemServices", NO);
        self->_enableLogs              = FCBoolVal(d, @"enableLogs", YES);

        NSDictionary *rules = d[@"appRules"];
        if ([rules isKindOfClass:[NSDictionary class]]) {
            [rules enumerateKeysAndObjectsUsingBlock:^(id key, id obj, BOOL *stop) {
                if ([key isKindOfClass:[NSString class]] && [obj isKindOfClass:[NSDictionary class]]) {
                    FCAppRule *rule = [FCAppRule fromDictionary:obj];
                    if (!rule.isDefault) {
                        self.appRules[(NSString *)key] = rule;
                    }
                }
            }];
        }
    });
}

- (NSDictionary *)serializeLocked {
    NSMutableDictionary *serializedRules = [NSMutableDictionary dictionaryWithCapacity:self.appRules.count];
    [self.appRules enumerateKeysAndObjectsUsingBlock:^(NSString *bundleID, FCAppRule *rule, BOOL *stop) {
        if (!rule.isDefault) {
            serializedRules[bundleID] = [rule toDictionary];
        }
    }];
    return @{
        @"enabled":                 @(_enabled),
        @"defaultReadPolicy":       @(_defaultReadPolicy),
        @"defaultWritePolicy":      @(_defaultWritePolicy),
        @"showContentPreview":      @(_showContentPreview),
        @"promptTimeoutSeconds":    @(_promptTimeoutSeconds),
        @"onceGraceWindowSeconds":  @(_onceGraceWindowSeconds),
        @"autoBlockWhenLocked":     @(_autoBlockWhenLocked),
        @"bypassIOS16NativeAlert":  @(_bypassIOS16NativeAlert),
        @"allowAuthenticatedPaste": @(_allowAuthenticatedPaste),
        @"strictBlockMetadata":     @(_strictBlockMetadata),
        @"ignoreSystemDaemons":     @(_ignoreSystemDaemons),
        @"filterSystemServices":    @(_filterSystemServices),
        @"enableLogs":              @(_enableLogs),
        @"appRules":                serializedRules,
    };
}

- (void)saveAndNotify {
    __block NSDictionary *snapshot = nil;
    dispatch_sync(self.lockQueue, ^{
        snapshot = [self serializeLocked];
    });
    FCWritePreferenceObject(FCConfigPrefKey, snapshot);
    notify_post(FCNotifyConfigChanged);
}

#pragma mark - Thread-safe Properties

#define FC_SYNTH_PROP(TYPE, GETTER, SETTER, IVAR) \
- (TYPE)GETTER { \
    __block TYPE val; \
    dispatch_sync(self.lockQueue, ^{ val = self->IVAR; }); \
    return val; \
} \
- (void)SETTER:(TYPE)val { \
    dispatch_sync(self.lockQueue, ^{ self->IVAR = val; }); \
}

FC_SYNTH_PROP(BOOL, enabled, setEnabled, _enabled)
FC_SYNTH_PROP(FCPolicy, defaultReadPolicy, setDefaultReadPolicy, _defaultReadPolicy)
FC_SYNTH_PROP(FCPolicy, defaultWritePolicy, setDefaultWritePolicy, _defaultWritePolicy)
FC_SYNTH_PROP(BOOL, showContentPreview, setShowContentPreview, _showContentPreview)
FC_SYNTH_PROP(NSInteger, promptTimeoutSeconds, setPromptTimeoutSeconds, _promptTimeoutSeconds)
FC_SYNTH_PROP(NSInteger, onceGraceWindowSeconds, setOnceGraceWindowSeconds, _onceGraceWindowSeconds)
FC_SYNTH_PROP(BOOL, autoBlockWhenLocked, setAutoBlockWhenLocked, _autoBlockWhenLocked)
FC_SYNTH_PROP(BOOL, bypassIOS16NativeAlert, setBypassIOS16NativeAlert, _bypassIOS16NativeAlert)
FC_SYNTH_PROP(BOOL, allowAuthenticatedPaste, setAllowAuthenticatedPaste, _allowAuthenticatedPaste)
FC_SYNTH_PROP(BOOL, strictBlockMetadata, setStrictBlockMetadata, _strictBlockMetadata)
FC_SYNTH_PROP(BOOL, ignoreSystemDaemons, setIgnoreSystemDaemons, _ignoreSystemDaemons)
FC_SYNTH_PROP(BOOL, filterSystemServices, setFilterSystemServices, _filterSystemServices)
FC_SYNTH_PROP(BOOL, enableLogs, setEnableLogs, _enableLogs)

#undef FC_SYNTH_PROP

/** 在同一次配置锁内返回规则及开关快照，供业务层一致地判定请求。 */
- (NSDictionary<NSString *, id> *)configurationSnapshotForBundleID:(NSString *)bundleID {
    __block NSDictionary *snapshot;
    dispatch_sync(self.lockQueue, ^{
        FCAppRule *rule = bundleID.length > 0 ? self.appRules[bundleID] : nil;
        snapshot = @{@"enabled": @(self->_enabled), @"hasExplicitRule": @(rule != nil),
            @"readPolicy": @(rule ? rule.readPolicy : FCPolicyFollowDefault),
            @"writePolicy": @(rule ? rule.writePolicy : FCPolicyFollowDefault),
            @"defaultReadPolicy": @(self->_defaultReadPolicy), @"defaultWritePolicy": @(self->_defaultWritePolicy),
            @"ignoreSystemDaemons": @(self->_ignoreSystemDaemons), @"filterSystemServices": @(self->_filterSystemServices)};
    });
    return snapshot;
}

#pragma mark - Per-App Rules

- (FCAppRule *)ruleForBundleID:(NSString *)bundleID {
    if (bundleID.length == 0) {
        return [FCAppRule defaultFollowingRule];
    }
    __block FCAppRule *result = nil;
    dispatch_sync(self.lockQueue, ^{
        FCAppRule *existing = self.appRules[bundleID];
        if (existing) {
            result = [FCAppRule ruleWithRead:existing.readPolicy write:existing.writePolicy];
        } else {
            result = [FCAppRule defaultFollowingRule];
        }
    });
    return result;
}

- (void)setPolicy:(FCPolicy)policy forBundleID:(NSString *)bundleID operation:(FCOperationType)operation {
    if (bundleID.length == 0) return;
    dispatch_sync(self.lockQueue, ^{
        FCAppRule *rule = self.appRules[bundleID];
        if (!rule) {
            rule = [FCAppRule defaultFollowingRule];
        }
        if (operation == FCOperationWrite) {
            rule.writePolicy = policy;
        } else {
            rule.readPolicy = policy;
        }
        if (rule.isDefault) {
            [self.appRules removeObjectForKey:bundleID];
        } else {
            self.appRules[bundleID] = rule;
        }
    });
    [self saveAndNotify];
}

- (void)setRule:(FCAppRule *)rule forBundleID:(NSString *)bundleID {
    if (bundleID.length == 0) return;
    dispatch_sync(self.lockQueue, ^{
        if (!rule || rule.isDefault) {
            [self.appRules removeObjectForKey:bundleID];
        } else {
            self.appRules[bundleID] = [FCAppRule ruleWithRead:rule.readPolicy write:rule.writePolicy];
        }
    });
    [self saveAndNotify];
}

- (void)removeRuleForBundleID:(NSString *)bundleID {
    if (bundleID.length == 0) return;
    dispatch_sync(self.lockQueue, ^{
        [self.appRules removeObjectForKey:bundleID];
    });
    [self saveAndNotify];
}

- (void)resetAllAppRules {
    dispatch_sync(self.lockQueue, ^{
        [self.appRules removeAllObjects];
    });
    [self saveAndNotify];
}

- (NSDictionary<NSString *, FCAppRule *> *)allConfiguredRules {
    __block NSMutableDictionary<NSString *, FCAppRule *> *copy = nil;
    dispatch_sync(self.lockQueue, ^{
        copy = [NSMutableDictionary dictionaryWithCapacity:self.appRules.count];
        [self.appRules enumerateKeysAndObjectsUsingBlock:^(NSString *key, FCAppRule *obj, BOOL *stop) {
            copy[key] = [FCAppRule ruleWithRead:obj.readPolicy write:obj.writePolicy];
        }];
    });
    return [copy copy];
}

#pragma mark - System Exemptions
#pragma mark - Activity Logs

- (NSArray<FCLogEntry *> *)recentLogs {
    id raw = FCReadPreferenceObject(FCLogsPrefKey);
    if (![raw isKindOfClass:[NSArray class]]) {
        return @[];
    }
    NSMutableArray<FCLogEntry *> *entries = [NSMutableArray array];
    for (id obj in (NSArray *)raw) {
        FCLogEntry *entry = [FCLogEntry fromDictionary:obj];
        if (entry) {
            [entries addObject:entry];
        }
    }
    return [entries copy];
}

- (void)appendLogEntry:(FCLogEntry *)entry {
    if (!entry || !self.enableLogs) return;
    dispatch_sync(self.lockQueue, ^{
        id raw = FCReadPreferenceObject(FCLogsPrefKey);
        NSMutableArray *list = [raw isKindOfClass:[NSArray class]]
            ? [NSMutableArray arrayWithArray:(NSArray *)raw]
            : [NSMutableArray array];
        [list insertObject:[entry toDictionary] atIndex:0];
        if (list.count > FCMaxLogEntries) {
            [list removeObjectsInRange:NSMakeRange(FCMaxLogEntries, list.count - FCMaxLogEntries)];
        }
        FCWritePreferenceObject(FCLogsPrefKey, list);
    });
    notify_post(FCNotifyLogsChanged);
}

- (void)clearLogs {
    dispatch_sync(self.lockQueue, ^{
        FCWritePreferenceObject(FCLogsPrefKey, @[]);
    });
    notify_post(FCNotifyLogsChanged);
}

@end
