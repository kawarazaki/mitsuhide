#!/bin/bash
# 光秀軍団 アラートチェックスクリプト
# 失敗検知・異常状態・殿への通知機能

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# === 設定読み込み ===
CONFIG_FILE="$SCRIPT_DIR/config/settings.yaml"

parse_yaml() {
  local key=$1
  if [ -f "$CONFIG_FILE" ]; then
    grep "^${key}:" "$CONFIG_FILE" 2>/dev/null | sed "s/${key}:[[:space:]]*//" | sed 's/#.*//' | tr -d ' '
  fi
}

WORKERS=$(parse_yaml "workers")
WORKERS=${WORKERS:-6}
TESTERS=$(parse_yaml "testers")
TESTERS=${TESTERS:-3}

# アラート閾値
MAX_RETRY=2                    # 最大再試行回数（これを超えたらアラート）
STALE_MINUTES=30               # 滞留判定時間（分）

# 出力用
ALERTS=()
ALERT_LEVEL="none"             # none / warning / critical

# === ユーティリティ関数 ===

log_alert() {
  local level=$1
  local message=$2
  ALERTS+=("[$level] $message")

  # 最高レベルを記録
  if [ "$level" = "CRITICAL" ]; then
    ALERT_LEVEL="critical"
  elif [ "$level" = "WARNING" ] && [ "$ALERT_LEVEL" != "critical" ]; then
    ALERT_LEVEL="warning"
  fi
}

get_timestamp() {
  date '+%Y-%m-%dT%H:%M:%S+09:00'
}

get_file_age_minutes() {
  local file=$1
  if [ -f "$file" ]; then
    local file_time=$(stat -c %Y "$file" 2>/dev/null || stat -f %m "$file" 2>/dev/null)
    local now=$(date +%s)
    echo $(( (now - file_time) / 60 ))
  else
    echo 0
  fi
}

# === チェック関数 ===

