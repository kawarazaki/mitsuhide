# YAMLスキーマ定義

## タイムスタンプ形式

全ファイル共通: **ISO 8601形式（JST）**
```
YYYY-MM-DDTHH:MM:SS+09:00
例: 2026-01-28T15:30:00+09:00
```

設定: `config/settings.yaml` の `timezone: Asia/Tokyo`

---

## 共通定義

### priority の値（全ファイル共通）

| 値 | 意味 | 使用場面 |
|----|------|----------|
| `critical` | 致命的 | システム停止レベル、即時対応必須 |
| `P0` | 最優先 | 致命的・即時対応（criticalと同等） |
| `P1` | 重大 | 本日中対応 |
| `high` | 高 | 優先的に対応 |
| `medium` | 中 | 通常対応 |
| `low` | 低 | 余裕があれば対応 |

### status の値（指令・タスク共通）

| 値 | 意味 | 使用場面 |
|----|------|----------|
| `pending` | 未着手 | 初期状態 |
| `assigned` | 割当済 | 担当者に割り当てられた |
| `in_progress` | 進行中 | 作業中 |
| `processing` | 処理中 | pending の別表現 |
| `done` | 完了 | 正常完了 |
| `completed` | 完了 | done の別表現 |
| `superseded` | 統合済 | 他の指令に統合された |
| `failed` | 失敗 | エラー終了 |
| `blocked` | ブロック | 外部要因で停止 |

---

## status/notification.yaml

殿への通知ファイル。侍大将のみが更新する。

```yaml
# 必須フィールド
timestamp: "2026-01-28T15:30:00+09:00"  # ISO 8601 (JST)
type: completed      # none / completed / blocked / question
task_id: cmd_001     # 対象タスクID
summary: "概要"      # 一行サマリ（50文字以内）

# 任意フィールド
details: |           # 詳細説明（複数行可）
  詳細内容
```

### type の値

| 値 | 意味 | 使用場面 |
|----|------|----------|
| `none` | 通知なし | 初期状態、待機中 |
| `completed` | 完了 | タスク正常完了時 |
| `blocked` | ブロック | 恒久的エラー、判断待ち |
| `question` | 質問 | 殿への確認事項あり |

---

## queue/director_to_manager.yaml

総大将→軍師への指令。

```yaml
queue:
  - id: cmd_001              # 一意のコマンドID
    timestamp: "2026-01-28T12:00:00+09:00"
    command: "指令内容"       # 指令の内容
    priority: high           # critical / P0 / P1 / high / medium / low
    status: pending          # pending / processing / done / completed / superseded
    notes: "備考"            # 任意

    # 任意フィールド
    details:                 # 詳細情報（複雑な指令用）
      mission: "詳細な任務内容"
      deadline: "期限"
```

---

## queue/manager_to_lead.yaml

軍師→侍大将への作戦。

```yaml
queue:
  - id: task_001             # タスクID
    parent_cmd: cmd_001      # 親コマンドID
    description: "タスク内容"
    priority: high           # critical / P0 / P1 / high / medium / low
    status: pending          # pending / assigned / in_progress / done
    type: implement          # implement / test / research / review / verification / integration_test / synthesis
    depends_on: null         # 依存タスクID（単一または配列）

    # 任意フィールド
    assigned_to: worker1     # 割当先（worker1-6 / tester1-3 / lead）
    pane: "0.3"              # 割当先ペイン番号
    report_to: "path/to/report.md"  # 報告先ファイル

# メタデータ（任意）
metadata:
  created_by: manager
  created_at: "2026-01-28T12:00:00+09:00"
  parent_command: cmd_001
  total_tasks: 10
  strategy: "作戦概要"
```

### type の値

| 値 | 意味 | 使用場面 |
|----|------|----------|
| `implement` | 実装 | コード作成・修正 |
| `test` | テスト | テストコード作成 |
| `research` | 調査 | 情報収集・分析 |
| `review` | レビュー | コードレビュー |
| `verification` | 検証 | 完了タスクの動作確認 |
| `integration_test` | 統合テスト | 複数タスクの整合性確認 |
| `synthesis` | 統合 | 複数成果物の統合・まとめ |

---

## queue/tasks/worker{N}.yaml

侍大将→足軽への任務。

```yaml
task:
  task_id: subtask_001       # サブタスクID
  parent_task: task_001      # 親タスクID（または parent_cmd）
  parent_cmd: cmd_001        # 親コマンドID（parent_taskの代替）
  description: "任務内容"
  target_path: "/path/to/file"  # 対象ファイル（任意）
  status: assigned           # null / assigned / in_progress / done / failed
  timestamp: "2026-01-28T12:00:00+09:00"
  retry_count: 0             # 再試行回数

  # 任意フィールド
  priority: high             # critical / P0 / P1 / high / medium / low
  report_to: "path/to/report.md"  # 報告先ファイル
```

---

## queue/tasks/tester{N}.yaml

侍大将→目付への検分任務。

```yaml
task:
  task_id: test_001
  parent_task: task_001      # 親タスクID（または parent_cmd）
  parent_cmd: cmd_001        # 親コマンドID（parent_taskの代替）
  type: test                 # test / verification / integration_test
  description: "検分内容"
  target_path: "/path/to/target"
  test_file: "/path/to/test"   # テストファイル（任意）
  status: assigned           # null / assigned / in_progress / done / failed

  # 任意フィールド
  priority: high             # critical / P0 / P1 / high / medium / low
  depends_on: [task_001]     # 依存タスクID（単一または配列）
  report_to: "path/to/report.md"  # 報告先ファイル
```

