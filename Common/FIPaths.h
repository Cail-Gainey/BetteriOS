#ifndef FI_PATHS_H
#define FI_PATHS_H

#import <Foundation/Foundation.h>

#if (defined(FC_SCHEME_ROOTHIDE) || defined(THEOS_PACKAGE_SCHEME_ROOTHIDE)) && __has_include(<roothide.h>)
#import <roothide.h>
#define FC_IS_ROOTHIDE 1
/** 按当前越狱方案转换安装资源路径。 */
static inline NSString *FIJailbreakRootPath(NSString *path) {
    return jbroot(path);
}
/** 返回当前越狱打包方案名称。 */
static inline NSString *FIJailbreakSchemeName(void) {
    return @"RootHide";
}
#elif (defined(FC_SCHEME_ROOTLESS) || defined(THEOS_PACKAGE_SCHEME_ROOTLESS)) && __has_include(<rootless.h>)
#import <rootless.h>
#define FC_IS_ROOTLESS 1
/** 按当前越狱方案转换安装资源路径。 */
static inline NSString *FIJailbreakRootPath(NSString *path) {
    return ROOT_PATH_NS(path);
}
/** 返回当前越狱打包方案名称。 */
static inline NSString *FIJailbreakSchemeName(void) {
    return @"Rootless";
}
#else
/** 按当前越狱方案转换安装资源路径。 */
static inline NSString *FIJailbreakRootPath(NSString *path) {
#if defined(FC_SCHEME_ROOTLESS) || defined(THEOS_PACKAGE_SCHEME_ROOTLESS)
    if ([path hasPrefix:@"/var/jb"]) {
        return path;
    }
    return [@"/var/jb" stringByAppendingPathComponent:path];
#else
    return path;
#endif
}

/** 返回当前越狱打包方案名称。 */
static inline NSString *FIJailbreakSchemeName(void) {
#if defined(FC_SCHEME_ROOTHIDE) || defined(THEOS_PACKAGE_SCHEME_ROOTHIDE)
    return @"RootHide";
#elif defined(FC_SCHEME_ROOTLESS) || defined(THEOS_PACKAGE_SCHEME_ROOTLESS)
    return @"Rootless";
#else
    if ([[NSFileManager defaultManager] fileExistsAtPath:@"/var/jb"]) {
        return @"Rootless";
    }
    return @"Rootful / Standard";
#endif
}
#endif

#endif /* FI_PATHS_H */
