# 执行清单：FFmpeaCommand 图形工具

> 状态：进行中 ｜ 进度：3/4 ｜ 更新时间：2026-12-11 17:25

## 步骤

- [x] 步骤1：新增转码功能（features/transcode.py + 注册） —— 已完成
- [x] 步骤2：结果列表交互改造（单击 + 打开所在文件夹） —— 已完成
- [x] 步骤3：修复选择文件对话框慢几秒（明确初始目录 + 记住上次路径） —— 已完成
- [ ] 步骤4：打包与验证（onedir / --windowed） —— **进行中**

## 当前步骤说明

- 做什么：重新打包，验证转码功能与文件对话框修复生效
- 涉及文件：build.bat（执行）
- 预期产出：dist/FFmpeaCommand/ 更新产物

## 完成记录

- 历史（第一轮 5 步全部完成）：三栏布局 → 核心逻辑 → 分层重构（core/ui/features/bin）→ requirements/build.bat → onedir 打包验证；后续修复：默认输出目录改为 exe 同级 output、截图命令加 -update 1，均验证通过。产物在 dist/FFmpeaCommand/。
- 步骤1（本轮）：新增 features/transcode.py（转码为 MP4，H.264+AAC），注册到 FEATURES。验证：FEATURES 列表含两个功能，点击转码填入正确命令。
- 步骤2（部分）：结果列表由双击改为单击触发，行为从 explorer /select 改为 explorer 文件夹路径（打开所在文件夹）。验证：mock 测试确认 explorer 调用参数为所在文件夹。布局主体保持现状（用户未指定具体调整）。
- 步骤3：修复文件对话框慢几秒——getOpenFileName 初始目录由空字符串改为 default_output()，并新增 _last_input_dir 记住上次选择目录。验证：mock 测试确认首次传 default_output、后续传上次目录。
