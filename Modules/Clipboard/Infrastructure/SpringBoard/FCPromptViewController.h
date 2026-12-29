// 剪贴板模块：迁移原实现，保留读写策略、异步回调与异常回退。
#import <UIKit/UIKit.h>
#import "../../Shared/FCTypes.h"
#import "../../Shared/FCModels.h"

NS_ASSUME_NONNULL_BEGIN

typedef void (^FCPromptCompletion)(FCPromptDecision decision);

/** 呈现剪贴板四按钮询问卡片。 */
@interface FCPromptViewController : UIViewController

/** 使用请求、应用信息与完成回调创建询问卡片。 */
- (instancetype)initWithRequest:(FCPromptRequest *)request
                        appName:(NSString *)appName
                        appIcon:(nullable UIImage *)appIcon
                     completion:(FCPromptCompletion)completion;

/** 展示询问卡片并启动入场动画。 */
- (void)presentAnimated;

/** 真实请求到达时结束当前测试弹窗，释放倒计时和窗口完成回调。 */
- (void)cancelTestPrompt;

@end

NS_ASSUME_NONNULL_END
