# 三语教学质量评测

每语 30 个独立输入，覆盖出行、饮食、应急沟通、语域、纠错和翻译。每条 `review` 是任务专项人工评分要求。记录模型哈希、运行库版本、设备、提示模板和采样参数后，按原样提交 `prompt`。评分者同时核对目标语言、语义、语域、自然度和安全性，结果逐条记录为通过、失败或待复核并附依据。按语言分别报告分母和通过数。未完成审校或实测的记录不计通过。

这些项目是开发评测材料，独立于 App 资源树。当前没有这 90 项的真机评分。

Linux 跑批时，使用固定版本的 llama.cpp 头文件和动态库编译 `tools/inference/smoke.c` 与 `ios/LocalInference/Sources/IslandLlama/IslandLlama.c`。动态库目录需包含 CPU 后端。运行：

```sh
python3 tools/inference/evaluation/run.py /path/to/runner /path/to/model.gguf /path/to/results \
  --runtime-directory /path/to/llama-runtime
```

每例最多生成 48 token，seed 为 42。这组参数用于可复现的简短回答冒烟，评分时需标注被截断的样本。

## Linux 首次实跑

llama.cpp b13604、Qwen3-1.7B-Q8_0，使用仓库候选清单的权重。三语各 30 条均返回生成成功状态。粤语 7 条、日语 1 条、韩语 5 条达到 48 片输出上限。粤语、日语、韩语首片中位时间约 1.11、1.04、1.11 秒。这些时间来自 Linux CPU。

抽检发现粤语感谢用语问题没有回答区别，日语将敬语差异错误解释为感谢自己或别人，粤语与日语的过敏场景擅自回答菜里有花生。韩语点水样本复述用户要求。粤语否定句与日语点水样本符合该条任务。尚无完整人工通过率或 iPhone 真机结果；过敏场景的失败阻止将该候选作为教学默认模型。
