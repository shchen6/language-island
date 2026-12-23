# 三语词库来源与审校记录

## 独立内容层

| 层 | 内容 | Release 所需记录 |
| --- | --- | --- |
| A 开放基础 | 已确认许可的数据字段 | 来源、快照、许可凭据、商业使用、修改、离线再分发依据及逐条审校记录 |
| B 自主整理 | 独立编写的释义、词性、用法与例句 | 创作记录、参考语言事实、逐条人工审校记录及权利确认 |
| C 原创教学 | 完整句子、情景、课程、习题与语法 | 创作记录、相似性检查、逐条人工审校记录及权利确认 |

数据库按语言与层分包。SQLite 每条数据带来源 ID 与审校状态，B/C 留有创作记录引用字段。当前重建的四个数据库均为 A 层候选，存于 App target 之外。

## 快照与授权证据

- 粵典公开词头 CSV 已重新下载到空缓存，大小和 SHA-256 均匹配来源锁。公开页原文为 “Data License: public domain. Credits to words.hk appreciated.”，中文为「授權：公有領域」。网页快照 SHA-256 为 `ca0e042945ee542c08a76b1a438ca1017bbc189ed94b43b5b19ba997c4909b01`。声明范围限于公开词头和读音。不引用网站其他释义、例句或语音。 [公开表及声明](https://words.hk/faiman/analysis/wordslist/)
- Rime 主项目许可声明不足以完成具体数据文件及上游核查。当前作内部词头校对，保持独立于粵典包。 [固定上游版本](https://github.com/rime/rime-cantonese/tree/259f0e48bba840c3a2e0d117539e96937f3d89bc)
- JMdict 官方许可为 CC BY-SA 4.0。按当前政策排除出正式包。 [EDRDG 许可](https://www.edrdg.org/edrdg/newlic.html)
- Kaikki 韩语快照的贡献者署名与衍生分发义务尚未逐项确认。按当前政策保持草稿。 [快照说明](https://kaikki.org/dictionary/Korean/)
- 来源、版本、字节数、数据 SHA-256 和许可证据链接见 [来源锁](../tools/content/sources.lock.json)。NC、未知和未经授权收费资源维持排除。

## 量化与审校

[统计 JSON](V2_LEXICON_DRAFT_STATISTICS.json) 来自实际重建和 SQLite 查询。原始、筛除、折叠、独立词头、去重记录、已审校、商用放行、原创、待审与发行排除分别记录。日语词条 ID 与韩语词头加词性可能对应同一显示词头；按规范化词头单列。粤语两源存在交叉重复，保持分源，不相加作为教学量。

本轮未审批任何新正式词条。所有候选均缺独立中文释义。通过哈希、索引条数和 SQLite 完整性检查只验证数据处理。下一批粤语优先对已确认范围的候选核对繁体、香港口语、粤拼与义项，并另外创作 B/C 层数据；日语假名、罗马音和变形，韩语罗马音、收音和音变待逐条审校。未取得可纳入 Release 的独立授权和审校记录前，不计入每语 20,000 词及其他长期目标。

```sh
PYTHONDONTWRITEBYTECODE=1 python3 tools/content/rebuild_drafts.py /path/to/cache /path/to/draft-output
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tools/content -v
```
