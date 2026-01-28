# 観測可能性（Observability）

## 概要

光秀軍団の状態を可視化し、問題の早期発見と対応を可能にする。

---

## 状態確認コマンド集

### 1. 全体状況の確認

```bash
# ダッシュボード確認
cat dashboard.md

# 最新通知確認
cat status/notification.yaml
```

### 2. 指令・任務の状態

```bash
# 総大将→軍師の指令
cat queue/director_to_manager.yaml

# 軍師→侍大将の作戦
cat queue/manager_to_lead.yaml

# 全足軽の任務状態
for i in 1 2 3 4 5 6; do
  echo "=== 足軽${i}号 ==="
  cat queue/tasks/worker${i}.yaml
done

# 全目付の任務状態
for i in 1 2 3; do
  echo "=== 目付${i}号 ==="
  cat queue/tasks/tester${i}.yaml
done
```

### 3. 報告書の確認

```bash
# 全報告書を一覧
ls -la queue/reports/

# 未読の報告（idle以外）
grep -l "status: done\|status: failed\|status: blocked" queue/reports/*.yaml
```

### 4. ログの確認

```bash
# 今日のログ
cat logs/$(date '+%Y-%m-%d').log

# 直近のエラー
grep "\[ERROR\]" logs/$(date '+%Y-%m-%d').log

# リアルタイム監視
tail -f logs/$(date '+%Y-%m-%d').log
```

---

## 状態可視化スクリプト

### status.sh（新規作成推奨）

```bash
#!/bin/bash
# 光秀軍団 状態確認スクリプト

echo "╔════════════════════════════════════════════════════════════╗"
echo "║     🏯 光秀軍団 状態報告 🏯                                ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

# 最新通知
echo "【最新通知】"
grep -E "^(type|summary):" status/notification.yaml
echo ""

# 進行中タスク数
echo "【進行中の任務】"
pending=$(grep -l "status: assigned\|status: in_progress" queue/tasks/*.yaml 2>/dev/null | wc -l)
echo "  割当済み/進行中: ${pending}件"
echo ""

# 完了報告数
echo "【本日の完了】"
done=$(grep -l "status: done" queue/reports/*.yaml 2>/dev/null | wc -l)
failed=$(grep -l "status: failed" queue/reports/*.yaml 2>/dev/null | wc -l)
blocked=$(grep -l "status: blocked" queue/reports/*.yaml 2>/dev/null | wc -l)
echo "  完了: ${done}件 / 失敗: ${failed}件 / ブロック: ${blocked}件"
echo ""

# 直近ログ
echo "【直近のログ（5件）】"
tail -5 logs/$(date '+%Y-%m-%d').log 2>/dev/null || echo "  ログなし"
```

---

## 依存関係の可視化

### タスク依存グラフ

```
cmd_001（総大将の指令）
    │
    ├── task_001（実装）
    │       ├── subtask_001（足軽壱号）
    │       └── subtask_002（足軽弐号）
    │
    └── task_002（テスト）← depends_on: task_001
            └── test_001（目付壱号）
```

### 依存関係の確認

```bash
# depends_on を持つタスクを検索
grep -r "depends_on:" queue/
```

---

## アラート基準

以下の状態を検知したら殿に通知：

| 状態 | 検知方法 | 対応 |
|------|----------|------|
| 3回失敗 | `retry_count >= 2` | notification.yaml 更新 |
| 長時間停滞 | 30分以上 in_progress | dashboard.md に記載 |
| 全足軽ブロック | 全員 blocked | 緊急通知 |

---

## メトリクス（将来拡張）

収集を推奨するメトリクス：

- タスク完了率（done / total）
- 平均完了時間
- 再試行率
- エラー種別の分布
