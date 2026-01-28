#!/bin/bash
# 光秀（mitsuhide）- 5層マルチエージェント軍団
# 総大将 → 軍師 → 侍大将 → 足軽(N人)/目付(M人)
# 対応環境: WSL / Mac / Linux

set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# === OS判定 ===
detect_os() {
    if grep -qi microsoft /proc/version 2>/dev/null; then
        echo "wsl"
    elif [[ "$(uname)" == "Darwin" ]]; then
        echo "mac"
    elif [[ "$(uname)" == "Linux" ]]; then
        echo "linux"
    else
        echo "unknown"
    fi
}

OS_TYPE=$(detect_os)

# サポート外OSの警告
if [ "$OS_TYPE" = "unknown" ]; then
    echo ""
    echo "╔════════════════════════════════════════════════════════════╗"
    echo "║     ⚠️  警告: サポート外の環境でござる ⚠️                  ║"
    echo "╚════════════════════════════════════════════════════════════╝"
    echo ""
    echo "  検出OS: $(uname -s)"
    echo "  動作保証: WSL / Mac / Linux"
    echo ""
    echo "  続行しますが、問題が発生する可能性がござる。"
    echo ""
fi

# === 設定読み込み（settings.yaml から） ===
CONFIG_FILE="$SCRIPT_DIR/config/settings.yaml"

# YAMLパーサー（簡易版）
parse_yaml() {
  local key=$1
  grep "^${key}:" "$CONFIG_FILE" 2>/dev/null | sed "s/${key}:[[:space:]]*//" | sed 's/#.*//' | tr -d ' '
}

# 設定値取得（デフォルト値付き）
WORKERS=$(parse_yaml "workers")
WORKERS=${WORKERS:-6}
TESTERS=$(parse_yaml "testers")
TESTERS=${TESTERS:-3}
WAIT_TIME=$(parse_yaml "wait_time")
WAIT_TIME=${WAIT_TIME:-20}
SKIP_PERMISSIONS=$(parse_yaml "skip_permissions")
SKIP_PERMISSIONS=${SKIP_PERMISSIONS:-true}

# === 事前条件チェック ===
echo ""
echo "【検】事前条件を確認中..."
echo "  ✓ 環境検出: $OS_TYPE"

# tmux チェック
if ! command -v tmux &> /dev/null; then
  echo "【誤】tmux が見つからぬ！"
  case "$OS_TYPE" in
    wsl|linux)
      echo "      インストール: sudo apt install tmux"
      ;;
    mac)
      echo "      インストール: brew install tmux"
      ;;
    *)
      echo "      インストール: パッケージマネージャーで tmux をインストールせよ"
      ;;
  esac
  exit 1
fi
echo "  ✓ tmux 発見"

# claude チェック
if ! command -v claude &> /dev/null; then
  echo "【誤】claude が見つからぬ！"
  echo "      インストール: npm install -g @anthropic-ai/claude-code"
  exit 1
fi
echo "  ✓ claude 発見"

# 必須ディレクトリ確認
REQUIRED_DIRS=("queue" "queue/tasks" "queue/reports" "status" "logs" "instructions" "config")
for dir in "${REQUIRED_DIRS[@]}"; do
  if [ ! -d "$SCRIPT_DIR/$dir" ]; then
    echo "【誤】ディレクトリが見つからぬ: $dir"
    echo "      作成: mkdir -p $dir"
    exit 1
  fi
done
echo "  ✓ 必須ディレクトリ確認済み"

# 必須ファイル確認
REQUIRED_FILES=("instructions/director.md" "instructions/manager.md" "instructions/lead.md" "instructions/worker.md" "instructions/tester.md")
for file in "${REQUIRED_FILES[@]}"; do
  if [ ! -f "$SCRIPT_DIR/$file" ]; then
    echo "【誤】指示書が見つからぬ: $file"
    exit 1
  fi
done
echo "  ✓ 指示書確認済み"

echo "【成】事前条件チェック完了"
echo ""

echo "╔════════════════════════════════════════════════════════════╗"
echo "║     🏯 光 秀 軍 団 出 陣 🏯                                ║"
echo "║     ～ 5層マルチエージェント統率システム ～                 ║"
echo "║     足軽${WORKERS}人 + 目付${TESTERS}人体制  [環境: ${OS_TYPE}]                  ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

# 既存セッション破棄
tmux kill-session -t mitsuhide 2>/dev/null && echo "【報】既存の陣を撤収" || true

# キューファイル初期化
cat > ./queue/director_to_manager.yaml << 'EOF'
queue: []
EOF

cat > ./queue/manager_to_lead.yaml << 'EOF'
queue: []
EOF

cat > ./queue/lead_to_workers.yaml << 'EOF'
assignments: {}
EOF

# タスク・レポートファイル初期化（足軽N人分）
for i in $(seq 1 $WORKERS); do
  cat > ./queue/tasks/worker${i}.yaml << EOF
task: null
EOF
  cat > ./queue/reports/worker${i}_report.yaml << EOF
worker_id: ashigaru${i}
status: idle
result: null
EOF
done

# 目付M人分
for i in $(seq 1 $TESTERS); do
  cat > ./queue/tasks/tester${i}.yaml << EOF
task: null
EOF
  cat > ./queue/reports/tester${i}_report.yaml << EOF
worker_id: metsuke${i}
status: idle
result: null
EOF
done

# 殿への通知ファイル初期化
cat > ./status/notification.yaml << 'EOF'
timestamp: null
type: none
task_id: null
summary: "待機中"
details: null
EOF

# ダッシュボード初期化
TIMESTAMP=$(date "+%Y-%m-%d %H:%M")
cat > ./dashboard.md << EOF
# 🏯 光秀軍団 戦況報告
最終更新: ${TIMESTAMP}

