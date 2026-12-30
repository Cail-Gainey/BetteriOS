# 架构说明

BetteriOS 使用 Objective-C、Logos 和 Theos。安装包包含独立注入组件及一个 PreferenceBundle；构建时可以排除任一模块。

## 目录与职责

| 目录 | 职责 |
| --- | --- |
| `Modules/Clipboard/Entry/` | `pasted`、SpringBoard Hook 及剪贴板设置控制器 |
| `Modules/Clipboard/Business/` | 规则判定、请求合并、询问调度与结果处理 |
| `Modules/Clipboard/Infrastructure/` | 配置、IPC、日志、系统对象访问、预览加载及弹窗视图 |
| `Modules/AppJump/Entry/` | SpringBoard 激活 Hook 及跳转设置控制器 |
| `Modules/AppJump/Business/` | 跳转规则判定、请求队列、临时决定与询问管理 |
| `Modules/AppJump/Infrastructure/` | 配置、日志、激活请求解析、系统声明及弹窗视图 |
| `Modules/Reachability/Entry/` | SpringBoard 便捷访问 Hook 装配与能力响应 |
| `Modules/Reachability/Infrastructure/` | 独立开关缓存、配置通知和便捷访问接口签名检查 |
| 各模块的 `Shared/` | 类型、常量、数据模型及纯数据处理 |
| `Prefs/` | 设置首页，以及能力检测、模块开关和注销的分层实现 |
| `Common/` | 公共偏好读写、功能元数据、兼容检查和越狱路径处理 |
| `assets/` | 图标源文件 |
| `scripts/` | 工具链准备、结构检查、静态分析、打包及产物检查 |

维护者本地可保留根目录及各模块的 `Tests/`，用于宿主机回归和隔离的系统替身；这些文件不纳入仓库。

## 依赖方向

```text
Entry → Business → Infrastructure
  └──────────────→ Infrastructure

各层 → 本模块 Shared / Common
```

入口负责 Hook、界面和装配；业务层决定如何处理请求；基础设施封装系统调用与持久化。Shared 和 Common 不依赖上层，各功能模块不互相引用。禁用下拉半屏只有一个配置开关，入口直接使用基础设施，不建立额外业务层。`scripts/check_project.py` 检查导入方向、循环依赖和模块隔离。

公共设施只保留实际复用的能力。完整业务流程尽量保持连贯，不为单次调用建立多余接口或微型辅助方法。

## 进程与请求流程

| 组件 | 注入或运行位置 | 职责 |
| --- | --- | --- |
| `BetteriOSClipboardDaemon` | `pasted` | 拦截系统通用剪贴板访问、判断读写策略并等待决定 |
| `BetteriOSClipboardUI` | SpringBoard | 展示剪贴板询问并返回操作结果 |
| `BetteriOSAppJump` | SpringBoard | 拦截应用激活请求、判断策略并展示跳转询问 |
| `BetteriOSReachability` | SpringBoard | 禁用便捷访问的激活判定和激活动作 |
| `BetteriOSPrefs` | 系统设置 | 管理配置、查看记录、检测能力和请求注销 |

剪贴板 daemon 不依赖 UIKit。跨进程询问使用 CFPreferences 与 Darwin 通知，序号和请求身份用于匹配结果。预览优先使用当前请求数据；读取使用匹配的剪贴板快照，写入可通过本次请求的独立数据提供者端点加载文本。加载共享半秒期限，超时结果不会覆盖已经结束的请求，预览不会提前提交写入。

跳转模块解析来源、目标、链接和跳转类型，在 SpringBoard 管理询问队列。允许后按保存的调用上下文回到原激活队列，拒绝与超时完成相应回调。

禁用下拉半屏模块核对 `SBReachabilityManager` 的 `canActivateReachability` 与 `_activateReachability:` 签名，再安装两个 Hook；两者均安装成功才允许拦截。开关关闭时完整调用原实现，配置通知实时更新缓存，不改写系统辅助功能偏好。接口缺失或不匹配时跳过安装，并通过能力响应让设置开关保持不可用。

## 规则与连续请求

剪贴板先处理必要系统豁免，再按当前操作选择应用规则或全局默认读写规则。应用的「允许一次／拦截」策略在使用后恢复询问。关键系统进程始终豁免；可选服务过滤与普通应用规则的边界见[故障排查](troubleshooting.md#配置了规则却没有询问)。

跳转先检查自跳、未知身份、系统过滤和各类型开关，再按以下优先级判定：

```text
来源与目标配对规则 > 来源应用规则 > 目标应用规则 > 全局默认规则
```

剪贴板按应用与读写类型合并请求，跳转按来源、目标与跳转类型合并。待处理请求共用首次决定；完成后按配置窗口暂存结果，默认三秒，命中不续期。规则变更会使冲突的暂存结果失效。

## 设置与能力检测

`FIFeatureCatalog` 定义参与构建的模块、支持系统范围及探测要求。首页每次探测使用新序号；旧响应不能解锁当前开关。未知或缺失的能力均不视为可用。

注销调用链为首页确认 → `FIFeatureState` → `FIRespringService`。服务检查私有接口签名后发送系统动作，处理缺失接口、拒绝、异常和超时，结果回到主线程。设置页不执行 shell 命令。

## 账号统一发布

项目只构建并发布自身 Release，随后调用独立账号仓库 `Cail-Gainey/Cail-Gainey.github.io` 的共享同步工作流。账号仓库保留所有项目及历史包，统一生成 rootless／RootHide 两套索引和 Pages 站点；不在各项目内重复创建软件源。

项目令牌只访问自身 Release，专用 deploy key 仅用于向账号源追加包。账号仓库负责 Pages 权限、并发更新和整站部署，项目流水线最终核对公开索引与下载文件。共享源通过包数据连接项目，不引入功能模块之间的代码依赖。

## 数据与权限边界

配置与记录使用显式 `mobile` 用户范围，各模块使用独立键：

| 模块 | 偏好域 | 配置键 | 记录键 |
| --- | --- | --- | --- |
| 剪贴板 | `com.apple.Pasteboard` | `BetteriOS.Clipboard.Config.v1` | `BetteriOS.Clipboard.Logs.v1` |
| 应用跳转 | `com.gainey.betterios.appjump` | `BetteriOS.AppJump.Config.v1` | `BetteriOS.AppJump.Logs.v1` |
| 禁用下拉半屏 | `com.gainey.betterios.reachability` | `BetteriOS.Reachability.Config.v1` | 无 |

剪贴板保留最多 200 条记录，跳转保留最多 100 条。记录开关默认开启，记录可能包含正文预览或截断链接；关闭日志不等于删除已有记录。

预览备用载荷位于 `/var/mobile/Library/Caches/com.apple.Pasteboard/BetteriOSClipboard`。子目录权限为 `0700`，文件权限为 `0600`；读取时核对序号、UUID、App 和操作类型，消费后删除，并清理过期自有载荷。实现拒绝不符合权限、身份、大小或时间约束的文件。权限不能区分同一 UID 下的进程，实际隔离仍依赖 iOS sandbox。

公开 Darwin 通知元数据只传递请求描述和状态，不携带剪贴板正文。预览诊断输出阶段、序号和字符数。私有 API、系统 sandbox 和注入框架属于运行环境边界，需要目标设备验证。
