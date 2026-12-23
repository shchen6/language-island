# 商业词库版权准入

所有第三方候选默认隔离。从批准精确文件到正式出包需同时满足免费获取、允许商业使用、允许修改及衍生、允许 App 离线再分发、义务可完整履行。白名单位于 `ios/LanguageIsland/Resources/commercial-content-manifest.json`。当前无批准来源或导出。

自动门禁要求按文件登记上游项目、版本、URL、数据与证据哈希、批准字段范围、署名、再分发、修改说明及履行义务。审批还需引用原始权利链、法律、商标、隐私及目标市场审查。NC、ND、未知及不可履行的授权无法通过。CC BY-SA、ODbL、GPL 等依既有策略继续专项审核。通过字段校验表示已提供对应审查引用，审查结论由具备权限的人员负责。

## 证据、排除与声明

在 App 之外执行下列命令。工具核对原始许可证据字节数和 SHA-256，从固定 URL 获取缺失快照。上游变化时会失败，须独立核验新快照再更新锁文件。声明从白名单生成，应用内页面读取生成的资源文件。

```sh
PYTHONDONTWRITEBYTECODE=1 python3 tools/content/publish_rights.py \
  --manifest ios/LanguageIsland/Resources/commercial-content-manifest.json \
  --statistics docs/V2_LEXICON_DRAFT_STATISTICS.json \
  --evidence-dir /path/outside/app/rights-evidence \
  --report docs/V2_COMMERCIAL_SOURCE_EXCLUSIONS.json \
  --notices ios/LanguageIsland/Resources/dictionary-license-notices.json
```

[候选排除原因及按来源数量](V2_COMMERCIAL_SOURCE_EXCLUSIONS.json) 沿用已重建候选库统计，包含粤语跨源重叠，不能合计为独立词条。旧网页隔离文件继续由发行清单列明，未把历史网页数量计入批准或候选统计。粤语教学样本继续独立审校。

正式打包和 Xcode Release 要求 `CONTENT_RIGHTS_EVIDENCE_DIR` 指向已归档证据目录，并核对其中按 SHA-256 命名的文件。正式 SQLite 绑定已批准导出哈希，原生门禁复查来源信息与逐条审校、生成声明和资源集合。草稿仅由 App 外工具生成和查询。Android 与其他地区分发可复用白名单框架，具体平台形式、地区范围和许可义务要分别通过审核。
