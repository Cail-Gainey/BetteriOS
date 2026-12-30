# 开发指南

以下命令均从项目根目录执行。宿主开发环境为 macOS，生产目标为 iOS 15–16。

## 准备环境

需要 Xcode 或 Command Line Tools 提供的 Clang、SDK 工具和签名工具，以及 Python 3、Git、Make、Perl、curl、tar、`dpkg-deb`、`ldid`。当前 GitHub Actions 中包含打包工具安装步骤，可作为环境配置参考。

```sh
bash scripts/bootstrap_theos.sh
```

脚本下载固定提交的 Theos，初始化子模块，并准备校验过摘要的 iOS 16.5 SDK。默认工具链目录为 `~/.cache/betterios-toolchain/theos`。首次执行需要网络；缺少打包或签名工具时会明确失败。

| 环境变量 | 用途 |
| --- | --- |
| `THEOS` | 指定 Theos 目录；其中的提交必须与脚本固定提交一致 |
| `BETTERIOS_TOOLCHAIN_DIR` | 修改工具链缓存根目录，默认 `~/.cache/betterios-toolchain` |
| `DEVELOPER_DIR` | 选择本次命令使用的 Xcode／Command Line Tools，不必修改全局工具选择 |

固定版本及 SDK 摘要以 `scripts/bootstrap_theos.sh` 为准。不要把其他项目正在使用的不同 Theos 版本直接覆盖到该目录。

## 构建与产物

```sh
bash scripts/build.sh
```

默认构建 rootless 和 roothide 的 full deb，包含 Clipboard、AppJump 与 Reachability。脚本依次清理、编译、链接、签名、打包和校验，再将通过校验的文件放入对应目录。

脚本参数形式为 `bash scripts/build.sh [方案] [包类型]`：

| 参数 | 可选值 | 默认 |
| --- | --- | --- |
| 方案 | `both`、`rootless`、`roothide` | `both` |
| 包类型 | `full`、`clipboard`、`appjump`、`reachability`、`empty`、`all` | `full` |

`all` 验证空包、三个独立模块和完整包这五种组合，不是日常默认产物。禁用下拉半屏独立包可用 `bash scripts/build.sh both reachability` 构建。包位于 `packages/<方案>/<包类型>/`；被新版本替换的旧版本文件移入 `packages/archive/`。同版本重建使用相同文件名。

最终文件名保留包标识、版本和架构，并追加环境后缀，例如 `com.gainey.betterios_1.0.0_iphoneos-arm64_rootless.deb` 和 `com.gainey.betterios_1.0.0_iphoneos-arm64e_roothide.deb`。原始 Theos 包通过校验后才改名。

当前包版本在 `control` 中为 `1.0.0`；设置 bundle 的短版本为 `1.0.0`，构建号为 `5`，定义在 `Prefs/Resources/Info.plist`。图标源文件为 `assets/icon.png`，设置 bundle 使用 `Prefs/Resources/` 中的运行资源。

许可证为根目录的 [LICENSE](../LICENSE)，采用 MITNC-1.1。打包时复制到安装前缀下的 `usr/share/doc/com.gainey.betterios/copyright`，产物检查核对其与源文件完全一致。

根 Makefile 的 `FI_MODULES` 控制模块选择，直接 Theos 打包同样默认包含三个模块。优先使用构建脚本，以确保执行完整的产物检查。

## 更新图标

`assets/icon.png` 是图标源文件。更新后使用 macOS 自带的 `sips` 生成设置用的 29、58、87 像素资源，并将三份 PNG 一同纳入项目：

```sh
sips -z 29 29 assets/icon.png --out Prefs/Resources/icon.png
sips -z 58 58 assets/icon.png --out Prefs/Resources/icon@2x.png
sips -z 87 87 assets/icon.png --out Prefs/Resources/icon@3x.png
```

