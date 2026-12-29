// 剪贴板模块：迁移原实现，保留读写策略、异步回调与异常回退。
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/** 编辑单个应用的独立读写规则。 */
@interface FCAppDetailController : UITableViewController

/** 创建指定应用的规则详情页面。 */
- (instancetype)initWithBundleID:(NSString *)bundleID displayName:(NSString *)displayName;

@end

NS_ASSUME_NONNULL_END
