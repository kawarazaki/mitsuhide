# 報告書テンプレート（足軽・目付共通）

コピーして `queue/reports/` に報告書を作成せよ。

---

## 必須項目

```yaml
worker_id: ""        # 例: ashigaru1, metsuke2
task_id: ""          # 例: task_001, task_P1_1
timestamp: ""        # 例: 2026-01-28T12:30:00+09:00
status: ""           # done / failed / blocked
```

---

## 報告書構成

### 基本情報（全報告書共通）

```markdown
# {task_id} 報告書: {タスク概要}

## 報告者
- worker_id: {ashigaru1 など}
- task_id: {task_001 など}
- timestamp: {YYYY-MM-DDTHH:MM:SS+09:00}
- status: {done / failed / blocked}

---

## 結果概要
{一行で結果を記す}
```

### 足軽用: 変更・作成ファイル

```markdown
## 修正内容
{何をどう修正したか}

## files_modified
- /path/to/file1.js
- /path/to/file2.ts

## files_created
- /path/to/new_file.js
```

### 目付用: テスト結果

```markdown
## テスト結果
| 項目 | 値 |
|------|-----|
| Total | 10 |
| Passed | 9 |
| Failed | 1 |

## 発見した不具合
| 重要度 | 場所 | 説明 |
|--------|------|------|
| high | file.js:25 | 問題の説明 |
```

---

## 失敗時の追加項目

```markdown
## エラー情報
- message: {エラー内容}
- error_type: {temporary / permanent}
- retry_count: {再試行回数}
- recoverable: {true / false}
- next_action: {再試行予定 / 殿の判断を仰ぐ}
```

---

## ブロック時の追加項目

```markdown
## ブロック情報
- reason: {ブロック理由}
- needs: {解決に必要なもの}
```

---

## 備考

任意で追加情報を記載せよ。

```markdown
## 備考
{補足情報、気づいた点など}
```