PreferenceLoader 入口通过相对名称 `icon.png` 引用资源，首页从自身 bundle 加载图标，Theos 自动复制 `Prefs/Resources/`。构建不要求额外的图像处理依赖。包检查同时核对图标引用、PNG 格式与尺寸。

## 检查与测试

```sh
python3 scripts/check_project.py
bash scripts/analyze.sh
```

| 检查 | 覆盖范围 |
| --- | --- |
| `check_project.py` | 导入存在性、分层方向、循环依赖、模块隔离、公共头文件注释、plist 与 shell 语法、daemon 无 UIKit |
| `analyze.sh` | 使用真实 iOS 16.5 SDK 对生产 Objective-C 文件执行 Clang 静态分析 |
| 构建脚本内的包检查 | 安装路径、唯一设置入口、准确组件清单、注入过滤器、arm64／arm64e ABI 及签名 |

静态分析要求工具链已准备。Logos 入口由实际编译验证。所有测试目录仅保留在维护者本地，不随仓库提供，CI 执行结构检查、构建、产物校验与静态分析。

本地保有完整的 `Tests/` 和模块测试目录时，另外执行 `bash Tests/run.sh`。该回归覆盖安装脚本、规则、请求合并与并发、IPC、文本预览及真实匿名 XPC、Hook 签名门控、模块组合、设置开关与注销服务。宿主机使用隔离替身替代设备专用操作，不会执行真实注销；匿名 XPC 回归不能代替 iPhone 的系统提供者验证。

CI 定义在 `.github/workflows/build.yml`，在 push、PR 和手动触发时运行。它使用 macOS 15 Intel、Xcode 16.4，分别构建两种方案的 full 包并上传 artifact。推送与项目版本匹配的 tag 时，同一次运行还会发布 Release，并调用账号仓库共享工作流同步 Sileo 源。手动填写 `release_tag` 可以重验已公开的版本，详见[自动发布说明](releasing.md)。工作流配置存在不代表远端执行已通过。

## 开发约定

- 遵守 [架构说明](architecture.md) 的依赖方向，保持各模块可单独构建。
- 先复用现有配置、日志、异常和系统调用封装；新增公共方法使用中文注释。
- 保持业务流程连贯，不为一次性小逻辑建立额外接口或层次；不引入空实现和未完成标记。
- 配置与外部凭据通过适当的运行环境提供，禁止硬编码密钥。
- 变更后完成相关回归、结构检查、静态分析和对应构建。说明实际结果以及设备验证缺口。

Git 提交格式为 `<类型>(作用域): 中文描述`，类型包括 `feat`、`fix`、`docs`、`style`、`refactor`、`perf`、`test`、`chore`。提交前一次性确认类型、可选作用域、中文描述和目标分支。`main/master` 只合并 `feat/fix`；`develop` 接收 `feat/fix/refactor/perf`；`feature/*` 接收 `feat/docs`；`hotfix/*` 接收 `fix`。完整约定以根目录 `AGENTS.md` 为准。

## 设备验收

使用与设备匹配的 full 包，安装并注销后检查：

1. 设置中仅有一个 BetteriOS 入口，图标正常，能力确认后可操作模块开关。
2. 两个 App 的剪贴板读取和写入分别遵守默认规则与应用规则；文本、中文、emoji、非文本和长内容显示合理。
3. 同 App 连续请求只询问一次，允许和拦截均能跟随首次决定；超过临时窗口后重新按规则处理。
4. 四种跳转类型、不同目标、配对规则优先级及系统进程过滤符合设置。
5. 锁屏、询问超时、日志清理、设置页注销及模块启停均能正常完成。
6. 系统「便捷访问」已开启时，模块开启后在主屏幕与 App 内下拉均不进入半屏；关闭模块后恢复下拉半屏，再次开启立即禁用。系统「便捷访问」原本关闭时，切换模块不会将其开启；通知中心和控制中心下拉正常。

记录设备型号、iOS 版本、越狱方案、包架构和复现步骤。本机测试通过与设备验收结果分别记录。
