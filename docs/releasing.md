# 自动发布与 Sileo 软件源

项目使用 GitHub Actions 在版本 tag 推送后构建、发布 Release，并部署 GitHub Pages 软件源。仓库为公开仓库，Pages 发布方式为 GitHub Actions。

## 触发与版本约束

普通分支 push、PR 和手动触发执行版本检查、生产结构检查、双方案 full 构建和静态分析。只有 **push tag** 会执行对外发布。

tag 必须等于 `control` 的版本，或在其前面增加 `v`；设置 bundle 的短版本也必须一致。当前版本允许 `1.0.0` 或 `v1.0.0`。不一致时在构建前失败，不会创建 Release 或更新软件源。

提交并推送准备发布的代码后，可使用以下命令触发：

```sh
git tag v1.0.0
git push origin v1.0.0
```

工作流不主动创建 tag，`gh release create --verify-tag` 会再次核对远程 tag 存在。

## 发布流程

1. 构建 rootless 与 RootHide 两份 full deb，核对版本、安装路径、模块清单、图标、许可证、ABI 和签名。
2. 汇总同一次运行的两个产物，生成 Sileo 源及按资产文件名记录的 `SHA256SUMS`。
3. 上传安装包和摘要到 Release 草稿。
4. 新版本部署 Pages 成功后，公开 Release。

发布 job 串行执行。已公开版本及已有发布草稿均纳入版本顺序，防止 Pages 成功而公开 Release 失败后被旧 tag 回退。较旧版本可以发布历史 Release，但不会覆盖较新版本的源或成为最新 Release。已公开的同一 tag 重跑会保留现有资产；只允许覆盖尚未公开的草稿资产。

如果部署失败，Release 保持草稿，修复问题后可重新运行该工作流。Release 与 Pages 为两个服务，部署结果以工作流日志和公开地址为准。

## Sileo 源地址

| 越狱环境 | 软件源 |
| --- | --- |
| rootless | <https://cail-gainey.github.io/BetteriOS/rootless/> |
| RootHide | <https://cail-gainey.github.io/BetteriOS/roothide/> |

首页 <https://cail-gainey.github.io/BetteriOS/> 提供环境选择、Sileo 添加链接、安装包下载和许可证。地址在首次成功的 tag 部署后开始提供内容。

两套源分别使用 `iphoneos-arm64` 和 `iphoneos-arm64e`，采用 flat APT 布局：

```text
site/
├── index.html、style.css、icon.png、LICENSE
├── rootless/
│   ├── Release、Packages、Packages.gz、Packages.bz2
│   ├── index.html、CydiaIcon.png
│   └── debs/*.deb
└── roothide/
    └── 与 rootless 相同的布局
```

源直接托管 deb，下载不依赖 GitHub API 认证。包索引包含大小及 MD5／SHA1／SHA256，Release 为所有索引提供大小及 MD5／SHA1／SHA256／SHA512。当前使用 HTTPS 和索引校验，不配置 GPG 签名；包详情使用 HTML Depiction。

## 本地生成

先构建两个完整包，再指定不存在或为空的输出目录：

```sh
bash scripts/build.sh
python3 scripts/build_repository.py \
  --packages-dir packages --output-dir site \
  --base-url https://cail-gainey.github.io/BetteriOS --version 1.0.0
```

输入必须为 `packages/rootless/full/` 与 `packages/roothide/full/` 中各一个当前版本的 deb。生成器拒绝缺包、多包、错误架构、版本不符、不安全地址及非空输出目录。生成的 `site/` 不纳入 Git。

## 权限与配置

发布 job 使用 GitHub 提供的临时 `GITHUB_TOKEN`，需要 `contents: write`、`pages: write`、`id-token: write`，不需要手工硬编码令牌。普通构建只具有内容读取权限。

Pages 需设为 GitHub Actions 发布源；`github-pages` environment 必须允许 tag 部署。当前仓库已配置 tag `*` 策略。更换仓库时，应同步启用 Pages、检查环境部署策略，并使用 `configure-pages` 输出的实际地址生成索引。

配置位于 `.github/workflows/build.yml`，版本与发布策略分别由 `scripts/check_release.py`、`scripts/check_publication.py` 校验。CI 不依赖未纳入仓库的本地测试目录。
