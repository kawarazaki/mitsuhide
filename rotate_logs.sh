#!/bin/bash
set -euo pipefail
# 光秀軍団 ログローテーションスクリプト
# 古いログを削除し、ディスク容量を確保

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# 設定読み込み
CONFIG_FILE="$SCRIPT_DIR/config/settings.yaml"
parse_yaml() {
  local key=$1
  grep "^${key}:" "$CONFIG_FILE" 2>/dev/null | sed "s/${key}:[[:space:]]*//" | sed 's/#.*//' | tr -d ' '
}

RETENTION_DAYS=$(parse_yaml "log_retention_days")
RETENTION_DAYS=${RETENTION_DAYS:-30}

echo ""
echo "╔════════════════════════════════════════════════════════════╗"
echo "║     🗑️ 光秀軍団 ログ整理 🗑️                               ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

LOG_DIR="$SCRIPT_DIR/logs"

if [ ! -d "$LOG_DIR" ]; then
  echo "【報】ログディレクトリが存在せぬ"
  exit 0
fi

# 削除対象のファイルを検索
echo "【検】${RETENTION_DAYS}日以上前のログを検索中..."

OLD_LOGS=$(find "$LOG_DIR" -name "*.log" -type f -mtime +$RETENTION_DAYS 2>/dev/null)

if [ -z "$OLD_LOGS" ]; then
  echo "【報】削除対象のログなし"
  echo ""

  # 現在のログ状況を表示
  LOG_COUNT=$(find "$LOG_DIR" -name "*.log" -type f 2>/dev/null | wc -l)
  LOG_SIZE=$(du -sh "$LOG_DIR" 2>/dev/null | cut -f1)
  echo "  現在のログ: ${LOG_COUNT}ファイル (${LOG_SIZE})"
  exit 0
fi

# 削除対象を表示
echo ""
echo "【報】削除対象:"
echo "$OLD_LOGS" | while read f; do
  echo "  - $(basename "$f")"
done
echo ""

DELETE_COUNT=$(echo "$OLD_LOGS" | wc -l)

# 確認
read -p "${DELETE_COUNT}ファイルを削除しますか？ (y/N): " confirm
if [ "$confirm" != "y" ] && [ "$confirm" != "Y" ]; then
  echo "【報】削除中止"
  exit 0
fi

# 削除実行
echo ""
echo "【戦】削除中..."
echo "$OLD_LOGS" | xargs rm -f

echo "【成】${DELETE_COUNT}ファイル削除完了"
echo ""

# 現在のログ状況を表示
LOG_COUNT=$(find "$LOG_DIR" -name "*.log" -type f 2>/dev/null | wc -l)
LOG_SIZE=$(du -sh "$LOG_DIR" 2>/dev/null | cut -f1)
echo "  残りのログ: ${LOG_COUNT}ファイル (${LOG_SIZE})"
echo ""
