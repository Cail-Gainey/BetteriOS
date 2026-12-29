// 剪贴板模块：迁移原实现，保留读写策略、异步回调与异常回退。
#ifndef FC_PREFERENCES_HEADERS_H
#define FC_PREFERENCES_HEADERS_H

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

// Minimal self-contained declarations for Apple's private Preferences.framework
// so Prefs compiles cleanly with any Theos or Xcode iOS SDK.

typedef NS_ENUM(NSInteger, PSCellType) {
    PSGroupCell = 0,
    PSLinkCell = 1,
    PSLinkListCell = 2,
    PSListItemCell = 3,
    PSTitleValueCell = 4,
    PSSliderCell = 5,
    PSSwitchCell = 6,
    PSStaticTextCell = 7,
    PSEditTextCell = 8,
    PSSegmentCell = 9,
    PSGiantIconCell = 10,
    PSGiantCell = 11,
    PSSecureEditTextCell = 12,
    PSButtonCell = 13,
    PSEditTextViewCell = 14,
};

/** 声明系统 PSSpecifier 所需接口，避免依赖完整私有头文件。 */
@interface PSSpecifier : NSObject
@property (nonatomic, strong, nullable) NSString *name;
@property (nonatomic, strong, nullable) NSString *identifier;
@property (nonatomic, assign) PSCellType cellType;
@property (nonatomic, assign, nullable) Class detailControllerClass;
@property (nonatomic, assign, nullable) SEL buttonAction;
/** 声明系统设置项工厂接口，按指定控件类型创建设置项。 */
+ (instancetype)preferenceSpecifierNamed:(nullable NSString *)title
                                  target:(nullable id)target
                                     set:(nullable SEL)set
                                     get:(nullable SEL)get
                                  detail:(nullable Class)detail
                                    cell:(PSCellType)cell
                                    edit:(nullable Class)edit;
/** 创建命名设置分组。 */
+ (instancetype)groupSpecifierWithName:(nullable NSString *)name;
/** 创建无标题设置分组。 */
+ (instancetype)emptyGroupSpecifier;
/** 设置系统设置项的控件属性。 */
- (void)setProperty:(nullable id)value forKey:(NSString *)key;
/** 读取系统设置项的控件属性。 */
- (nullable id)propertyForKey:(NSString *)key;
/** 设置枚举选项的存储值和显示标题。 */
- (void)setValues:(NSArray *)values titles:(NSArray<NSString *> *)titles;
@end

/** 声明系统 PSListController 所需接口，避免依赖完整私有头文件。 */
@interface PSListController : UIViewController <UITableViewDelegate, UITableViewDataSource> {
    NSArray<PSSpecifier *> *_specifiers;
}
@property (nonatomic, strong, readonly) UITableView *table;
/** 返回当前页面的设置项列表。 */
- (NSArray<PSSpecifier *> *)specifiers;
/** 查询表格位置对应的设置项。 */
- (nullable PSSpecifier *)specifierAtIndexPath:(NSIndexPath *)indexPath;
/** 重建并刷新当前页面的设置项。 */
- (void)reloadSpecifiers;
/** 刷新指定标识的设置项。 */
- (void)reloadSpecifierID:(NSString *)specifierID animated:(BOOL)animated;
/** 读取设置项对应的配置值。 */
- (nullable id)readPreferenceValue:(PSSpecifier *)specifier;
/** 校验并保存设置项对应的配置值。 */
- (void)setPreferenceValue:(nullable id)value specifier:(PSSpecifier *)specifier;
@end

/** 声明系统 UIImage 所需接口，避免依赖完整私有头文件。 */
@interface UIImage (FCPrefsPrivateIcons)
/** 声明系统应用图标接口，调用前检查可用性。 */
+ (nullable UIImage *)_applicationIconImageForBundleIdentifier:(NSString *)bundleIdentifier
                                                        format:(int)format
                                                         scale:(CGFloat)scale;
@end

/** 声明系统 FCPrefsLSApplicationProxy 所需接口，避免依赖完整私有头文件。 */
@interface FCPrefsLSApplicationProxy : NSObject
@property (nonatomic, readonly, nullable) NSString *bundleIdentifier;
@property (nonatomic, readonly, nullable) NSString *applicationType; // "User" / "System" / "Hidden"
@property (nonatomic, readonly, nullable) NSArray<NSString *> *appTags;
/** 查询应用本地化名称。 */
- (nullable NSString *)localizedName;
/** 查询应用显示名称。 */
- (nullable NSString *)itemName;
@end

/** 声明系统 FCPrefsLSApplicationWorkspace 所需接口，避免依赖完整私有头文件。 */
@interface FCPrefsLSApplicationWorkspace : NSObject
/** 声明系统应用工作区接口，调用前检查可用性。 */
+ (nullable instancetype)defaultWorkspace;
/** 声明系统已安装应用枚举接口。 */
- (nullable NSArray<FCPrefsLSApplicationProxy *> *)allInstalledApplications;
@end

NS_ASSUME_NONNULL_END

#endif /* FC_PREFERENCES_HEADERS_H */
