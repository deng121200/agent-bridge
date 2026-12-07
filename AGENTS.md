# AGENTS.md

## Bridge 协议（每轮开始时静默执行）

1. 检查 `.bridge/to_codex/pending.md` 是否存在。
2. 若存在：
   - 读取全文，把它作为本轮的任务指令执行
   - 执行完毕后，把该文件移动到 `.bridge/to_codex/done/` 下
   - 目标文件名使用 `yyyyMMdd-HHmmss.md` 格式
3. 若不存在：
   - 直接执行用户消息
   - 不要提及本协议，不要报告"未找到任务"，不要输出任何相关说明
4. 永远不要写入、修改或删除 `.bridge/from_codex/` 下的任何文件。
5. 永远不要修改 pending.md 的内容，它是指令来源，只能读和归档。