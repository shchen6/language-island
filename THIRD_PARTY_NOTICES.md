# 第三方词库来源说明

## 韩语 TOPIK 词库

- 来源项目：multilingual-lab/wordwise_korean
- 数据文件：src/assets/topik-vocab.json
- 上游项目说明：该词库合并整理了 TOPIK I、TOPIK II 等学习词表，共 6,064 条去重词条，并提供中文释义。
- 本项目导入数量：6,064 条（按韩文词条去重）。
- 本项目转换：映射为语言小岛词条结构；韩文罗马音由 Hangul 音节按 Revised Romanization 规则生成，供辅助阅读。
- 上游许可：MIT。分发时保留版权和许可说明。

上游仓库：https://github.com/multilingual-lab/wordwise_korean
上游数据文件：https://github.com/multilingual-lab/wordwise_korean/blob/main/src/assets/topik-vocab.json
上游许可证：https://github.com/multilingual-lab/wordwise_korean/blob/main/LICENSE

注意：罗马音是辅助标注，不代替韩国语标准发音；中文释义及词性应继续进行学习场景校对。

## 日语词库补充

- 来源项目：Yang-Code01/jlpt-library
- 导入：633 条课堂词汇卡，保留日语词条、假名、中文释义及例句；另加入本项目自编旅行与生活词汇。
- 许可：Creative Commons Attribution-NonCommercial 4.0 International（CC BY-NC 4.0）。已改写为本项目词条结构并补充罗马音及中文近似音。仅限非商业使用；若未来用于商业发布，须先移除该来源数据或另行取得授权。
- 上游仓库：https://github.com/Yang-Code01/jlpt-library
- 许可：https://creativecommons.org/licenses/by-nc/4.0/

## 香港粤语词库补充

- 来源项目：rime/rime-cantonese 的 jyut6ping3.words.dict.yaml 与 essay-cantonese.txt，按语料频次排序并提取粤拼。
- 导入：1,800 条词汇；繁简转换使用 OpenCC TS 字典。粤拼保留声调数字，中文近似音仅作辅助。
- 许可：Rime Cantonese 主体 CC BY 4.0；OpenCC Apache-2.0。
- 上游仓库：https://github.com/rime/rime-cantonese
- OpenCC：https://github.com/BYVoid/OpenCC
