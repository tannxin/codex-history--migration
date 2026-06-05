# Background Notes

This project was extracted from a real migration workflow:

1. Codex Desktop originally used a custom API provider named `gpugeek`.
2. The user switched to official ChatGPT account login.
3. Old conversation history disappeared from the Codex Desktop UI.
4. The underlying `.jsonl` session files still existed under `~/.codex/sessions`.
5. Counting providers showed many sessions tagged with `"model_provider":"gpugeek"` and only a few tagged with `"model_provider":"openai"`.
6. Replacing the old provider marker with `openai` allowed Codex Desktop to display the old sessions again after restart.

The key lesson is that the migration is not about recovering deleted files. In many cases, the files are still present; the UI simply does not surface them under the new login/provider mode.
