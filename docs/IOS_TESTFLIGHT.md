# iOS 云端验证与 TestFlight

## 云端编译和模拟器

草稿 PR 更新自动触发 iOS Build。内容测试通过后运行一个 macOS 作业，使用现有 Xcode 工程编译 Debug 模拟器 App。脚本启动仓库配置可用的 iPhone 模拟器，核对 Bundle ID，安装并启动 App。启动四秒后截图并检查进程是否仍在运行。该检查覆盖启动崩溃，词库、复习、权限和购买界面仍需独立验证。

运行页面的 `ios-simulator-evidence` 保存七天，包含构建日志、模拟器列表、启动结果和实际截图。手动运行可勾选推理包编译。默认验证不下载 GGUF 模型。

## TestFlight 内测顺序

1. 先取得 macOS 编译和模拟器启动证据，解决原生错误。完成商业内容审核门禁，或经项目方同意建立具有独立测试内容的内测归档配置。当前门禁会阻止归档。
2. 确认 Apple Developer Program 团队、App Store Connect 权限与 `com.languageisland.app` 的注册情况。团队管理员创建对应 App 记录，并给发布操作者最低所需权限。签名证书、描述文件和密钥通过受控渠道保管。
3. 在 macOS 上选择真机归档目标，设置发布版本和递增构建号，签名归档。先验证归档及导出。取得上传授权后提交 App Store Connect，等待 Apple 处理，填写适用的出口合规和测试信息。
4. 优先建立内部测试组。通过 TestFlight 邀请指定的 iPhone 测试者。外部测试另按 Apple 要求提交 Beta App Review。测试者用 iPhone 安装 TestFlight 并接受邀请，Windows 不需要安装 Xcode。
5. 真机检查冷启动、三语切换和朗读、录音权限及中断、离线检索和复习、重启存档。购买和恢复使用测试环境及独立测试账户。记录设备型号、iOS 版本、构建号和复现步骤。

本流程针对测试分发。当前尚无已签名归档、已上传构建或邀请。
