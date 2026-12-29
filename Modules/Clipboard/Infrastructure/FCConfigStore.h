// 剪贴板模块：迁移原实现，保留读写策略、异步回调与异常回退。
#import <Foundation/Foundation.h>
#import "../Shared/FCModels.h"

NS_ASSUME_NONNULL_BEGIN

/// Sandbox-safe shared configuration & log store backed by CFPreferences (`com.apple.Pasteboard`).
/** 负责剪贴板配置与访问记录的线程安全持久化。 */
@interface FCConfigStore : NSObject

/** 返回进程内共享配置存储。 */
+ (instancetype)sharedStore;

/// Reloads configuration from cfprefsd (call on Darwin configChanged notification).
/** 从偏好通道重新加载配置。 */
- (void)reload;

/// Global toggles & defaults
@property (nonatomic, assign) BOOL enabled;
@property (nonatomic, assign) FCPolicy defaultReadPolicy;
@property (nonatomic, assign) FCPolicy defaultWritePolicy;
@property (nonatomic, assign) BOOL showContentPreview;
@property (nonatomic, assign) NSInteger promptTimeoutSeconds;     // default: 15
@property (nonatomic, assign) NSInteger onceGraceWindowSeconds;   // default: 3
@property (nonatomic, assign) BOOL autoBlockWhenLocked;           // default: YES
@property (nonatomic, assign) BOOL bypassIOS16NativeAlert;        // default: YES
@property (nonatomic, assign) BOOL allowAuthenticatedPaste;       // default: NO
@property (nonatomic, assign) BOOL strictBlockMetadata;           // default: YES
@property (nonatomic, assign) BOOL ignoreSystemDaemons;           // default: YES
/// 开启后直接放行已识别系统服务，默认关闭以保留既有规则。
@property (nonatomic, assign) BOOL filterSystemServices;
@property (nonatomic, assign) BOOL enableLogs;                    // default: YES

/** 返回某应用的规则及配置数据快照，不执行业务判定。 */
- (NSDictionary<NSString *, id> *)configurationSnapshotForBundleID:(NSString *)bundleID;

/// Per-app rules
/** 返回指定应用规则的副本，避免调用方修改内部存储。 */
- (FCAppRule *)ruleForBundleID:(NSString *)bundleID;
/** 更新指定规则并持久化变更。 */
- (void)setPolicy:(FCPolicy)policy forBundleID:(NSString *)bundleID operation:(FCOperationType)operation;
/** 复制并保存应用的完整读写规则。 */
- (void)setRule:(FCAppRule *)rule forBundleID:(NSString *)bundleID;
/** 移除应用规则并通知运行时重载。 */
- (void)removeRuleForBundleID:(NSString *)bundleID;
/** 清除全部应用规则并通知运行时。 */
- (void)resetAllAppRules;
/** 返回所有已配置应用规则的独立副本。 */
- (NSDictionary<NSString *, FCAppRule *> *)allConfiguredRules;

/// Saves current config to CFPreferences and broadcasts Darwin notification.
/** 保存当前配置并通知使用方重载。 */
- (void)saveAndNotify;

/// Activity logs (ring buffer, newest first, max 200 entries)
/** 读取最近访问记录，按最新在前返回。 */
- (NSArray<FCLogEntry *> *)recentLogs;
/** 追加记录并执行容量限制。 */
- (void)appendLogEntry:(FCLogEntry *)entry;
/** 清空已保存的访问记录。 */
- (void)clearLogs;

@end

NS_ASSUME_NONNULL_END
