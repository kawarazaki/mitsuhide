#!/bin/bash
set -euo pipefail
# 光秀軍団 ヘルスチェックスクリプト
# 全ペインの生存確認を行う

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# 設定読み込み
CONFIG_FILE="$SCRIPT_DIR/config/settings.yaml"
parse_yaml() {
  local key=$1
  grep "^${key}:" "$CONFIG_FILE" 2>/dev/null | sed "s/${key}:[[:space:]]*//" | sed 's/#.*//' | tr -d ' '
}

WORKERS=$(parse_yaml "workers")
WORKERS=${WORKERS:-6}
TESTERS=$(parse_yaml "testers")
TESTERS=${TESTERS:-3}
TOTAL_AGENTS=$((3 + WORKERS + TESTERS))

echo ""
echo "╔════════════════════════════════════════════════════════════╗"
echo "║     🏥 光秀軍団 健康診断 🏥                                ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

# セッション確認
if ! tmux has-session -t mitsuhide 2>/dev/null; then
  echo "【危】tmuxセッション 'mitsuhide' が存在せぬ！"
  echo "      ./start.sh で出陣せよ"
  exit 1
fi

echo "【検】各武将の生存確認中..."
echo ""

# ペイン名の配列
PANE_NAMES=("総大将" "軍師" "侍大将")
for i in $(seq 1 $WORKERS); do
  PANE_NAMES+=("足軽${i}号")
done
for i in $(seq 1 $TESTERS); do
  PANE_NAMES+=("目付${i}号")
done

# 各ペインをチェック
HEALTHY=0
UNHEALTHY=0

for i in $(seq 0 $((TOTAL_AGENTS - 1))); do
  pane_name="${PANE_NAMES[$i]}"

  # ペインの存在確認
  if tmux list-panes -t mitsuhide:0 -F "#{pane_index}" 2>/dev/null | grep -q "^${i}$"; then
    # ペインのプロセス確認
    pane_pid=$(tmux list-panes -t mitsuhide:0.$i -F "#{pane_pid}" 2>/dev/null)
    if [ -n "$pane_pid" ] && ps -p "$pane_pid" > /dev/null 2>&1; then
      echo "  ✅ ${pane_name} (0.$i) - 健在"
      ((HEALTHY++))
    else
      echo "  ❌ ${pane_name} (0.$i) - プロセス停止"
      ((UNHEALTHY++))
    fi
  else
    echo "  ❌ ${pane_name} (0.$i) - ペイン消失"
    ((UNHEALTHY++))
  fi
done

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  健在: ${HEALTHY}名 / 異常: ${UNHEALTHY}名 / 総員: ${TOTAL_AGENTS}名"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

if [ $UNHEALTHY -eq 0 ]; then
  echo "【吉】全軍健在！天晴れでござる！"
  exit 0
else
  echo "【凶】${UNHEALTHY}名に異常あり！"
  echo "      docs/disaster_recovery.md を参照し、復旧せよ"
  exit 1
fi
