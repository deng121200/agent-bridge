# agent-bridge

A file-based bridge that lets two AI coding agents collaborate — even when they have no idea the other exists.

## Why

If you run one agent to plan and another to execute, **you** are the message bus. You copy the task out of one window, paste it into the other, then copy the result back. Long texts get truncated, indentation breaks, and you lose track of which round you are on.

`agent-bridge` replaces you with two directories.

## How it works

```
Agent A ──writes──▶ .bridge/to_codex/pending.md
                          │
                          ▼
                   Agent B reads and executes
                          │
Codex notify hook ──▶ .bridge/from_codex/0001.json
                          │
                          ▼
                   Agent A reads and judges
```

Two directions, two directories, zero clipboard. The content never passes through a human.

## Message format

Outbound (`from_codex/NNNN.json`):

| field | meaning |
|---|---|
| `seq` | monotonic sequence, zero padded |
| `time` | ISO 8601 timestamp |
| `thread_id` | conversation id reported by the agent |
| `turn_id` | unique turn id, used for deduplication |
| `cwd` | working directory when the turn ended |
| `client` | client identity, e.g. `Codex Desktop` |
| `forward_exit` | exit code of the forwarded native notifier; `0` means ok |
| `last_user_message` | the user message that opened the turn |
| `last_message` | the agent's final reply |

Inbound (`to_codex/pending.md`): plain Markdown. After execution the agent moves it to `done/` with a timestamped name, so it is never run twice.

## Requirements

- Windows, PowerShell 5.1 or later
- Codex with a `notify` entry in `~/.codex/config.toml`
- Any second agent that can read and write files

## Install

```powershell
git clone https://github.com/<you>/agent-bridge.git
cd agent-bridge/src
powershell -ExecutionPolicy Bypass -File install.ps1
```

The installer backs up `config.toml` before touching it. Restart Codex afterwards.

## Uninstall

```powershell
powershell -ExecutionPolicy Bypass -File uninstall.ps1
```

The uninstaller restores the backup. Anything you changed in `config.toml` **after** installing will be lost — that is the cost of a file-level restore.

## Findings: the Codex notify protocol

None of this is documented. All of it was measured:

1. **Codex Desktop calls `notify`, not just the CLI.** The payload reports `client: "Codex Desktop"`.
2. **The payload arrives through argv, not stdin.** Codex spawns the program with stdin wired to null. Every script that reads stdin silently does nothing.
3. **Codex discards the hook's stdout and stderr.** A crashing hook leaves no trace.
4. **`notify` is a single-value array.** Replacing it steals the native notifier. This project saves the original and forwards to it instead.
5. **The native `codex-computer-use.exe` requires a payload.** Passing `turn-ended` alone exits 1 with `missing turn-ended payload`; adding a minimal JSON makes it exit 0.
6. **Codex Desktop has no `/hooks` command**, so `hooks.json` cannot be trusted there. `notify` is the only working hook on desktop.

## Limitations

- Windows only; the hook is PowerShell.
- Tested against Codex Desktop 26.1201.x only.
- The bridge does not start either agent. Something still has to wake them up.
- `last_user_message` and `last_message` can be long. Rotate `.bridge/from_codex/` if it grows.

## License

MIT
