// 应用跳转模块设置页：Preferences 与 LaunchServices 私有声明（不依赖剪贴板模块）。
#ifndef AJ_PREFERENCES_HEADERS_H
#define AJ_PREFERENCES_HEADERS_H

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, AJPSCellType) {
    AJPSGroupCell    = 0,
    AJPSLinkCell     = 1,
    AJPSLinkListCell = 2,
    AJPSSwitchCell   = 6,
    AJPSButtonCell   = 13,
};

/** 声明系统 PSSpecifier 所需接口，避免依赖完整私有头文件。 */
@interface PSSpecifier : NSObject
@property (nonatomic, strong, nullable) NSString *identifier;
@property (nonatomic, strong, nullable) NSString *name;
@property (nonatomic, assign) SEL buttonAction;
/** 创建命名设置分组。 */
+ (instancetype)groupSpecifierWithName:(nullable NSString *)name;
/** 声明系统设置项工厂接口，按指定控件类型创建设置项。 */
+ (instancetype)preferenceSpecifierNamed:(nullable NSString *)name
                                  target:(nullable id)target
                                     set:(nullable SEL)setter
                                     get:(nullable SEL)getter
                                  detail:(nullable Class)detail
                                    cell:(NSInteger)cellType
                                    edit:(nullable Class)edit;
/** 设置系统设置项的控件属性。 */
- (void)setProperty:(nullable id)value forKey:(NSString *)key;
/** 读取系统设置项的控件属性。 */
- (nullable id)propertyForKey:(NSString *)key;
/** 设置枚举选项的存储值和显示标题。 */
- (void)setValues:(NSArray *)values titles:(NSArray<NSString *> *)titles;
@end

/** 声明系统 PSListController 所需接口，避免依赖完整私有头文件。 */
@interface PSListController : UIViewController <UITableViewDelegate, UITableViewDataSource> {
    NSArray *_specifiers;
}
@property (nonatomic, strong, readonly) UITableView *table;
/** 返回当前页面的设置项列表。 */
- (NSArray<PSSpecifier *> *)specifiers;
/** 重建并刷新当前页面的设置项。 */
- (void)reloadSpecifiers;
/** 查询表格位置对应的设置项。 */
- (nullable PSSpecifier *)specifierAtIndexPath:(NSIndexPath *)indexPath;
@end

/** 声明系统 AJPrefsLSApplicationProxy 所需接口，避免依赖完整私有头文件。 */
@interface AJPrefsLSApplicationProxy : NSObject
@property (nonatomic, readonly, nullable) NSString *bundleIdentifier;
@property (nonatomic, readonly, nullable) NSString *applicationType;
@property (nonatomic, readonly, nullable) NSArray<NSString *> *appTags;
/** 声明系统 applicationProxyForIdentifier 接口，调用前校验类型与可用性。 */
+ (nullable instancetype)applicationProxyForIdentifier:(NSString *)identifier;
/** 查询应用本地化名称。 */
- (nullable NSString *)localizedName;
/** 查询应用显示名称。 */
- (nullable NSString *)itemName;
@end

/** 声明系统 AJPrefsLSApplicationWorkspace 所需接口，避免依赖完整私有头文件。 */
@interface AJPrefsLSApplicationWorkspace : NSObject
/** 声明系统应用工作区接口，调用前检查可用性。 */
+ (nullable instancetype)defaultWorkspace;
/** 声明系统已安装应用枚举接口。 */
- (nullable NSArray<AJPrefsLSApplicationProxy *> *)allInstalledApplications;
@end

/** 声明系统 UIImage 所需接口，避免依赖完整私有头文件。 */
@interface UIImage (AJPrefsPrivateIcons)
/** 声明系统应用图标接口，调用前检查可用性。 */
+ (nullable UIImage *)_applicationIconImageForBundleIdentifier:(NSString *)bundleIdentifier
                                                        format:(int)format
                                                         scale:(CGFloat)scale;
@end

NS_ASSUME_NONNULL_END

#endif /* AJ_PREFERENCES_HEADERS_H */
