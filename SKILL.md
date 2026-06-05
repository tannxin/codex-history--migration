---
name: codex-chatgpt-history-migration
description: Use this skill when migrating Codex Desktop/CLI from a custom API model provider, such as GPUGeek, to official ChatGPT account login while preserving local Codex conversation history. Trigger when the user mentions Codex Desktop history disappearing after switching from API key/provider login to ChatGPT OAuth, model_provider mismatches, ~/.codex/sessions, gpugeek/openai provider migration, or restoring Codex conversations after updating/login changes.
---

# Codex ChatGPT History Migration

## Purpose

Help the user switch Codex Desktop/CLI from a custom API provider to official ChatGPT account login while preserving local conversation history.

This skill is designed for cases where:

- Codex previously used a custom provider in `~/.codex/config.toml`, for example `model_provider = "gpugeek"`.
- The user switches to official ChatGPT login.
- Old conversations disappear from the Codex Desktop sidebar/search.
- The files still exist under `~/.codex/sessions`, but their `session_meta.payload.model_provider` remains set to the old provider.

## Key Idea

Codex conversation files are usually stored locally under:

```bash
~/.codex/sessions
```

Each conversation is commonly a `.jsonl` file whose first metadata record includes a provider marker like:

```json
"model_provider":"gpugeek"
```

After switching to official ChatGPT account login, Codex Desktop may only show sessions associated with:

```json
"model_provider":"openai"
```

The recovery strategy is:

1. Back up the entire `~/.codex` directory.
2. Remove the top-level custom provider override from `~/.codex/config.toml`.
3. Log in with official ChatGPT OAuth.
4. Confirm old session files still exist.
5. Replace old `model_provider` values in session files with `openai`.
6. Restart Codex Desktop and let it re-index the sessions.

## Safety Rules

Always follow these rules:

- Do not delete `~/.codex/sessions`.
- Do not delete SQLite state files unless the user explicitly asks and a backup exists.
- Always create a timestamped backup before modifying any Codex files.
- Prefer a dry run or single-file test before batch migration.
- Do not expose API keys, OAuth tokens, or `auth.json` secrets in the chat.
- If the user pastes `auth.json`, tell them not to share token fields publicly.
- Keep plugin, marketplace, desktop, MCP, and project trust settings intact unless the user explicitly wants them changed.

## Typical Config Fix

When the user wants Codex Desktop to use official ChatGPT account login, inspect `~/.codex/config.toml` and identify top-level provider overrides like:

```toml
model = "gpt-5.5"
model_provider = "gpugeek"
```

Recommend commenting only those top-level lines:

```toml
# model = "gpt-5.5"
# model_provider = "gpugeek"
```

Keep provider definitions and profiles unless the user wants to remove them:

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

This preserves the custom provider for explicit profile use while preventing Codex Desktop from defaulting to it.

## Login Check

Ask the user to run:

```bash
codex login status
```

A successful official account login should indicate ChatGPT/OAuth-style authentication. Exact output may vary by Codex version.

If needed, have the user run:

```bash
codex logout
codex login
```

Then select `Sign in with ChatGPT`.

## Session Count Check

Ask the user to count old and new provider sessions:

```bash
grep -RIl '"model_provider":"gpugeek"' ~/.codex/sessions | wc -l
grep -RIl '"model_provider":"openai"' ~/.codex/sessions | wc -l
```

Explain that `grep -RI` can print huge JSONL lines if `l` is omitted. Use `-l` to list filenames only.

## Backup

Use one of these backup methods before migration.

Basic backup:

```bash
cp -r ~/.codex ~/.codex_backup_before_chatgpt_login_$(date +%Y%m%d_%H%M%S)
```

If macOS reports a socket not copied, such as `.git/fsmonitor--daemon.ipc`, explain that this is normal and not the session history.

More robust backup:

```bash
rsync -a --exclude='.git/fsmonitor--daemon.ipc' ~/.codex/ ~/.codex_backup_before_chatgpt_login_rsync/
```

## Single-File Test Migration

Before batch migration, test one file:

```bash
grep -RIl '"model_provider":"gpugeek"' ~/.codex/sessions | head -1
```

Then replace only that file:

```bash
sed -i '' 's/"model_provider":"gpugeek"/"model_provider":"openai"/g' /absolute/path/to/one-rollout-file.jsonl
```

Confirm:

```bash
grep '"model_provider"' /absolute/path/to/one-rollout-file.jsonl | head -1
```

Restart Codex Desktop and check whether the old conversation appears.

## Batch Migration

After the single-file test works, batch migrate:

```bash
grep -RIl '"model_provider":"gpugeek"' ~/.codex/sessions | xargs sed -i '' 's/"model_provider":"gpugeek"/"model_provider":"openai"/g'
```

Confirm:

```bash
grep -RIl '"model_provider":"gpugeek"' ~/.codex/sessions | wc -l
grep -RIl '"model_provider":"openai"' ~/.codex/sessions | wc -l
```

A successful migration usually leaves the old provider count at `0` and increases the `openai` count.

## Optional Script

This skill includes `scripts/codex_provider_migrate.sh`.

Usage:

```bash
bash scripts/codex_provider_migrate.sh --old gpugeek --new openai --dry-run
bash scripts/codex_provider_migrate.sh --old gpugeek --new openai --single
bash scripts/codex_provider_migrate.sh --old gpugeek --new openai --apply
```

The script backs up `~/.codex` before any write operation.

## Troubleshooting

If sessions still do not appear:

1. Confirm `~/.codex/sessions` exists.
2. Confirm migrated files contain `"model_provider":"openai"`.
3. Fully quit and restart Codex Desktop.
4. Check for SQLite state files:

```bash
ls ~/.codex | grep sqlite
```

Do not recommend deleting SQLite files as a first step. Ask the user to share filenames first, not file contents.

If history appears in search but not sidebar, explain that indexing may be partially rebuilt and restart may be needed.

If phone/mobile control disappears after switching login, treat it separately from history migration. Ask the user to verify app version, same account on mobile and desktop, and Codex mobile/QR binding state.

## Final Response Pattern

When helping the user, keep responses short and operational:

- State what the current evidence means.
- Give the next one or two commands.
- Warn before destructive or batch operations.
- Do not dump long explanations unless the user asks.

Example:

```text
很好，说明历史文件还在。下一步先不要批量改，先做单文件测试：

<command>

如果重启 Codex 后这条会话出现，再批量迁移剩余会话。
```
