# Codex ChatGPT History Migration Skill

一个用于 **Codex Desktop / Codex CLI 从自定义 API Provider 切换到官方 ChatGPT 账号登录时，恢复本地历史对话显示** 的可复用 Skill。

## 背景

在 Codex Desktop 里，很多人一开始会通过 `~/.codex/config.toml` 配置第三方或中转 API，例如：

```toml
model = "gpt-5.5"
model_provider = "gpugeek"
```

后续如果切换为官方 ChatGPT 账号登录，可能会遇到一个现象：

- 旧的 Codex 对话历史在侧边栏或搜索里消失；
- `~/.codex/sessions` 里的 `.jsonl` 会话文件其实还在；
- 旧会话的元数据里仍然记录着旧 provider，例如：

```json
"model_provider":"gpugeek"
```

而官方账号登录模式下，Codex Desktop 可能只索引或显示 `model_provider` 为 `openai` 的本地会话。因此，本项目提供一个安全的迁移 SOP 和辅助脚本，把旧会话 provider 标记迁移到官方账号模式可识别的形式。

> 这不是官方迁移工具，而是基于本地 Codex session 文件结构的实用修复流程。执行任何写入前都应该先备份。

## 适用场景

适用于以下情况：

- 你之前用 API key / 中转 API / 自定义 `model_provider` 使用 Codex；
- 你现在想切换为官方 ChatGPT 账号登录；
- 切换后旧对话历史不显示，但 `~/.codex/sessions` 文件还存在；
- 你希望保留旧历史，并让 Codex Desktop 重新显示它们。

## 项目结构

```text
.
├── SKILL.md
├── README.md
├── docs_background.md
└── scripts
    └── codex_provider_migrate.sh
```

文件说明：

- `SKILL.md`：Codex Skill 主体，包含完整迁移流程、判断逻辑和安全规则；
- `scripts/codex_provider_migrate.sh`：辅助脚本，支持 dry-run、单文件测试和批量迁移；
- `README.md`：项目背景和使用说明；
- `docs_background.md`：从真实迁移流程抽象出的背景记录。

## 使用前准备

先确认 Codex 的历史会话文件是否还在：

```bash
grep -RIl '"model_provider":"gpugeek"' ~/.codex/sessions | wc -l
grep -RIl '"model_provider":"openai"' ~/.codex/sessions | wc -l
```

如果旧 provider 数量大于 0，说明旧历史文件大概率还在，只是没有被当前登录模式正确显示。

## 配置切换建议

如果你要让 Codex Desktop 默认走官方 ChatGPT 账号，通常只需要注释掉 `~/.codex/config.toml` 顶层的 provider 覆盖：

```toml
# model = "gpt-5.5"
# model_provider = "gpugeek"
model_reasoning_effort = "xhigh"
```

保留下面这类 provider/profile 配置通常是安全的，它们不会在默认模式下启用：

```toml
[model_providers.gpugeek]
name = "GPUGeek"
base_url = "https://api.gpugeek.com/v1"
env_key = "GPU_GEEK_API_KEY"
wire_api = "responses"
requires_openai_auth = false
supports_websockets = false

[profiles.gpugeek]
model = "Vendor2/Gpt-5.5"
model_provider = "gpugeek"
model_reasoning_effort = "xhigh"
```

然后重新登录官方账号：

```bash
codex logout
codex login
```

登录时选择 `Sign in with ChatGPT`。

## 脚本用法

脚本默认不会直接修改文件，建议先 dry-run。

```bash
bash scripts/codex_provider_migrate.sh --old gpugeek --new openai --dry-run
```

输出会显示：

- Codex home 路径；
- 匹配到的旧 provider 会话数量；
- 前几个样例文件；
- 不会修改任何文件。

### 单文件测试

推荐先只迁移一条会话：

```bash
bash scripts/codex_provider_migrate.sh --old gpugeek --new openai --single
```

脚本会先备份整个 `~/.codex`，然后只改第一条匹配的 session 文件。完成后重启 Codex Desktop，检查这条旧对话是否恢复显示。

### 批量迁移

确认单文件测试成功后，再批量迁移：

```bash
bash scripts/codex_provider_migrate.sh --old gpugeek --new openai --apply
```

完成后检查：

```bash
grep -RIl '"model_provider":"gpugeek"' ~/.codex/sessions | wc -l
grep -RIl '"model_provider":"openai"' ~/.codex/sessions | wc -l
```

理想情况下，旧 provider 数量变为 `0`，`openai` 数量增加。

## 安全原则

本 Skill 和脚本遵循以下原则：

- 先备份，再修改；
- 默认 dry-run，不默认写入；
- 优先单文件测试，再批量迁移；
- 不删除 `~/.codex/sessions`；
- 不主动删除 SQLite 状态库；
- 不暴露 `auth.json`、API key、OAuth token 等敏感信息；
- 不修改 Codex Desktop 插件、marketplace、MCP、项目 trust 配置。

## 常见问题

### 备份时报 socket 文件无法复制怎么办？

如果看到类似：

```text
.git/fsmonitor--daemon.ipc is a socket (not copied)
```

一般可以忽略。它是 Git fsmonitor 的临时通信文件，不是 Codex 对话历史，也不是关键配置。

### 为什么 `grep` 输出特别长？

Codex 的 `.jsonl` 文件一行可能包含很长的 `base_instructions`。如果忘记加 `-l`，`grep` 会把整行打印出来，看起来非常长。

推荐使用：

```bash
grep -RIl '"model_provider":"gpugeek"' ~/.codex/sessions | head
```

`-l` 表示只输出文件名。

### 迁移后历史还是不显示怎么办？

先确认：

```bash
grep -RIl '"model_provider":"gpugeek"' ~/.codex/sessions | wc -l
grep -RIl '"model_provider":"openai"' ~/.codex/sessions | wc -l
```

然后完全退出并重启 Codex Desktop，让它重新索引。不要第一时间删除 SQLite 文件；如需处理状态库，应先确认备份存在。

## 许可证

未指定许可证。发布到公开 GitHub 仓库前，请根据自己的需求添加 LICENSE 文件。
