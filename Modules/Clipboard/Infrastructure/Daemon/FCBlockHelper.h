// 剪贴板模块：迁移原实现，保留读写策略、异步回调与异常回退。
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, FCBlockFallbackKind) {
    FCBlockFallbackReadItem = 0,     // (NSData *, PBSecurityScopedURLWrapper *, NSError *)
    FCBlockFallbackDetectPatterns,   // (NSDictionary *, NSError *)
    FCBlockFallbackSavePasteboard,   // (NSUInteger, NSInteger, NSError *)
    FCBlockFallbackDeletePasteboard, // (NSInteger, NSError *)
    FCBlockFallbackGetPasteboard,    // (PBItemCollection *, NSError *)
};

/// Inspects an Objective-C block's runtime ABI signature and safely invokes it
/// with denial arguments (nil/0 for payload parameters, NSError for error parameter),
/// preventing register/stack mismatches across iOS 14/15/16/17+ XPC reply blocks.
/** 按系统回调签名安全返回剪贴板拒绝结果。 */
@interface FCBlockHelper : NSObject

/** 读取完成回调的运行时签名，避免错误参数类型破坏调用约定。 */
+ (nullable NSMethodSignature *)signatureForBlock:(id)block;

/// Invokes a pasteboard XPC completion block with a standardized "denied" error.
/** 按回调签名返回拒绝结果，保留系统调用约定。 */
+ (void)invokeDeniedCompletionBlock:(nullable id)completionBlock
                       fallbackKind:(FCBlockFallbackKind)kind
                        description:(NSString *)description;

/// Invokes a pasteboard XPC completion block returning an empty PBItemCollection (strict metadata block).
/** 按回调签名返回空剪贴板集合。 */
+ (void)invokeEmptyCollectionCompletionBlock:(nullable id)completionBlock
                             emptyCollection:(nullable id)emptyCollection;

@end

NS_ASSUME_NONNULL_END
