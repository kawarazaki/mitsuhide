# 障害復旧手順

## 概要

光秀軍団システムに障害が発生した場合の復旧手順。

---

## 障害レベル分類

| レベル | 状態 | 影響範囲 |
|--------|------|----------|
| L1 | 単一の足軽/目付が停止 | 当該タスクのみ |
| L2 | 侍大将が停止 | 全タスク管理不能 |
| L3 | 軍師/総大将が停止 | 新規指令不能 |
| L4 | tmuxセッション全体が停止 | 全システム停止 |

---

## L1: 単一エージェント停止

### 症状
- 特定のペインが応答しない
- Claude Codeがエラーで終了

### 復旧手順

1. **ペインの状態確認**
```bash
tmux list-panes -t mitsuhide
```

2. **停止したペインを特定**
```bash
# ペイン番号を確認して移動
tmux select-pane -t mitsuhide:0.{N}
```

3. **Claude Code再起動**
```bash
# 該当ペインで
claude --dangerously-skip-permissions
```

4. **役割を再伝達**
```bash
# 例: 足軽壱号の場合
tmux send-keys -t mitsuhide:0.3 "instructions/worker.md を読め。汝は足軽壱号なり。"
tmux send-keys -t mitsuhide:0.3 Enter
```

5. **未完了タスクの再割当**
- 侍大将に報告し、同じタスクを再割当

---

## L2: 侍大将停止

### 症状
- ペイン0.2が応答しない
- dashboard.mdが更新されない
- 足軽からの報告が処理されない

### 復旧手順

1. **侍大将ペインでClaude再起動**
```bash
tmux send-keys -t mitsuhide:0.2 "claude --dangerously-skip-permissions" Enter
```

2. **役割を再伝達**
```bash
tmux send-keys -t mitsuhide:0.2 "instructions/lead.md を読め。汝は侍大将なり。"
tmux send-keys -t mitsuhide:0.2 Enter
```

3. **状態の復元**
```bash
tmux send-keys -t mitsuhide:0.2 "dashboard.md と queue/reports/ を確認し、未処理の報告を処理せよ。"
tmux send-keys -t mitsuhide:0.2 Enter
```

---

## L3: 軍師/総大将停止

### 症状
- ペイン0.0または0.1が応答しない
- 新規指令が処理されない

### 復旧手順

1. **該当ペインでClaude再起動**
```bash
# 総大将
tmux send-keys -t mitsuhide:0.0 "claude --dangerously-skip-permissions" Enter
# 軍師
tmux send-keys -t mitsuhide:0.1 "claude --dangerously-skip-permissions" Enter
```

2. **役割を再伝達**
```bash
# 総大将
tmux send-keys -t mitsuhide:0.0 "instructions/director.md を読め。汝は総大将なり。"
tmux send-keys -t mitsuhide:0.0 Enter
# 軍師
tmux send-keys -t mitsuhide:0.1 "instructions/manager.md を読め。汝は軍師なり。"
tmux send-keys -t mitsuhide:0.1 Enter
```

3. **キューの確認**
- `queue/director_to_manager.yaml` の未処理指令を確認
- 必要に応じて再送信

---

## L4: 全システム停止

### 症状
- tmuxセッションが消失
- 全ペインがアクセス不能

### 復旧手順

1. **セッション確認**
```bash
tmux list-sessions
```

2. **セッションが存在しない場合、再起動**
```bash
cd /path/to/mitsuhide
./start.sh
```

3. **進行中だったタスクの確認**
```bash
# 最後のログを確認
tail -50 logs/$(date '+%Y-%m-%d').log

# 未完了タスクを確認
grep "status: assigned\|status: in_progress" queue/tasks/*.yaml
```

4. **殿に状況報告**
- 再起動したことを伝達
- 進行中だったタスクの状態を報告

---

## 複合障害シナリオ

### C1: 複数足軽同時停止

#### 想定原因
- メモリ不足による複数プロセスの強制終了
- Claude API のレート制限到達
- ネットワーク障害による複数接続断

#### 検知方法
```bash
# 全足軽ペインの応答確認
for i in 3 4 5 6 7 8; do
  echo -n "足軽ペイン 0.$i: "
  tmux send-keys -t "mitsuhide:0.$i" "" 2>/dev/null && echo "応答あり" || echo "応答なし"
done
```

#### 復旧手順

1. **影響範囲の特定**
```bash
# 停止している足軽を列挙
./status.sh | grep -E "足軽.*応答なし"
```

2. **リソース状況確認**
```bash
# メモリ使用状況
free -h
# Claude プロセス確認
ps aux | grep claude
```

3. **段階的再起動**（一度に全員を起動しない）
```bash
# 2名ずつ間隔を空けて再起動
for i in 3 4; do
  tmux send-keys -t "mitsuhide:0.$i" "claude --dangerously-skip-permissions" Enter
  sleep 10
done
# 安定を確認後、残りを再起動
for i in 5 6 7 8; do
  tmux send-keys -t "mitsuhide:0.$i" "claude --dangerously-skip-permissions" Enter
  sleep 10
done
```

4. **役割の再伝達**
```bash
NAMES=("壱" "弐" "参" "四" "五" "六")
PANES=(3 4 5 6 7 8)
for i in {0..5}; do
  p=${PANES[$i]}
  tmux send-keys -t "mitsuhide:0.$p" "instructions/worker.md を読め。汝は足軽${NAMES[$i]}号なり。ペイン番号は0.$p"
  sleep 0.3
  tmux send-keys -t "mitsuhide:0.$p" Enter
  sleep 5
done
```

