#!/bin/bash
set -euo pipefail
# 殿への即時通知 - 完了通知を監視してメッセージを表示

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NOTIFICATION_FILE="$SCRIPT_DIR/status/notification.yaml"

echo "🏯 光秀軍団 通知監視開始"
echo "   Ctrl+C で終了"
echo ""

LAST_TIMESTAMP=""

while true; do
  if [ -f "$NOTIFICATION_FILE" ]; then
    CURRENT_TIMESTAMP=$(grep "^timestamp:" "$NOTIFICATION_FILE" | cut -d'"' -f2)
    TYPE=$(grep "^type:" "$NOTIFICATION_FILE" | awk '{print $2}')

    if [ "$CURRENT_TIMESTAMP" != "$LAST_TIMESTAMP" ] && [ "$TYPE" = "completed" ]; then
      SUMMARY=$(grep "^summary:" "$NOTIFICATION_FILE" | cut -d'"' -f2)
      echo ""
      echo "╔════════════════════════════════════════════════════════════╗"
      echo "║  🏯 通知受信！                                             ║"
      echo "╚════════════════════════════════════════════════════════════╝"
      echo ""
      echo "  時刻: $CURRENT_TIMESTAMP"
      echo "  内容: $SUMMARY"
      echo ""
      echo "  詳細は dashboard.md または status/notification.yaml を確認"
      echo ""

      # 通知音（Windowsの場合）
      echo -e "\a"

      LAST_TIMESTAMP="$CURRENT_TIMESTAMP"
    fi
  fi
  sleep 2
done
