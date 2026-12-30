<p align="center">
  <img src="assets/icon.png" width="112" alt="BetteriOS 图标">
</p>

# BetteriOS

BetteriOS 为越狱 iOS 提供剪贴板访问、应用跳转控制及禁用下拉半屏功能。在系统设置的一个入口中管理模块开关、按应用配置规则、处理询问并查看记录。

## 功能

| 模块 | 能力 |
| --- | --- |
| 剪贴板拦截 | 分别设置读取、写入规则；应用规则覆盖默认规则；弹窗显示可用文本预览；支持访问记录、锁屏处理及系统服务过滤 |
| 应用跳转拦截 | 控制 URL Scheme、通用链接、App Store 跳转和无链接应用拉起；支持来源与目标配对、来源应用、目标应用及全局规则 |
| 禁用下拉半屏 | 禁用 iOS「便捷访问」手势触发的半屏下拉；开关实时生效，关闭后恢复系统原有行为 |


## 环境要求

- 已越狱的 iOS 15 或 iOS 16 设备，使用 rootless 或 RootHide 环境。
- 可用的插件注入框架和 PreferenceLoader。包管理器按 deb 的依赖声明检查 `mobilesubstrate` 与 `preferenceloader`。
- 当前包版本为 `1.0.0`。私有接口会随系统变化，设置页只有在系统版本受支持且能力检测成功后才允许开启对应模块。

目标系统范围和本机构建通过不代表每种设备都已实测。真实剪贴板提供者、系统注销、跳转和便捷访问行为应在目标设备上核对。

## 安装与使用

1. 选择与越狱环境匹配的 **full** 安装包：rootless 文件以 `_iphoneos-arm64_rootless.deb` 结尾，RootHide 以 `_iphoneos-arm64e_roothide.deb` 结尾。
2. 使用设备上的包管理器安装，然后注销。三个模块包含在同一个 deb 中。
3. 打开「设置 → BetteriOS」，等待能力检测完成，按需启用功能。
4. 剪贴板和应用跳转通过「规则与记录」配置默认规则和应用规则。规则修改实时重载；这两个模块启停后通过首页「注销」按钮应用更改。
5. 「禁用下拉半屏」默认开启，只需在首页操作开关，无需额外规则或注销。关闭模块保留系统自己的「便捷访问」设置。

也可在 Sileo 中添加对应软件源：

| 环境 | 地址 |
| --- | --- |
| rootless | <https://cail-gainey.github.io/rootless/> |
| RootHide | <https://cail-gainey.github.io/roothide/> |

账号统一源首页 <https://cail-gainey.github.io/> 提供 Sileo 添加按钮，其他项目也使用这两条源地址。首次成功部署后开始提供内容；发布流程见[自动发布说明](docs/releasing.md)。

弹窗提供「允许一次」「拦截」「始终允许」「始终拦截」。剪贴板的持久选择作用于当前 App 的读或写规则；跳转的持久选择作用于当前来源与目标的配对规则。默认询问超时为 15 秒，超时按拦截处理。

首次询问期间，匹配的后续请求等待同一次决定。决定后，在临时窗口内直接复用结果，后续请求不会延长窗口。剪贴板按 **App + 读取／写入** 匹配，跳转按 **来源 App + 目标 App + 跳转类型** 匹配。窗口设为「关闭」后仍会合并尚未完成的询问。

应用跳转的「过滤系统进程」默认开启：来源或目标属于 Apple 系统应用时会直接放行，包含 Safari、App Store 等场景。需要控制这些跳转时关闭该选项，再配置规则。剪贴板的系统过滤范围不同，见[故障排查](docs/troubleshooting.md)。

## 构建

在 macOS 上准备 Xcode 或 Command Line Tools、Python 3、Git、Make、`dpkg-deb`、`ldid` 和系统签名工具后，在项目根目录执行：

```sh
bash scripts/build.sh
```

脚本准备固定版本的 Theos 与 iOS 16.5 SDK，默认构建并校验两种环境的 full deb：

| 环境 | 产物目录 |
| --- | --- |
| rootless | `packages/rootless/full/` |
| RootHide | `packages/roothide/full/` |

工具链配置、单模块构建和测试说明见[开发指南](docs/development.md)。

## 文档

- [架构说明](docs/architecture.md)：模块职责、依赖方向、进程边界与数据存储。
- [开发指南](docs/development.md)：环境、构建、检查、测试及贡献约定。
- [故障排查](docs/troubleshooting.md)：开关不可用、弹窗行为、预览编号、注销失败及反馈信息。
- [自动发布说明](docs/releasing.md)：版本 tag、GitHub Release、Pages 与 Sileo 源同步。

## 数据与隐私

规则与访问记录保存在设备本地。访问记录可能包含剪贴板预览或跳转链接，可以在各模块关闭日志并清除已有记录。剪贴板预览通过偏好通道及受权限限制的短期缓存传递，公开 Darwin 通知元数据不包含正文。权限与进程隔离边界见[架构说明](docs/architecture.md#数据与权限边界)。

## 许可证

项目采用 [MIT + No Capture License v1.1](LICENSE)

## 友情链接
[LinuxDo](https://linux.do/)
