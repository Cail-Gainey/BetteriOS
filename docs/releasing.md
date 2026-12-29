# 自动发布与账号统一源

BetteriOS 在版本 tag 推送后构建 full 包并发布 GitHub Release，随后调用账号仓库 [Cail-Gainey/Cail-Gainey.github.io](https://github.com/Cail-Gainey/Cail-Gainey.github.io) 的统一同步工作流。所有项目共用源地址和包池。

## 触发与版本

普通分支 push、PR 和手动触发执行版本检查、生产结构检查、双方案 full 构建和静态分析。push tag 会对外发布。tag 必须等于 `control` 的版本或加上 `v` 前缀，设置 bundle 的短版本也必须一致；当前允许 `1.0.0` 或 `v1.0.0`。构建使用官方 `macos-15-intel` 镜像和预装的 Xcode 16.4。

确认发布提交已推送后，再基于该提交创建 tag。重跑旧 tag 仍使用旧提交中的工作流，不会自动使用最新配置。

```sh
git tag 1.0.0
git push origin 1.0.0
```

已公开版本可以从最新工作流手动重验，无需修改已发布 tag 或资产：

```sh
gh workflow run build.yml --ref main -f release_tag=1.0.0
```

填写 `release_tag` 后，工作流检出该 tag 的原始源码并验证其 Release 已公开，再构建、静态分析和同步源。正式资产继续受到保护，不会被重验构建覆盖；未填写该参数时仅构建当前分支。

## 发布流程

1. 构建并校验两种 full deb，验证版本、路径、模块、图标、许可证、ABI 和签名。
2. 为最终文件追加环境后缀，生成按资产文件名记录的 `SHA256SUMS`。
3. 创建或补全 Release 草稿，再公开 Release。已公开的同一 tag 不覆盖资产。
4. 共享工作流下载该正式 Release 的原始安装包，原子追加到账号包池。
5. 账号仓库扫描所有项目和历史包，部署完整 Pages 站点。
6. 项目流水线核对公开索引、Release 校验和及本次包的下载 SHA256，验证成功才完成。

最终文件名为：

- `com.gainey.betterios_1.0.0_iphoneos-arm64_rootless.deb`
- `com.gainey.betterios_1.0.0_iphoneos-arm64e_roothide.deb`

若源同步失败，已公开 Release 保留，重跑仍可继续同步，不能因 Release 已存在而跳过源。相同版本不同内容被拒绝；旧版本可以保留在历史目录，但索引始终按 Debian 版本规则选择最新版本。并发更新只使用 fast-forward 推送，冲突后重放本项目的追加，不覆盖其他项目。

## 统一源地址

| 环境 | 地址 |
| --- | --- |
| rootless | <https://cail-gainey.github.io/rootless/> |
| RootHide | <https://cail-gainey.github.io/roothide/> |

首页 <https://cail-gainey.github.io/> 提供环境选择、Sileo 添加按钮和项目列表。这两条地址供所有账号项目共用，不含项目名称；首次成功部署后开始提供内容。

账号仓库保留 `pool/<项目>/<环境>/<版本>/*.deb`。生成的两套 flat 源包含 `Release`、`Packages`、gzip/bzip2 索引、历史 deb 和独立详情。每个包有大小及 SHA256，Release 为全部索引提供大小与 MD5／SHA1／SHA256／SHA512。当前使用 HTTPS 和索引校验，不配置 GPG 签名。

## 权限与接入

本项目令牌只负责自己的 Release。共享同步使用专用于账号源仓库的 SSH deploy key，私钥保存于项目 Actions Secret `SILEO_SOURCE_DEPLOY_KEY`，不写入代码。账号仓库自己的工作流拥有 Pages 和 OIDC 部署权限，不要求项目令牌跨仓库写入。

后续项目在账号仓库中运行一次连接配置，再在项目 CI 公开 Release 后调用共享工作流：

```sh
python3 scripts/connect_project.py --project Cail-Gainey/OtherProject
```

该命令使用已登录的 `gh` 自动注册目标 deploy key 和项目 Secret，无需手工创建 PAT。共享工作流为 `Cail-Gainey/Cail-Gainey.github.io/.github/workflows/sync-project.yml@main`，接收 `project`、`tag`、`version` 和 `source_deploy_key`。完整接入及本地生成命令见账号仓库 README。

## 相关实现

- `.github/workflows/build.yml`：版本 tag、生产构建、Release 与共享源同步。
- `scripts/check_release.py`：项目版本与 tag 一致性。
- `scripts/check_publication.py`：正式资产保护和最新 Release 标记。
- 账号仓库：包元数据校验、不可变包池、完整源生成、并发重试及公开验收。

Release 和账号源是两个独立服务；仅 Git 推送或部署 job 成功不能代替包内容验收。CI 不依赖未纳入仓库的本地测试目录。
