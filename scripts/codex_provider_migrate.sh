#!/usr/bin/env bash
set -euo pipefail

OLD_PROVIDER=""
NEW_PROVIDER="openai"
MODE="dry-run"
CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"

usage() {
  cat <<USAGE
Usage:
  $0 --old <provider> [--new openai] [--dry-run|--single|--apply]

Examples:
  $0 --old gpugeek --new openai --dry-run
  $0 --old gpugeek --new openai --single
  $0 --old gpugeek --new openai --apply

Modes:
  --dry-run   Count matching sessions and print sample files. No changes.
  --single    Back up ~/.codex, migrate only the first matching session file.
  --apply     Back up ~/.codex, migrate all matching session files.
USAGE
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --old)
      OLD_PROVIDER="${2:-}"
      shift 2
      ;;
    --new)
      NEW_PROVIDER="${2:-}"
      shift 2
      ;;
    --dry-run)
      MODE="dry-run"
      shift
      ;;
    --single)
      MODE="single"
      shift
      ;;
    --apply)
      MODE="apply"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [[ -z "$OLD_PROVIDER" ]]; then
  echo "Missing required --old <provider>." >&2
  usage >&2
  exit 2
fi

SESSIONS_DIR="$CODEX_HOME/sessions"
if [[ ! -d "$SESSIONS_DIR" ]]; then
  echo "Sessions directory not found: $SESSIONS_DIR" >&2
  exit 1
fi

pattern="\"model_provider\":\"$OLD_PROVIDER\""
replacement="\"model_provider\":\"$NEW_PROVIDER\""

mapfile -t files < <(grep -RIl "$pattern" "$SESSIONS_DIR" || true)
count="${#files[@]}"

echo "Codex home: $CODEX_HOME"
echo "Old provider: $OLD_PROVIDER"
echo "New provider: $NEW_PROVIDER"
echo "Matching session files: $count"

if [[ "$count" -eq 0 ]]; then
  echo "Nothing to migrate."
  exit 0
fi

echo "Sample files:"
printf '  %s\n' "${files[@]:0:5}"

if [[ "$MODE" == "dry-run" ]]; then
  echo "Dry run complete. No files changed."
  exit 0
fi

backup="$HOME/.codex_backup_before_provider_migration_$(date +%Y%m%d_%H%M%S)"
echo "Creating backup: $backup"
rsync -a --exclude='.git/fsmonitor--daemon.ipc' "$CODEX_HOME/" "$backup/"

if [[ "$MODE" == "single" ]]; then
  target="${files[0]}"
  echo "Migrating one file: $target"
  sed -i '' "s/$pattern/$replacement/g" "$target"
  echo "Done. Restart Codex Desktop and check whether this conversation appears."
  exit 0
fi

if [[ "$MODE" == "apply" ]]; then
  echo "Migrating all matching files..."
  for file in "${files[@]}"; do
    sed -i '' "s/$pattern/$replacement/g" "$file"
  done
  remaining=$(grep -RIl "$pattern" "$SESSIONS_DIR" | wc -l | tr -d ' ')
  migrated=$(grep -RIl "$replacement" "$SESSIONS_DIR" | wc -l | tr -d ' ')
  echo "Remaining old-provider files: $remaining"
  echo "Files containing new provider: $migrated"
  echo "Done. Restart Codex Desktop to re-index sessions."
  exit 0
fi

echo "Invalid mode: $MODE" >&2
exit 2
