// 应用跳转模块设置页：单个应用规则详情控制器接口。
#ifndef AJ_APP_DETAIL_CONTROLLER_H
#define AJ_APP_DETAIL_CONTROLLER_H

#import <UIKit/UIKit.h>
#import "../../Infrastructure/Settings/AJAppInfo.h"

NS_ASSUME_NONNULL_BEGIN

/** 配置单个应用作为来源 App 与目标 App 时的默认策略，并查看关联配对规则。 */
@interface AJAppDetailController : UITableViewController
/** 使用应用信息创建来源、目标及配对规则详情页。 */
- (instancetype)initWithAppInfo:(AJAppInfo *)appInfo;
@end

NS_ASSUME_NONNULL_END

#endif /* AJ_APP_DETAIL_CONTROLLER_H */
