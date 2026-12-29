// 剪贴板规则、记录和询问载荷；各层共用，不访问系统或持久化。
#pragma once
#import "FCTypes.h"
NS_ASSUME_NONNULL_BEGIN
/** 应用独立读写规则的数据模型。 */
@interface FCAppRule : NSObject
@property (nonatomic, assign) FCPolicy readPolicy;
@property (nonatomic, assign) FCPolicy writePolicy;

/** 创建读写策略相互独立的应用规则。 */
+ (instancetype)ruleWithRead:(FCPolicy)readPolicy write:(FCPolicy)writePolicy;
/** 创建跟随全局默认策略的应用规则。 */
+ (instancetype)defaultFollowingRule;
/** 将模型序列化为属性列表字典。 */
- (NSDictionary<NSString *, NSNumber *> *)toDictionary;
/** 从属性列表字典还原模型并校验字段类型。 */
+ (instancetype)fromDictionary:(nullable NSDictionary *)dict;
/** 判断读写策略是否均跟随默认值。 */
- (BOOL)isDefault;
@end

/** 一次剪贴板访问结果的数据模型。 */
@interface FCLogEntry : NSObject
@property (nonatomic, copy) NSString *bundleID;
@property (nonatomic, copy) NSString *appName;
@property (nonatomic, assign) FCOperationType operation;
@property (nonatomic, assign) FCLogOutcome outcome;
@property (nonatomic, copy) NSString *dataType;
@property (nonatomic, copy, nullable) NSString *preview;
@property (nonatomic, assign) NSTimeInterval timestamp;

/** 将模型序列化为属性列表字典。 */
- (NSDictionary *)toDictionary;
/** 从属性列表字典还原模型并校验字段类型。 */
+ (nullable instancetype)fromDictionary:(nullable NSDictionary *)dict;
@end


/** 带序号的剪贴板询问请求模型。 */
@interface FCPromptRequest : NSObject
@property (nonatomic, assign) uint64_t requestSeq;
@property (nonatomic, copy) NSString *requestID;
@property (nonatomic, copy) NSString *bundleID;
@property (nonatomic, copy, nullable) NSString *fallbackAppName;
@property (nonatomic, assign) FCOperationType operation;
@property (nonatomic, copy) NSString *dataType;
@property (nonatomic, copy, nullable) NSString *preview;
/** 不含正文的获取与传输状态，供询问界面定位预览失败。 */
@property (nonatomic, assign) FCPreviewStatus previewStatus;
@property (nonatomic, assign) NSInteger timeoutSeconds;
@property (nonatomic, assign) BOOL isTestPrompt;
@property (nonatomic, assign) NSTimeInterval timestamp;

/** 将模型序列化为属性列表字典。 */
- (NSDictionary *)toDictionary;
/** 从属性列表字典还原模型并校验字段类型。 */
+ (nullable instancetype)fromDictionary:(nullable NSDictionary *)dict;
@end

/** 带请求身份的用户决策响应模型。 */
@interface FCPromptResponse : NSObject
@property (nonatomic, assign) uint64_t requestSeq;
@property (nonatomic, copy) NSString *requestID;
@property (nonatomic, assign) FCPromptDecision decision;

/** 将模型序列化为属性列表字典。 */
- (NSDictionary *)toDictionary;
/** 从属性列表字典还原模型并校验字段类型。 */
+ (nullable instancetype)fromDictionary:(nullable NSDictionary *)dict;
@end


NS_ASSUME_NONNULL_END
