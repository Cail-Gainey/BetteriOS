# BetteriOS 开发约定

- 工程为 Objective-C／Logos／Theos 越狱插件，目标 iOS 15–16，支持 rootless 与 roothide。
- 模块按 Entry → Business → Infrastructure 分层；Shared 只保存模块类型及纯数据处理，Common 只保存确有复用价值的公共设施。禁止反向依赖、循环导入和模块互相引用。
- 复用已有实现，业务流程保持连贯，不创建无用接口或一次性微型辅助方法。公共类与公共方法使用中文注释，不留未完成标记或空实现。
- 配置、持久化与系统调用按职责封装；密钥从运行环境提供，不硬编码。
- 变更后运行 `python3 scripts/check_project.py`、`bash scripts/analyze.sh` 和适当的构建组合。本地保有完整测试文件时另运行 `bash Tests/run.sh`；所有 Tests 目录仅保留本地，不纳入提交。实际结果与实机验证分开报告。
- Git 提交格式为 `<类型>(作用域): 中文描述`。执行 commit 前一次性询问类型、可选作用域、中文描述和目标分支；未经询问不提交。main／master 仅接收 feat／fix；develop 接收 feat／fix／refactor／perf；feature/* 接收 feat／docs；hotfix/* 接收 fix。
