// 参数化的偏好通道供各模块与设置共用，调用方显式决定域和用户。
#pragma once
#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>
#import <notify.h>

/** 同步后读取指定偏好；不存在时返回 nil。 */
static inline id FIReadPreferenceObject(NSString *domain, NSString *user, NSString *key) {
    CFPreferencesSynchronize((__bridge CFStringRef)domain, (__bridge CFStringRef)user, kCFPreferencesAnyHost);
    CFPropertyListRef value = CFPreferencesCopyValue((__bridge CFStringRef)key, (__bridge CFStringRef)domain,
                                                    (__bridge CFStringRef)user, kCFPreferencesAnyHost);
    return value ? CFBridgingRelease(value) : nil;
}

/** 写入并同步指定偏好；nil 删除该键，返回持久化是否成功。 */
static inline BOOL FIWritePreferenceObject(NSString *domain, NSString *user, NSString *key, id value) {
    CFPreferencesSetValue((__bridge CFStringRef)key, (__bridge CFPropertyListRef)value,
                         (__bridge CFStringRef)domain, (__bridge CFStringRef)user, kCFPreferencesAnyHost);
    return CFPreferencesSynchronize((__bridge CFStringRef)domain, (__bridge CFStringRef)user, kCFPreferencesAnyHost);
}

/** 成功持久化后广播配置变更；写入失败时不通知其他进程重载。 */
static inline BOOL FIWritePreferenceObjectAndNotify(NSString *domain, NSString *user, NSString *key, id value, NSString *notification) {
    if (!FIWritePreferenceObject(domain, user, key, value)) return NO;
    uint32_t status = notify_post(notification.UTF8String);
    if (status != NOTIFY_STATUS_OK) NSLog(@"[BetteriOS] 配置变更通知失败：%@，%u", notification, status);
    return YES;
}