## 🚨 要対応 - 殿のご判断をお待ちしております
なし

## 🔄 進行中 - 只今、戦闘中でござる
なし

## ✅ 本日の戦果
| 時刻 | 担当 | 任務 | 結果 |
|------|------|------|------|

## 🧪 検分結果
なし

## ❓ 伺い事項
なし
EOF

echo "【成】軍議書類、初期化完了"

# === ペイン数計算 ===
TOTAL_AGENTS=$((3 + WORKERS + TESTERS))  # 総大将 + 軍師 + 侍大将 + 足軽 + 目付

# tmuxセッション作成
tmux new-session -d -s mitsuhide -n main

# ペイン分割（必要数 - 1回分割）
for i in $(seq 2 $TOTAL_AGENTS); do
  tmux split-window -t mitsuhide:0
  tmux select-layout -t mitsuhide:0 tiled
done

# マウスモード有効化
tmux set -g mouse on

# ペインタイトル表示（右上）
tmux set -g pane-border-status top
tmux set -g pane-border-format "#[align=right]#{?pane_active,#[fg=yellow bold],#[fg=white]} #T #[default]"

# タイトルの自動更新を無効化
tmux set -g allow-rename off
tmux set -g automatic-rename off

# === 各ペインにタイトル設定 ===
# 指揮官（0-2）
tmux select-pane -t mitsuhide:0.0 -T "🏯 総大将"
tmux select-pane -t mitsuhide:0.1 -T "📋 軍師"
tmux select-pane -t mitsuhide:0.2 -T "⚔️ 侍大将"

# 足軽（3〜）
ASHIGARU_KANJI=("壱" "弐" "参" "四" "五" "六" "七" "八")
for i in $(seq 1 $WORKERS); do
  pane=$((2 + i))
  tmux select-pane -t "mitsuhide:0.$pane" -T "🚶 足軽${ASHIGARU_KANJI[$((i-1))]}"
done

# 目付（足軽の後）
METSUKE_KANJI=("壱" "弐" "参")
for i in $(seq 1 $TESTERS); do
  pane=$((2 + WORKERS + i))
  tmux select-pane -t "mitsuhide:0.$pane" -T "🔍 目付${METSUKE_KANJI[$((i-1))]}"
done

# 各ペインの初期設定
for i in $(seq 0 $((TOTAL_AGENTS - 1))); do
  tmux send-keys -t "mitsuhide:0.$i" "cd $SCRIPT_DIR" Enter
  tmux send-keys -t "mitsuhide:0.$i" "clear" Enter
done

echo ""
echo "【成】陣形構築完了（${TOTAL_AGENTS}名体制）"
echo ""

# ペインを均等配置
tmux select-layout -t mitsuhide:0 tiled

# === Claude Code 召喚 ===
echo "【戦】各武将にClaude Codeを召喚中..."

CLAUDE_CMD="claude"
if [ "$SKIP_PERMISSIONS" = "true" ]; then
  CLAUDE_CMD="claude --dangerously-skip-permissions"
fi

for i in $(seq 0 $((TOTAL_AGENTS - 1))); do
  tmux send-keys -t "mitsuhide:0.$i" "$CLAUDE_CMD" Enter
done

echo "【成】召喚の儀、完了"
echo ""
echo "【報】${WAIT_TIME}秒待機中（武将の覚醒を待つ）..."
sleep $WAIT_TIME

# === 各武将に役割を伝達 ===
echo "【戦】各武将に指示書を伝達中..."

# 総大将
tmux send-keys -t mitsuhide:0.0 "instructions/director.md を読んで役割を理解せよ。汝は総大将なり。"
sleep 0.3
tmux send-keys -t mitsuhide:0.0 Enter

# 軍師
sleep 1
tmux send-keys -t mitsuhide:0.1 "instructions/manager.md を読んで役割を理解せよ。汝は軍師なり。"
sleep 0.3
tmux send-keys -t mitsuhide:0.1 Enter

# 侍大将
sleep 1
tmux send-keys -t mitsuhide:0.2 "instructions/lead.md を読んで役割を理解せよ。汝は侍大将なり。足軽${WORKERS}名、目付${TESTERS}名を指揮せよ。"
sleep 0.3
tmux send-keys -t mitsuhide:0.2 Enter

# 足軽
for i in $(seq 1 $WORKERS); do
  pane=$((2 + i))
  sleep 1
  tmux send-keys -t "mitsuhide:0.$pane" "instructions/worker.md を読め。汝は足軽${ASHIGARU_KANJI[$((i-1))]}号なり。ペイン番号は0.$pane"
  sleep 0.3
  tmux send-keys -t "mitsuhide:0.$pane" Enter
done

# 目付
for i in $(seq 1 $TESTERS); do
  pane=$((2 + WORKERS + i))
  sleep 1
  tmux send-keys -t "mitsuhide:0.$pane" "instructions/tester.md を読め。汝は目付${METSUKE_KANJI[$((i-1))]}号なり。ペイン番号は0.$pane"
  sleep 0.3
  tmux send-keys -t "mitsuhide:0.$pane" Enter
done

echo ""
echo "╔════════════════════════════════════════════════════════════╗"
echo "║     ⚔️  出 陣 準 備 完 了  ⚔️                              ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""
echo "  総勢${TOTAL_AGENTS}名: 総大将(1) + 軍師(1) + 侍大将(1) + 足軽(${WORKERS}) + 目付(${TESTERS})"
echo ""
echo "  次のステップ:"
echo "    tmux attach -t mitsuhide で陣に入る"
echo "    総大将ペインで命を下す"
echo ""
echo "  終了: tmux kill-session -t mitsuhide"
echo ""
echo "  「天下布武！勝利を掴め！」"
echo ""
