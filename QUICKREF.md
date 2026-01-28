# 光秀軍団 クイックリファレンス

## 起動・停止

```bash
# 出陣（全員起動）
./start.sh

# 撤退（全員停止）
./stop.sh

# 陣に入る
tmux attach -t mitsuhide
```

## 状態確認

```bash
# 全体状況
./status.sh

# 健康診断
./health_check.sh

# 通知監視
./watch_notification.sh

# ダッシュボード確認
cat dashboard.md
```

## ログ・メンテナンス

```bash
# 今日のログ
cat logs/$(date '+%Y-%m-%d').log

# リアルタイム監視
tail -f logs/$(date '+%Y-%m-%d').log

# 古いログ削除
./rotate_logs.sh
```

## 新プロジェクト

```bash
# 別プロジェクトにコピー
./init_project.sh /path/to/project "プロジェクト名"
```

## tmux操作

```bash
# ペイン移動（マウスモード有効）
クリックで移動

# ペイン一覧
tmux list-panes -t mitsuhide

# 特定ペインに命令
tmux send-keys -t mitsuhide:0.0 'メッセージ'
tmux send-keys -t mitsuhide:0.0 Enter
```

## ペイン番号

| ペイン | 役職 | 任務書 |
|--------|------|--------|
| 0.0 | 総大将 | instructions/director.md |
| 0.1 | 軍師 | instructions/manager.md |
| 0.2 | 侍大将 | instructions/lead.md |
| 0.3-0.8 | 足軽1-6 | instructions/worker.md |
| 0.9-0.11 | 目付1-3 | instructions/tester.md |

## キューファイル

```
queue/
├── director_to_manager.yaml  # 総大将→軍師
├── manager_to_lead.yaml      # 軍師→侍大将
├── tasks/worker{N}.yaml      # 侍大将→足軽
├── tasks/tester{N}.yaml      # 侍大将→目付
└── reports/                  # 報告書
```

## 緊急時

```bash
# 単体ペイン復旧
tmux send-keys -t mitsuhide:0.{N} "claude --dangerously-skip-permissions" Enter

# 役割再伝達
tmux send-keys -t mitsuhide:0.{N} "instructions/xxx.md を読め"
tmux send-keys -t mitsuhide:0.{N} Enter

# 全停止
tmux kill-session -t mitsuhide
```

## 設定ファイル

`config/settings.yaml`:
```yaml
workers: 6              # 足軽の人数（1-8）
testers: 3              # 目付の人数（1-3）
language: ja            # 言語 (ja / en)
timezone: Asia/Tokyo    # タイムゾーン
skip_permissions: true  # --dangerously-skip-permissions
wait_time: 20           # 武将覚醒待機時間（秒）
maximized: true         # 最大化起動
log_retention_days: 30  # ログ保存期間（日）
```

## ドキュメント

| ファイル | 内容 |
|----------|------|
| docs/ssot.md | 状態管理の真実の源泉 |
| docs/schemas.md | YAMLスキーマ定義 |
| docs/logging.md | ログ運用フロー |
| docs/error_handling.md | エラー分類と対応 |
| docs/disaster_recovery.md | 障害復旧手順 |
| docs/observability.md | 観測可能性 |

---

## トラブルシューティング

### よくあるエラーと解決策

| エラー | 原因 | 解決策 |
|--------|------|--------|
| `bad interpreter: No such file or directory` | 改行コード問題（CRLF） | `sed -i 's/\r$//' ファイル名.sh` |
| `session not found: mitsuhide` | セッション未起動 | `./start.sh` を実行 |
| `no server running on /tmp/tmux-*` | tmux未起動 | `tmux` を起動してから再実行 |
| ペインが応答しない | Claudeがハング | `Ctrl+C` で中断、再度指示 |
| `Permission denied` | 実行権限なし | `chmod +x *.sh` |

### スクリプト実行エラー

```bash
# 改行コード一括修正（Windowsで編集した場合）
sed -i 's/\r$//' *.sh

# 実行権限付与
chmod +x *.sh
```

### tmux セッション問題

```bash
# セッション一覧確認
tmux list-sessions

# 強制終了してやり直す
tmux kill-session -t mitsuhide
./start.sh
```

### Claude が応答しない

```bash
# 1. ペインに入って確認
tmux attach -t mitsuhide

# 2. 該当ペインで Ctrl+C

# 3. 再起動
tmux send-keys -t mitsuhide:0.{N} "claude --dangerously-skip-permissions" Enter

# 4. 役割再伝達
tmux send-keys -t mitsuhide:0.{N} "instructions/xxx.md を読め"
tmux send-keys -t mitsuhide:0.{N} Enter
```

---

## FAQ（よくある質問）

### Q: ペインが反応しない

**A:** 以下を順に試す:

1. `./health_check.sh` で生存確認
2. 該当ペインで `Ctrl+C` を送信
3. `tmux send-keys -t mitsuhide:0.{N} C-c` でリモートから中断
4. それでもダメなら `./stop.sh` → `./start.sh` で再起動

### Q: タスクが進まない

**A:** 確認ポイント:

1. **dashboard.md を確認** - 現在の進捗状況
2. **任務書を確認** - `cat queue/tasks/worker{N}.yaml`
3. **報告書を確認** - `ls queue/reports/`
4. **依存関係** - depends_on のタスクが完了しているか

```bash
# 状態確認
./status.sh

# 詳細ログ確認
tail -20 logs/$(date '+%Y-%m-%d').log
```

### Q: 通知が届かない

**A:** 確認ポイント:

1. `watch_notification.sh` が起動しているか
2. `status/notification.yaml` が更新されているか
3. ターミナルがベル音を出せるか（`echo -e '\a'` でテスト）

```bash
# 通知ファイル確認
cat status/notification.yaml

# 手動で監視スクリプト再起動
./watch_notification.sh
```

### Q: send-keys が届かない

**A:** **必ず2回に分けて送る！**

```bash
# 正しい方法（2回に分ける）
tmux send-keys -t mitsuhide:0.0 'メッセージ'
tmux send-keys -t mitsuhide:0.0 Enter

# 間違い（1回で送る）
tmux send-keys -t mitsuhide:0.0 'メッセージ' Enter  # ← 動かない
```

### Q: 足軽・目付の数を変えたい

**A:** `config/settings.yaml` を編集して再起動:

```yaml
workers: 4   # 足軽4名に変更
testers: 2   # 目付2名に変更
```

```bash
./stop.sh
./start.sh
```

### Q: 新しいプロジェクトで使いたい

**A:** `init_project.sh` を使用:

```bash
./init_project.sh /path/to/new-project "プロジェクト名"
cd /path/to/new-project/mitsuhide
# context/project.md を編集してプロジェクト情報を記入
./launch.sh
```
