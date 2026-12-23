# 粤语第一批教学词条审校

## 内容样本与状态

`language-island-hk-001` 由 Codex 针对本项目辅助起草。原始创作文本为 [逐条 TSV](../tools/content/teaching/yue-hk-001.tsv)，仓库历史记录修订；SQLite 用批次哈希和稳定条目 ID 关联每条创作记录。中文释义和例句独立编写，未引用词典释义或例句。频度是编辑标签，没有对应语料库统计。地区只标注香港示范语境，尚未判断其他粤语地区的差异。

- 12 条覆盖礼貌与问候、约见、通勤、餐饮、购物和问路。每条有香港用字、带调粤拼、词性、释义、场景、口语和地区标签、例句及中文译文。粤拼及词头逐条与确定快照的公开 CSV 核对。
- 专业审校和商业放行仍为待审核。审校员需逐项核对音调、词性、义项范围、例句可理解性及自然度。权利审查员需核对输入范围、创作链、相似性和发布许可。完成时在现有 Release 流程登记审核引用并批准具体导出哈希。
- 当前批次 12 条 AI 辅助草稿，专业审核 0，正式商用 0，待审核 12，全部排除出 Release。没有将稿件来源等同于版权清查。

## 自动质检

逐项对已保留的 54,065 个粵典候选运行带调粤拼规则、声调和音节数量检查，并用 OpenCC 1.1.9 的 TSCharacters 及 HKVariants 标记简繁及异体候选。规范化后同组的词没有自动合并。开口变体、罕见粤拼、异体关系和实际地区用法仍需语言审校。[统计](V2_CANTONESE_REVIEW_COUNTS.json)

待复核标志可重叠。规则命中不能代替发音核实。原本词头清洗已经排除的 8,653 行不在 54,065 条分母内。用 OpenCC 表仅做开发质量检查，App 未新增其映射文件。

## 来源取证与分发决定

| 来源 | 核对到的文件和声明 | 处理 |
| --- | --- | --- |
| [粵典](https://words.hk/faiman/analysis/wordslist/) | 页面列出 `/faiman/analysis/wordslist.csv` 和 JSON 导出，显示 “Data License: public domain.”。CSV 精确快照见 [来源锁](../tools/content/sources.lock.json)，页面 SHA-256 `ca0e042945ee542c08a76b1a438ca1017bbc189ed94b43b5b19ba997c4909b01` | 本批只核对锁定 CSV 的粤语词头和读音列。未使用释义、例句、音频、账户资料及其他接口字段 |
| [Rime 固定版本](https://github.com/rime/rime-cantonese/tree/259f0e48bba840c3a2e0d117539e96937f3d89bc) · [上游](https://github.com/CanCLID/rime-cantonese-upstream) | Rime 词表文件头指向 CanCLID 上游。上游 README 显示 CC BY 4.0，快照哈希 `d8cf099295d2e0db25d157545fde49e0924e8fbd9a0eafe3c7e9baf67f463ce4`。Rime README 单独把 `jyut6ping3.maps` 标为 ODbL 1.0 | 文件级来源链与上游数据义务仍未核全。Rime 独立隔离，未参与本批创作或跨源去重 |
| [JMdict 许可](https://www.edrdg.org/edrdg/newlic.html) | 官方页明确规定 CC BY-SA 4.0；页面快照 `6a8a3892566536b8cd85b5f88329ce02789a0091b03afacecc3b57c12b249499` | 现行政策排除；未将原释义翻译后用作自有释义 |
| [Kaikki 韩语](https://kaikki.org/dictionary/Korean/) · [Wiktionary 政策](https://en.wiktionary.org/wiki/Wiktionary:Copyrights) | Kaikki 页确认使用 2026-10-01 英语维基词典快照。Wiktionary 政策列 CC BY-SA 4.0，并在适用条件下涉及 GFDL。政策页快照 `855f4bdbe60f6d05438b808c8c391e5c35ee49a7af541f16d1a61f00bb6bacde` | 未逐条核实贡献者与例外权利，且涉及专项许可，维持草稿隔离 |

日语和韩语本轮完成上述许可核查，尚未新增独立释义和教学字段。待选择可用来源后，日语再补假名、罗马音、动词活用，韩语再补罗马音、收音、音变和敬语。

## 重建及撤回

从 OpenCC 的固定标签 `ver.1.1.9` 取得 `data/dictionary/TSCharacters.txt` 和 `HKVariants.txt`。工具核对两表和粵典 CSV 的预期哈希。数据库按来源 ID 索引；撤回词头依赖或创作批次后重新生成独立文件并原子替换。实际测试撤回粵典时，条目从 12 变为 0，关联来源及创作记录也归零。正式 SQLite 门禁拒绝该草稿。

```sh
python3 tools/content/cantonese_review.py words.csv /path/to/opencc-tables /path/to/output
python3 tools/content/cantonese_review.py words.csv /path/to/opencc-tables /path/to/output \
  --withdraw-source wordshk-headwords
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tools/content
```