---

## queue/reports/worker{N}_report.yaml

足軽の報告書（`templates/report.yaml` 参照）。

```yaml
worker_id: ashigaru1         # ashigaru1-6
task_id: subtask_001
timestamp: "2026-01-28T12:30:00+09:00"
status: done                 # done / failed / blocked / idle

result:
  summary: "結果概要"
  files_modified: []
  files_created: []
  notes: ""

# 失敗時のみ
error:
  message: ""
  error_type: temporary      # temporary / permanent
  retry_count: 0
  recoverable: true
  next_action: ""

# ブロック時のみ
blocked_by:
  reason: ""
  needs: ""
```

### status の値（報告書）

| 値 | 意味 | 使用場面 |
|----|------|----------|
| `idle` | 待機中 | 初期状態、任務なし |
| `done` | 完了 | 任務正常完了 |
| `failed` | 失敗 | エラー終了（再試行可能な場合あり） |
| `blocked` | ブロック | 外部要因で進行不可 |

---

## queue/reports/tester{N}_report.yaml

目付の報告書。

```yaml
tester_id: metsuke1          # metsuke1-3（※旧: worker_id）
task_id: test_001
timestamp: "2026-01-28T13:00:00+09:00"
status: done                 # done / failed / blocked / idle

result:
  summary: "検分結果"
  test_results:
    total: 5
    passed: 5
    failed: 0
  files_created: []
  bugs_found: []             # 不具合リスト
  notes: ""
```

### bugs_found の構造

```yaml
bugs_found:
  - description: "不具合の説明"
    severity: high           # critical / high / medium / low
    location: "file.js:25"   # ファイル:行番号
```

### severity の値

| 値 | 意味 | 対応 |
|----|------|------|
| `critical` | 致命的 | 即時修正必須 |
| `high` | 重大 | 優先的に修正 |
| `medium` | 中程度 | 通常対応 |
| `low` | 軽微 | 余裕があれば対応 |

---

## JSON Schema（機械検証用）

### 概要

`validation/` ディレクトリにJSON Schema Draft-07形式のスキーマファイルを配置。
これにより機械的な構文検証が可能となる。

### スキーマファイル一覧

| ファイル | 対象 | 説明 |
|----------|------|------|
| `validation/command.schema.json` | `queue/director_to_manager.yaml` | 総大将→軍師への指令 |
| `validation/task.schema.json` | `queue/tasks/*.yaml` | 侍大将→足軽/目付への任務 |
| `validation/report.schema.json` | `queue/reports/*.yaml` | 足軽/目付の報告書 |

### 検証方法

#### Python（pyyaml + jsonschema）

```bash
# 依存パッケージ
pip install pyyaml jsonschema

# 検証スクリプト例
python3 << 'EOF'
import yaml
import json
from jsonschema import validate, ValidationError

# スキーマ読み込み
with open('validation/task.schema.json') as f:
    schema = json.load(f)

# 対象YAML読み込み
with open('queue/tasks/worker1.yaml') as f:
    data = yaml.safe_load(f)

# 検証
try:
    validate(instance=data, schema=schema)
    print("検証成功")
except ValidationError as e:
    print(f"検証失敗: {e.message}")
EOF
```

#### ajv（Node.js）

```bash
# インストール
npm install -g ajv-cli

# 検証（YAMLをJSONに変換して検証）
yq -o=json queue/tasks/worker1.yaml | ajv validate -s validation/task.schema.json
```

#### 一括検証スクリプト

```bash
#!/bin/bash
# validate_all.sh

echo "=== タスクファイル検証 ==="
for f in queue/tasks/*.yaml; do
  python3 -c "
import yaml, json
from jsonschema import validate
schema = json.load(open('validation/task.schema.json'))
data = yaml.safe_load(open('$f'))
validate(instance=data, schema=schema)
print('OK: $f')
" 2>&1 || echo "NG: $f"
done

echo "=== 報告書ファイル検証 ==="
for f in queue/reports/*.yaml; do
  python3 -c "
import yaml, json
from jsonschema import validate
schema = json.load(open('validation/report.schema.json'))
data = yaml.safe_load(open('$f'))
validate(instance=data, schema=schema)
print('OK: $f')
" 2>&1 || echo "NG: $f"
done
```

### スキーマの拡張

新しいフィールドを追加する場合:

1. 対象の `.schema.json` を編集
2. `additionalProperties: true` により未定義フィールドは許容される
3. 本ドキュメント（schemas.md）も同時に更新すること

---

## 変更履歴

| 日付 | 変更内容 |
|------|----------|
| 2026-01-28 | JSON Schema導入（validation/ディレクトリ、3スキーマファイル） |
| 2026-01-28 | priority に `critical`, `P0`, `P1` を追加 |
| 2026-01-28 | status に `superseded`, `completed`, `idle` を追加 |
| 2026-01-28 | type に `verification`, `integration_test`, `synthesis` を追加 |
| 2026-01-28 | 各スキーマに任意フィールド追加（assigned_to, pane, report_to, depends_on等） |
| 2026-01-28 | tester報告書の `worker_id` を `tester_id` に変更推奨 |
