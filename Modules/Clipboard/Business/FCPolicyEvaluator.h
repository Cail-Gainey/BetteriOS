// 剪贴板读写规则和系统豁免判定；业务层单向使用配置存储。
#pragma once
#import "../Infrastructure/FCConfigStore.h"
NS_ASSUME_NONNULL_BEGIN
/** 判定读写策略和必要的系统服务豁免，保留源实现的优先级。 */
@interface FCPolicyEvaluator : NSObject
/** 使用指定配置存储创建业务判定器。 */
- (instancetype)initWithStore:(FCConfigStore *)store;
/** 返回应用规则或全局默认规则；总开关关闭时允许。 */
- (FCPolicy)effectivePolicyForBundleID:(NSString *)bundleID operation:(FCOperationType)operation;
/** 判断应用是否属于必须放行的系统进程。 */
- (BOOL)isCriticalSystemProcess:(NSString *)bundleID;
/** 在缺少进程名时按应用身份判定系统豁免。 */
- (BOOL)shouldIgnoreBundleID:(NSString *)bundleID isApplication:(BOOL)isApp;
/** 按系统服务过滤、显式规则及后台进程配置判定豁免。 */
- (BOOL)shouldIgnoreBundleID:(NSString *)bundleID processName:(nullable NSString *)processName isApplication:(BOOL)isApp;
@end
NS_ASSUME_NONNULL_END
