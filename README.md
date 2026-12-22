# 语言小岛

面向中文使用者的 SwiftUI iPhone 学习应用，粤语主修，日语与韩语并列。V2 开发分支沿用 iOS 17 和 Bundle ID `com.languageisland.app`。进度、收藏和错题仍使用原有存档；新增复习卡兼容旧记录。

## 当前交付范围

- 首页、词库、练习、角色陪练和设置。词句可按原文、读音或中文查找。提供离线跟读、录音回放、到期复习和错题复习。
- 12 个原有角色、18 个预设情景。真实 llama.cpp 推理已经在 Linux 测试程序中运行。iPhone 上的自由对话仍待集成和测试。
- 开发词典可从已锁定的上游文件生成 SQLite 草稿包。三语正式内容仍需来源审计和语言审校。开发版显示内容待审校提示。
- 保留学习买断商品 ID。Xcode 本地配置包含学习、引擎和 12 个独立角色的测试商品。当前 App 的购买入口仅供验证原学习商品流程。

见 [V2 开发执行记录](docs/IOS_V2_DELIVERY.md)、[逐语数据统计](docs/V2_CONTENT_COUNTS.json) 和 [商业内容门禁](ios/LanguageIsland/Resources/commercial-content-manifest.json)。

## 构建与测试

使用具备 iOS SDK 的 Xcode 16 或更高版本打开 `ios/LanguageIsland.xcodeproj`，选择共享 `LanguageIsland` scheme。运行无签名的模拟器 Debug 构建和开发侧内容测试。

```sh
xcodebuild -project ios/LanguageIsland.xcodeproj -scheme LanguageIsland \
  -destination 'generic/platform=iOS Simulator' -configuration Debug CODE_SIGNING_ALLOWED=NO build
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tools/content -v
```

可选 AI 开发库以独立 Swift package 维护在 `ios/LocalInference`。CI 单独尝试构建该包。正式配置和归档在内容审计通过前由 Xcode 门禁拒绝。

## 资源使用

旧网页继续使用根目录现有文件。原生工程禁止导入 `ja-vocab.js`、`ko-vocab.js`、`yue-vocab.js`、`daily-dialogues.js`，详细许可与隔离范围见 [第三方许可台账](THIRD_PARTY_NOTICES.md)。产品规划为基础免费、学习买断、本地 AI 引擎买断和独立角色买断。正式定价由后续确认和 App Store Connect 配置决定。