# 1. 3回連続失敗検知
check_repeated_failures() {
  local failed_tasks=()

  for report in queue/reports/*.yaml queue/reports/*.md; do
    [ -f "$report" ] || continue

    # retry_count を確認
    local retry_count=$(grep -E "retry_count:" "$report" 2>/dev/null | head -1 | sed 's/.*retry_count:[[:space:]]*//' | tr -d ' ')

    if [ -n "$retry_count" ] && [ "$retry_count" -ge "$MAX_RETRY" ] 2>/dev/null; then
      local task_id=$(grep -E "task_id:" "$report" 2>/dev/null | head -1 | sed 's/.*task_id:[[:space:]]*//' | tr -d ' ')
      failed_tasks+=("$task_id (retry: $retry_count)")
    fi

    # status: failed を確認
    if grep -q "status: failed" "$report" 2>/dev/null; then
      local task_id=$(grep -E "task_id:" "$report" 2>/dev/null | head -1 | sed 's/.*task_id:[[:space:]]*//' | tr -d ' ')
      if [[ ! " ${failed_tasks[*]} " =~ " $task_id " ]]; then
        failed_tasks+=("$task_id (failed)")
      fi
    fi
  done

  if [ ${#failed_tasks[@]} -gt 0 ]; then
    log_alert "CRITICAL" "連続失敗検知: ${failed_tasks[*]}"
  fi
}

# 2. タスク滞留検知（長時間pending/in_progress）
check_stale_tasks() {
  local stale_tasks=()

  # 足軽のタスクをチェック
  for i in $(seq 1 $WORKERS); do
    local task_file="queue/tasks/worker${i}.yaml"
    [ -f "$task_file" ] || continue

    # status が assigned または in_progress のものをチェック
    if grep -qE "status: (assigned|in_progress)" "$task_file" 2>/dev/null; then
      local age=$(get_file_age_minutes "$task_file")
      if [ "$age" -ge "$STALE_MINUTES" ]; then
        local task_id=$(grep "task_id:" "$task_file" 2>/dev/null | head -1 | sed 's/.*task_id:[[:space:]]*//' | tr -d '"' | tr -d ' ')
        stale_tasks+=("足軽${i}号:${task_id} (${age}分)")
      fi
    fi
  done

  # 目付のタスクをチェック
  for i in $(seq 1 $TESTERS); do
    local task_file="queue/tasks/tester${i}.yaml"
    [ -f "$task_file" ] || continue

    if grep -qE "status: (assigned|in_progress)" "$task_file" 2>/dev/null; then
      local age=$(get_file_age_minutes "$task_file")
      if [ "$age" -ge "$STALE_MINUTES" ]; then
        local task_id=$(grep "task_id:" "$task_file" 2>/dev/null | head -1 | sed 's/.*task_id:[[:space:]]*//' | tr -d '"' | tr -d ' ')
        stale_tasks+=("目付${i}号:${task_id} (${age}分)")
      fi
    fi
  done

  if [ ${#stale_tasks[@]} -gt 0 ]; then
    log_alert "WARNING" "タスク滞留検知: ${stale_tasks[*]}"
  fi
}

# 3. 全足軽ブロック検知
check_all_blocked() {
  local blocked_count=0
  local total_assigned=0

  for i in $(seq 1 $WORKERS); do
    local task_file="queue/tasks/worker${i}.yaml"
    [ -f "$task_file" ] || continue

    # 任務があるかチェック
    if grep -qE "status: (assigned|in_progress|blocked)" "$task_file" 2>/dev/null; then
      ((total_assigned++))

      # ブロック状態をチェック（タスクファイルまたは報告書）
      local report_file="queue/reports/worker${i}_report.yaml"
      if [ -f "$report_file" ] && grep -q "status: blocked" "$report_file" 2>/dev/null; then
        ((blocked_count++))
      fi
    fi
  done

  # 全員がブロックされている場合
  if [ "$total_assigned" -gt 0 ] && [ "$blocked_count" -eq "$total_assigned" ]; then
    log_alert "CRITICAL" "全足軽ブロック！（${blocked_count}/${total_assigned}名）"
  elif [ "$blocked_count" -gt 0 ]; then
    log_alert "WARNING" "足軽ブロック中: ${blocked_count}/${total_assigned}名"
  fi
}

# 4. ペイン応答なし検知（tmux経由）
check_pane_health() {
  if ! tmux has-session -t mitsuhide 2>/dev/null; then
    log_alert "CRITICAL" "tmuxセッション 'mitsuhide' が存在せぬ！"
    return
  fi

  local unhealthy_panes=()
  local total=$((3 + WORKERS + TESTERS))

  for i in $(seq 0 $((total - 1))); do
    if ! tmux list-panes -t mitsuhide:0 -F "#{pane_index}" 2>/dev/null | grep -q "^${i}$"; then
      unhealthy_panes+=("0.$i")
    fi
  done

  if [ ${#unhealthy_panes[@]} -gt 0 ]; then
    log_alert "CRITICAL" "ペイン消失: ${unhealthy_panes[*]}"
  fi
}

# === 通知関数 ===

notify_殿() {
  local notification_file="status/notification.yaml"
  local timestamp=$(get_timestamp)
  local type="none"
  local summary=""
  local details=""

  if [ "$ALERT_LEVEL" = "critical" ]; then
    type="blocked"
    summary="【緊急】重大なアラートを検知"
  elif [ "$ALERT_LEVEL" = "warning" ]; then
    type="question"
    summary="【警告】注意が必要な状態を検知"
  else
    # アラートなし - 通知不要
    return 0
  fi

  # 詳細を構築
  details="■ 検知されたアラート\n"
  for alert in "${ALERTS[@]}"; do
    details+="  - $alert\n"
  done
  details+="\n■ 確認コマンド\n"
  details+="  ./status.sh\n"
  details+="  ./health_check.sh\n"

  # notification.yaml に書き込み
  cat > "$notification_file" << EOF
timestamp: "$timestamp"
type: $type
task_id: alert_check
summary: "$summary"
details: |
$(echo -e "$details" | sed 's/^/  /')
EOF

  echo "【通知】殿への通知を更新: $notification_file"
}

# === メイン処理 ===

echo ""
echo "╔════════════════════════════════════════════════════════════╗"
echo "║     🚨 光秀軍団 アラートチェック 🚨                        ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""
echo "【検】アラート条件をスキャン中..."
echo ""

# 各チェック実行
check_repeated_failures
check_stale_tasks
check_all_blocked
check_pane_health

# 結果表示
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ ${#ALERTS[@]} -eq 0 ]; then
  echo "【吉】異常なし！全軍順調でござる！"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  exit 0
fi

echo "【凶】${#ALERTS[@]}件のアラートを検知！"
echo ""
for alert in "${ALERTS[@]}"; do
  echo "  $alert"
done
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 殿への通知
notify_殿

echo ""
if [ "$ALERT_LEVEL" = "critical" ]; then
  echo "【危】重大アラート発生！殿への通知を更新しました"
  exit 2
else
  echo "【注】警告アラート発生！殿への通知を更新しました"
  exit 1
fi
