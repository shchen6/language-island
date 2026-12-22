# 语言小岛 V2 开发执行记录

日期 2026-12-22。基线 `76fcedfd0cb8e21f8d249ccfdfbc320def686512`，工作分支 `ios-v2-offline-ai`。根目录旧网页和旧数据均保留。现有早期原型和商业规划文档作为历史记录，当前范围以本文件和 README 为准。

## M0 基线

- 原生工程使用 SwiftUI、iOS 17、Bundle ID `com.languageisland.app`，学习商品 `com.languageisland.lifetime`。已有 12 个角色、每语 6 个预设场景、AVFoundation 语音和录音、UserDefaults 学习记录及 StoreKit 2 骨架。
- 基线的 Actions run `49243323693` 已结束且结论为 failure。build job `151494920645` 为 cancelled，下载日志接口返回 BlobNotFound，因此没有编译器输出可用于判定根因。当前工作环境为 Linux。
- 未找到 AGENTS.md 和原生测试 target。正式内容台账仍为 `BLOCKED_PENDING_CONTENT_AUDIT`。基线只有 14 个词和 8 条旧标为句子的短语记录。三语分别统计见 [V2_CONTENT_COUNTS.json](V2_CONTENT_COUNTS.json)。

## M1 词典与离线学习

已有代码支持按读音查询、保存到期复习卡、错题复习和跟读音频切换。复习采用连续正确 1、3、7、14、30 天，忘记后 10 分钟重试。旧存档通过可选字段读取，既有词条 ID 不变。开发词典入口在词库页面，按语言读取随 Debug 构建提供的 SQLite 草稿包。

### 复现词典草稿构建

使用 `python3 tools/content/fetch_source.py <来源ID> <缓存目录>` 按 [sources.lock.json](../tools/content/sources.lock.json) 下载指定文件，保留源文件与许可证据。可变 URL 更新后必须保存新的快照和哈希。使用 Python 3 和带 FTS5 trigram 的 SQLite，执行下列命令。示例中的环境变量取该清单对应值。

```sh
python3 tools/content/import_dictionary.py "$IMPORT_FORMAT" "$SOURCE_FILE" \
  --sha256 "$SOURCE_SHA256" > entries.draft.jsonl
python3 tools/content/build_pack.py \
  --manifest ios/LanguageIsland/Resources/commercial-content-manifest.json \
  build entries.draft.jsonl "$PACK_FILE" --sha256 "$JSONL_SHA256"
```

开发者可在单独的 Debug 构建中将 `wordshk.draft.sqlite`、`rime.draft.sqlite`、`jmdict.draft.sqlite` 或 `korean.draft.sqlite` 作为 App bundle 资源。当前检索同一语言优先使用第一份可用包。三个字符以上用 FTS5 trigram，短查询在本语言内查找。大文件不进 Git。Release/Archive 验证原生文件集合及各自 SHA-256 与批准清单一致；草稿包生成器不输出商业包。

### 来源和缺口

