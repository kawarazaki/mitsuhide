#!/bin/bash
set -euo pipefail
# 光秀軍団 状態確認スクリプト

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# === 設定読み込み（settings.yaml から） ===
CONFIG_FILE="$SCRIPT_DIR/config/settings.yaml"

# YAMLパーサー（簡易版）
parse_yaml() {
  local key=$1
  if [ -f "$CONFIG_FILE" ]; then
    grep "^${key}:" "$CONFIG_FILE" 2>/dev/null | sed "s/${key}:[[:space:]]*//" | sed 's/#.*//' | tr -d ' '
  fi
}

# 設定値取得（デフォルト値付き）
WORKERS=$(parse_yaml "workers")
WORKERS=${WORKERS:-6}
TESTERS=$(parse_yaml "testers")
TESTERS=${TESTERS:-3}

echo ""
echo "╔════════════════════════════════════════════════════════════╗"
echo "║     🏯 光秀軍団 状態報告 🏯                                ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

# 最新通知
echo "【最新通知】"
if [ -f status/notification.yaml ]; then
  type=$(grep "^type:" status/notification.yaml | sed 's/type:[[:space:]]*//')
  summary=$(grep "^summary:" status/notification.yaml | sed 's/summary:[[:space:]]*//')
  echo "  種別: $type"
  echo "  概要: $summary"
else
  echo "  通知ファイルなし"
fi
echo ""

# 進行中タスク
echo "【足軽の任務状態】（${WORKERS}名体制）"
for i in $(seq 1 $WORKERS); do
  if [ -f "queue/tasks/worker${i}.yaml" ]; then
    task=$(grep "^task:" "queue/tasks/worker${i}.yaml" | head -1)
    if [ "$task" != "task: null" ] && [ "$task" != "task:" ]; then
      echo "  足軽${i}号: 任務あり"
    else
      echo "  足軽${i}号: 待機中"
    fi
  fi
done
echo ""

echo "【目付の任務状態】（${TESTERS}名体制）"
for i in $(seq 1 $TESTERS); do
  if [ -f "queue/tasks/tester${i}.yaml" ]; then
    task=$(grep "^task:" "queue/tasks/tester${i}.yaml" | head -1)
    if [ "$task" != "task: null" ] && [ "$task" != "task:" ]; then
      echo "  目付${i}号: 任務あり"
    else
      echo "  目付${i}号: 待機中"
    fi
  fi
done
echo ""

# 報告書状態
echo "【報告書状態】"
done_count=$(grep -l "status: done" queue/reports/*.yaml 2>/dev/null | wc -l)
failed_count=$(grep -l "status: failed" queue/reports/*.yaml 2>/dev/null | wc -l)
blocked_count=$(grep -l "status: blocked" queue/reports/*.yaml 2>/dev/null | wc -l)
idle_count=$(grep -l "status: idle" queue/reports/*.yaml 2>/dev/null | wc -l)
echo "  完了: ${done_count}件 / 失敗: ${failed_count}件 / ブロック: ${blocked_count}件 / 待機: ${idle_count}件"
echo ""

# 直近ログ
echo "【直近のログ（5件）】"
LOG_FILE="logs/$(date '+%Y-%m-%d').log"
if [ -f "$LOG_FILE" ]; then
  tail -5 "$LOG_FILE"
else
  echo "  本日のログなし"
fi
echo ""

# tmuxセッション確認
echo "【tmuxセッション】"
if tmux has-session -t mitsuhide 2>/dev/null; then
  pane_count=$(tmux list-panes -t mitsuhide 2>/dev/null | wc -l)
  echo "  セッション: 稼働中（${pane_count}ペイン）"
else
  echo "  セッション: 停止中"
fi
echo ""
