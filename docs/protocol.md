# Protocol

The bridge is two directories and one naming rule. No daemon, no socket, no port.

## Directories

```
<project>/.bridge/
├── from_codex/          outbound messages, written by the agent's hook
│   ├── 0001.json
│   └── 0002.json
└── to_codex/            inbound tasks, written by the judging agent
    ├── pending.md       at most one at a time
    └── done/
        └── 20261207-223928.md
```

## Outbound: `from_codex/NNNN.json`

Written by the hook at the end of every agent turn.

```json
{
  "seq": 4,
  "time": "2026-12-07T22:32:51.0680416+08:00",
  "thread_id": "01a250aa-a564-7c72-a265-f4098ca85913",
  "turn_id": "01a250ea-ffee-7df3-a96a-453efd44dff4",
  "cwd": "C:\\path\\to\\project",
  "client": "Codex Desktop",
  "forward_exit": 0,
  "last_user_message": "开始",
  "last_message": "BRIDGE OK"
}
```

Rules:

- `seq` is `max(existing) + 1`, formatted `D4`. Consumers read in sequence order.
- `turn_id` is the deduplication key. The hook scans existing files and exits if the turn was already recorded.
- `forward_exit` is diagnostic only. `-1` means the forwarder was never invoked; `0` means the native notifier accepted the call.
- Files are written as UTF-8 **without BOM**. PowerShell 5.1's `-Encoding UTF8` adds a BOM; use `UTF8Encoding($false)`.

## Inbound: `to_codex/pending.md`

Any Markdown. The agent's `AGENTS.md` instructs it to check for this file at the start of every turn:

1. If present: read it, treat it as this turn's instruction, execute.
2. After execution: move it to `done/` as `yyyyMMdd-HHmmss.md`.
3. If absent: proceed normally and say nothing about the protocol.

Silence matters. A rule that reports "no task found" on every turn turns the conversation into noise.

## Adapters

Only one adapter exists today: Codex's `notify` hook. Adding another agent means writing a hook that produces `NNNN.json` with the same fields — the protocol does not care which agent produced it.

## Guarantees

- At-most-once execution of a task, enforced by moving the file out of `pending.md`.
- No message loss across restarts: everything is on disk.
- No ordering assumptions beyond `seq`.