- 粵典公开词头 CSV 页面声明该数据为公有领域。只使用词头和读音。Rime 主体声明 CC BY 4.0，映射数据库另有 ODbL。Rime 词表与粵典分别生成草稿，两者共有 47,893 个显示词头，禁止直接累加为独立词条。仍需核查 Rime 具体上游及字形异体。 [粵典公开数据](https://words.hk/faiman/analysis/wordslist/) · [Rime 声明](https://github.com/rime/rime-cantonese/tree/259f0e48bba840c3a2e0d117539e96937f3d89bc)
- JMdict 官方包与 CC BY-SA 4.0 许可页已实际下载。草稿保留词头、受限制读音和 EDRDG 条目 ID，尚未完成中文释义与义项审校。发行前须保留作者及许可，公开提供遵循相同许可的衍生数据。 [EDRDG 许可](https://www.edrdg.org/edrdg/newlic.html)
- 韩国国立国语院政策页已下载，文字及多媒体条款不同。尚无可核验的授权数据导出，暂用 Kaikki 英语 Wiktionary 韩语快照清洗，结果 33,636 个词头与词性组合，32,760 个显示词头，仍低于 50,000 目标。尚需补齐相关贡献者和共享要求。 [基本词典政策](https://krdict.korean.go.kr/eng/kboardPolicy/copyRightTermsInfo?nation=eng) · [Kaikki 快照](https://kaikki.org/dictionary/Korean/)
- Tatoeba 实际下载三语详细文本导出。作者可识别的文本候选数为粤语 15,845、日语 148,917、韩语 15,751。未导入 App，未核对中文配对、每条许可及音频。 [Tatoeba 下载](https://tatoeba.org/en/downloads)
- 正式三语词典有效量现为 0、0、0。三语每语的 500 词、100 短语、100 例句、10 对话、20 语法均未达成。学习包须另外组织主题、补释义并提交审校。高级学习内容、生产下载、续传回滚、完整题型、每日时长目标与多样复习统计仍待开发。

## M2 本地推理证据

已下载并校验官方 llama.cpp b13604 iOS XCFramework 和 Linux CPU 运行库。Apple 框架压缩包为 82,215,380 字节。已验证 Qwen3-1.7B 官方仓库固定 revision 的全部 GGUF 文件列表；只有 Q8_0，大小为 1,834,426,016 字节。实际下载完整权重并通过 SHA-256 校验。候选与许可登记在 [模型清单](../ios/LocalInference/model-candidate.json)。whisper.cpp 运行库 MIT 许可已读取，未验证模型权重及三语 ASR，仍保留手输规划和录音回放。

### CPU 冒烟

使用同版 llama.cpp 的 C API 和实际 Q8_0 权重，1024 上下文、3 线程，每种语言一个自由任务。测试加载 0.295 秒，首片 1.181–1.236 秒。粤语候选复述了问题，日语候选给出基本可用的问路句，韩语候选未按要求自然地请求给水。取消测试在收到一片后返回取消状态。使用 [C 测试程序](../tools/inference/smoke.c) 可重跑。推理程序只接收本地模型路径；本环境不允许建立独立网络 namespace，未完成网络隔离的动态证明。

| 语言 | 输出片数 | 生成总耗时 | 观察 |
| --- | ---: | ---: | --- |
| 粤语 | 14 | 3.098 秒 | 回答重复提问 |
| 日语 | 36 | 5.217 秒 | 句子符合基本任务，缺少教材级复核 |
| 韩语 | 12 | 2.511 秒 | 表述语义不自然 |

重复测试进程峰值 RSS 为 1,969,216 KiB。样本数量不足以给模型定级或作为 iPhone 性能结果。默认模型暂未选定。需要独立评测每语至少 30 场、专人语言审校和 iPhone 飞行模式多轮测试。还需测最高内存、发热、电量和支持机型。使用该模型估算每 1,000 次全量下载约 1.834 TB 十进制流量，更新另计。托管单价和区域可达性尚未选定。

## M3–M5 交付和用户测试

- 现有脚本角色正常入口保留，开发 UI 标注脚本练习。原生 C 推理包已固定依赖，未接入 App 的自由对话、RAG、模型下载、角色隔离记忆、语音输入或设备检查。
- Xcode 本地 StoreKit 配置有 14 个非消耗品，保留既有学习 SKU，新增引擎及 12 个角色标识。运行时按验证结果识别权益，生成对话仍未开放。Xcode 用 Debug 运行时选择 `ios/Testing/LanguageIsland.storekit`，用 Transactions 管理器验证全免费、仅学习、仅引擎、引擎加指定角色、取消、撤销和恢复。还需验证重装及已验证权益断网。配置中的数字仅为本地测试价格。
- Windows 与 iPhone 用户当前无需配置环境。Mac 构建、包验证和签名前准备由开发侧处理。达到测试门槛后，实际分发需要 Apple 开发团队配置现有 Bundle ID 和签名。真机测试可由已获签名权限的开发者通过 Xcode 安装，TestFlight 另需 Apple Developer Program、App Store Connect App 记录、签名归档、构建处理和测试组。真实购买验证另需沙盒商品和测试账户。当前没有可安装发布包。
- App Store 放行还需审核内容资产和原始/开放衍生数据分发，完成支持联系、图标和截图、隐私标签、年龄分级与出口合规，并针对目标市场核验备案及其他适用手续。当前放行状态为阻塞。
- M0 后估时仍为条件估算。模型真机验证需具备签名及测试设备后约 7–10 个开发日。完整 beta 取决于开发、许可核验及独立语言审校，当前没有足够证据承诺日期。
