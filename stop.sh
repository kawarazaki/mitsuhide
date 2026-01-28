#!/bin/bash
# 光秀軍団 緊急停止スクリプト
# 全エージェントを安全に停止する

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo ""
echo "╔════════════════════════════════════════════════════════════╗"
echo "║     🛑 光秀軍団 撤退命令 🛑                                ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

# セッション確認
if ! tmux has-session -t mitsuhide 2>/dev/null; then
  echo "【報】tmuxセッション 'mitsuhide' は既に存在せぬ"
  exit 0
fi

# 確認プロンプト
read -p "本当に全軍を撤退させますか？ (y/N): " confirm
if [ "$confirm" != "y" ] && [ "$confirm" != "Y" ]; then
  echo "【報】撤退中止"
  exit 0
fi

echo ""
echo "【戦】各武将にCtrl+Cを送信中..."

# 各ペインにCtrl+Cを送信
pane_count=$(tmux list-panes -t mitsuhide:0 -F "#{pane_index}" 2>/dev/null | wc -l)
for i in $(seq 0 $((pane_count - 1))); do
  tmux send-keys -t "mitsuhide:0.$i" C-c 2>/dev/null
  sleep 0.1
done

echo "【報】2秒待機..."
sleep 2

echo "【戦】各武将に /exit を送信中..."

# /exit コマンドを送信
for i in $(seq 0 $((pane_count - 1))); do
  tmux send-keys -t "mitsuhide:0.$i" "/exit" Enter 2>/dev/null
  sleep 0.1
done

echo "【報】3秒待機..."
sleep 3

# セッション終了
echo "【戦】陣を撤収..."
tmux kill-session -t mitsuhide 2>/dev/null

echo ""
echo "╔════════════════════════════════════════════════════════════╗"
echo "║     🏳️ 撤退完了 🏳️                                        ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""
echo "  再出陣: ./start.sh"
echo ""