5. **侍大将に報告し、未完了タスクの再割当を依頼**

---

### C2: 軍師（Manager）停止時の迂回運用

#### 症状
- ペイン0.1が応答しない
- 新規指令が軍師で滞留

#### 影響範囲
- 総大将からの指令が侍大将に伝わらない
- 作戦立案機能の喪失

#### 迂回手順（軍師復旧まで）

1. **総大将に迂回運用を伝達**
```bash
tmux send-keys -t mitsuhide:0.0 '軍師が停止した。復旧まで侍大将に直接指令を送る迂回運用に切り替える。'
tmux send-keys -t mitsuhide:0.0 Enter
```

2. **総大将から侍大将への直接伝令**
```bash
# 通常: 総大将 → 軍師 → 侍大将
# 迂回: 総大将 → 侍大将（直接）
tmux send-keys -t mitsuhide:0.0 'queue/director_to_manager.yaml の指令を queue/manager_to_lead.yaml に直接転記し、侍大将に伝達せよ。'
tmux send-keys -t mitsuhide:0.0 Enter
```

3. **軍師の復旧作業**（並行して実施）
```bash
tmux send-keys -t mitsuhide:0.1 "claude --dangerously-skip-permissions" Enter
sleep 20
tmux send-keys -t mitsuhide:0.1 "instructions/manager.md を読め。汝は軍師なり。"
tmux send-keys -t mitsuhide:0.1 Enter
```

4. **迂回運用の解除**
```bash
tmux send-keys -t mitsuhide:0.0 '軍師が復旧した。通常運用に復帰せよ。'
tmux send-keys -t mitsuhide:0.0 Enter
```

---

### C3: ペイン消失

#### 症状
- `tmux list-panes -t mitsuhide` でペインが12個未満
- 特定のペインにアクセスするとエラー

#### 原因
- tmuxのメモリ不足
- 手動でのペイン削除（誤操作）
- システムのOOMキラー発動

#### 復旧手順

1. **消失ペインの特定**
```bash
# 現在のペイン数確認
tmux list-panes -t mitsuhide | wc -l
# 期待値: 12

# どのペインが消失したか確認
for i in $(seq 0 11); do
  tmux select-pane -t "mitsuhide:0.$i" 2>/dev/null || echo "ペイン 0.$i 消失"
done
```

2. **ペインの再作成**
```bash
# 例: ペイン0.6（足軽四号）が消失した場合
# まず隣接ペインを分割
tmux select-pane -t mitsuhide:0.5
tmux split-window -h

# 注意: ペイン番号が再割当されるため、
# 全ペインの役割を再確認する必要がある
```

3. **全ペインの役割再確認**
```bash
# ペイン番号が変わった可能性があるため、全員に確認
./status.sh
```

4. **完全な復旧が困難な場合**
```bash
# セッションを破棄して再構築
tmux kill-session -t mitsuhide
./start.sh
```

---

### C4: queue/ファイル破損

#### 症状
- YAMLファイルの読み込みエラー
- 「syntax error」「invalid YAML」等のエラーメッセージ

#### 検知方法
```bash
# 全YAMLファイルの構文チェック
for f in queue/*.yaml queue/tasks/*.yaml queue/reports/*.yaml; do
  python3 -c "import yaml; yaml.safe_load(open('$f'))" 2>/dev/null || echo "破損: $f"
done
```

#### 復旧手順

1. **破損ファイルの特定**
```bash
# 詳細なエラー内容を確認
python3 -c "import yaml; yaml.safe_load(open('queue/tasks/worker4.yaml'))"
```

2. **バックアップからの復元**
```bash
# 最新バックアップの確認
ls -la backup_*.tar.gz | tail -1

# バックアップから個別ファイルを復元
tar -xzf backup_YYYYMMDD_HHMMSS.tar.gz queue/tasks/worker4.yaml
```

3. **バックアップがない場合の再初期化**
```bash
# 該当ファイルを初期状態に戻す
# 例: worker4.yaml
cat > queue/tasks/worker4.yaml << 'EOF'
task: null
EOF

# 例: 報告書
cat > queue/reports/worker4_report.yaml << 'EOF'
worker_id: ashigaru4
status: idle
result: null
EOF
```

4. **進行中タスクの損失確認**
```bash
# ログから最後の状態を確認
grep "worker4" logs/$(date '+%Y-%m-%d').log | tail -10

# 侍大将に報告し、必要に応じてタスク再割当を依頼
```

5. **予防: 定期バックアップの設定**
```bash
# crontabに追加（1時間ごと）
0 * * * * cd /path/to/mitsuhide && tar -czf backup_$(date '+\%Y\%m\%d_\%H\%M\%S').tar.gz queue/ logs/ dashboard.md status/
```

---

## 予防措置

### 定期バックアップ推奨

```bash
# queue/ と logs/ のバックアップ
tar -czf backup_$(date '+%Y%m%d_%H%M%S').tar.gz queue/ logs/ dashboard.md status/
```

### ヘルスチェック

```bash
# 全ペインの生存確認
for i in $(seq 0 11); do
  tmux send-keys -t "mitsuhide:0.$i" "" 2>/dev/null || echo "ペイン $i 応答なし"
done
```

---

## 連絡先

障害発生時は `status/notification.yaml` を更新し、殿に報告せよ。

```yaml
timestamp: "2026-01-28T12:00:00+09:00"
type: blocked
task_id: system_error
summary: "システム障害発生"
details: |
  障害レベル: L{N}
  発生時刻: YYYY-MM-DD HH:MM
  症状: ...
  対応状況: ...
```
