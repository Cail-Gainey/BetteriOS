// 便捷访问私有接口的最小声明与精确签名检查。
#pragma once
#import <Foundation/Foundation.h>
#import "../../../../Common/FICompatibility.h"

NS_ASSUME_NONNULL_BEGIN

/** SpringBoard 管理下拉半屏的系统对象，只声明被拦截的方法。 */
@interface SBReachabilityManager : NSObject
/** 判断当前是否允许激活便捷访问。 */
- (BOOL)canActivateReachability;
/** 响应手势等来源触发的便捷访问激活。 */
- (void)_activateReachability:(id)gesture;
@end

/** 两个入口的参数数量与类型均匹配时才允许安装 Hook。 */
static inline BOOL RDHasCoreHookCapabilities(Class _Nullable managerClass) {
    if (!managerClass) return NO;
    Method canActivate = class_getInstanceMethod(managerClass, @selector(canActivateReachability));
    if (!canActivate || method_getNumberOfArguments(canActivate) != 2) return NO;
    char *returnType = method_copyReturnType(canActivate);
    const char *cursor = returnType;
    while (cursor && *cursor && strchr("rnNoORV", *cursor)) cursor++;
    BOOL valid = cursor && (*cursor == 'B' || *cursor == 'c');
    free(returnType);
    if (!valid) return NO;

    Method activate = class_getInstanceMethod(managerClass, @selector(_activateReachability:));
    if (!FIMethodHasWordArguments(activate, 1) || method_getNumberOfArguments(activate) != 3) return NO;
    char *argumentType = method_copyArgumentType(activate, 2);
    cursor = argumentType;
    while (cursor && *cursor && strchr("rnNoORV", *cursor)) cursor++;
    valid = cursor && *cursor == '@';
    free(argumentType);
    return valid;
}

NS_ASSUME_NONNULL_END
