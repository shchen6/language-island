# 第三方内容与商业发布许可清单

本文件区分“仓库中存在的资料”和“允许进入收费 iOS 产品的资料”。不得因为文件已在仓库中，就推定它可以商业使用。

## 1. 日语补充词库：禁止进入商业版本（隔离）

- 文件：`ja-vocab.js`
- 已记录来源：Yang-Code01/jlpt-library 的 633 条课堂词汇卡。
- 已记录许可：CC BY-NC 4.0。
- 结论：**非商业许可，不得用于收费 App、付费解锁内容、广告变现或其他商业用途**，除非权利人另行给予明确书面商业授权。
- 处置：该文件仅保留在旧网页/个人学习历史中；不得复制、打包、转换、摘录或导入任何商业 iOS target、商业内容 JSON、付费内容或宣传材料。无法可靠区分来源边界的日语条目，一律整体隔离，不作商业使用。
- 上游：https://github.com/Yang-Code01/jlpt-library
- 许可：https://creativecommons.org/licenses/by-nc/4.0/

## 2. 韩语 TOPIK 词库：有条件可商用，当前原生商业版不导入

- 文件：`ko-vocab.js`
- 已记录来源：multilingual-lab/wordwise_korean，数据文件 `src/assets/topik-vocab.json`。
- 上游 LICENSE 声明为 MIT，要求分发时保留版权与许可声明。
- 但仍需逐项确认上游数据文件确实由许可方拥有并覆盖在 MIT 许可内，尤其词表汇编、中文释义及第三方输入来源；仅仓库根目录 MIT 文件不足以证明每个数据字段均由该项目有权授权。
- 处置：在完成数据级来源核验并随 App 附上版权与 MIT 全文前，暂不导入商业 iOS 内容包。
- 上游：https://github.com/multilingual-lab/wordwise_korean
- MIT 文本：https://github.com/multilingual-lab/wordwise_korean/blob/main/LICENSE

## 3. 粤语词库：有条件可商用，须履行署名及数据库义务

- 文件：`yue-vocab.js`
- 已记录来源：rime/rime-cantonese 的 `jyut6ping3.words.dict.yaml` 与 `essay-cantonese.txt`；转换过程中还使用 OpenCC。
- Rime Cantonese README 说明主体内容采用 CC BY 4.0；但 `jyut6ping3.maps` 单独采用 ODbL 1.0。必须核实实际提取文件及其依赖，不得将整个仓库笼统标注成单一许可证。
- CC BY 4.0 允许商业使用，但必须提供适当署名、许可链接、修改说明，不得暗示原作者背书。
- 若使用 ODbL 数据库内容或其衍生数据库，须单独履行 ODbL 的数据库分享/署名要求；当前商业原生版不导入任何来源边界不清的 ODbL 数据。
- OpenCC 采用 Apache 2.0，分发时需保留许可及适用的版权/NOTICE 声明。
- 处置：在逐文件来源核验、保留许可全文及 NOTICE、完成 ODbL 影响判断前，暂不导入商业 iOS 内容包。
- Rime：https://github.com/rime/rime-cantonese
- CC BY 4.0：https://creativecommons.org/licenses/by/4.0/
- ODbL 1.0：https://opendatacommons.org/licenses/odbl/1-0/
- OpenCC：https://github.com/BYVoid/OpenCC

## 4. 角色陪练及原生示例内容

`ios/LanguageIsland/CompanionView.swift` 当前少量角色名、人物性格及示例分支由本项目为本产品新写，不从上述词库复制。人物头像目前使用系统 SF Symbols 占位，不包含第三方图片素材。
后续角色插画、音效、字体、语音素材必须使用自有创作或取得可商用授权，并保存合同/授权凭证、作者、来源、许可范围和日期。不得使用来源不明的网图、影视/动漫角色、明星肖像或仿冒品牌形象。

## 5. 原生 iOS 商业内容包当前规则

- 原生 iOS target 仅使用项目自编、逐条审校并记录来源的内容。
- 不得把根目录旧网页的 `ja-vocab.js`、`ko-vocab.js`、`yue-vocab.js` 或 `daily-dialogues.js` 自动复制进原生商业包。
- 目前原生项目尚未导入上述三个旧词库文件；这是有意的隔离措施。
- 新增内容必须先登记到商业内容清单，再进入 App。
- “常用单词/短语”本身通常较难单独构成著作权作品，但词条选择编排、释义、例句、音标标注及数据库权利仍可能受保护；不能据此推定整个词库可自由复制。
- 本清单不是法律意见，也不能替代对原始数据授权链、当地法律及 App Store 规则的专业审查。

## 6. 商业发布阻断条件

只要出现以下任一情况，禁止提交收费版本：
1. 任一非商业授权素材仍进入 App bundle。
2. 任一第三方词库来源、授权主体或许可范围无法确认。
3. 必要的许可证全文、署名、修改说明或 NOTICE 缺失。
4. 原创内容未经来源/相似性与语言质量审核。
5. 角色图像、字体、音效、录音样本的商业授权凭证缺失。
