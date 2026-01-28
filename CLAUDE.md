# 🏯 光秀軍団 - 5層マルチエージェント統率システム

## 概要
明智光秀の名を冠した5層構造のマルチエージェント軍団。
Claude Code + tmux で12名の武将を並列指揮する。

## 階層構造（陣形）

```
┌─────────────────────────────────────┐
│           総大将（Director）        │  ← 全軍統括・戦略決定
│              (0.0)                  │
├─────────────────────────────────────┤
│            軍師（Manager）          │  ← 作戦立案・兵站管理
│              (0.1)                  │
├─────────────────────────────────────┤
│           侍大将（Lead）            │  ← 戦術指揮・任務分解
│              (0.2)                  │     dashboard.md更新責任者
├──────────┬──────────┬──────────┬────┴─────┐
│ 足軽壱号 │ 足軽弐号 │ 足軽参号 │ 足軽四号 │  ← 実働部隊
│  (0.3)   │  (0.4)   │  (0.5)   │  (0.6)   │
├──────────┼──────────┼──────────┼──────────┤
│ 足軽五号 │ 足軽六号 │ 目付壱号 │ 目付弐号 │  ← 実働/検分
│  (0.7)   │  (0.8)   │  (0.9)   │  (0.10)  │
├──────────┴──────────┴──────────┼──────────┤
│                                │ 目付参号 │
│                                │  (0.11)  │
└────────────────────────────────┴──────────┘
```

## ファイル構成

```
mitsuhide/
├── start.sh                      # 出陣スクリプト
├── stop.sh                       # 撤退スクリプト（安全停止）
├── status.sh                     # 状態確認スクリプト
├── health_check.sh               # 健康診断スクリプト
├── rotate_logs.sh                # ログローテーション
├── init_project.sh               # 新プロジェクト初期化
├── launch.sh                     # Windows Terminal起動
├── watch_notification.sh         # 通知監視スクリプト
├── QUICKREF.md                   # クイックリファレンス
├── CLAUDE.md                     # この書
├── dashboard.md                  # 戦況報告（侍大将が更新）
├── instructions/                 # 各武将の指示書
│   ├── director.md
│   ├── manager.md
│   ├── lead.md
│   ├── worker.md
│   └── tester.md
├── queue/                        # 通信用YAML
│   ├── director_to_manager.yaml
│   ├── manager_to_lead.yaml
│   ├── tasks/worker{1-6}.yaml
│   ├── tasks/tester{1-3}.yaml
│   └── reports/
├── config/
│   └── settings.yaml             # 設定ファイル
├── context/
│   └── project.md                # プロジェクト固有情報
├── templates/                    # テンプレート
│   ├── research.md               # 調査指令
│   ├── implement.md              # 実装指令
│   ├── review.md                 # レビュー指令
│   ├── bugfix.md                 # バグ修正指令
│   ├── prd.md                    # 要求仕様書
│   ├── design.md                 # 設計書
│   └── report.md                 # 報告書（足軽・目付共通）
├── docs/                         # ドキュメント
│   ├── ssot.md                   # 状態管理の真実の源泉定義
│   ├── schemas.md                # YAMLスキーマ定義
│   ├── logging.md                # ログ運用フロー
│   ├── observability.md          # 観測可能性
│   ├── error_handling.md         # エラー分類と対応
│   └── disaster_recovery.md      # 障害復旧手順
├── logs/                         # 実行ログ
├── status/
│   └── notification.yaml         # 殿への通知
└── output/                       # 成果物
```

## クイックスタート（5分で始める光秀軍団）

### Step 1: 出陣！

```bash
cd /path/to/mitsuhide
./launch.sh
```

### Step 2: 通知監視（別ターミナルで）

```bash
./watch_notification.sh
```

### Step 3: 最初の指令を送る

```bash
# 総大将に指令（必ず2回に分けて送る！）
tmux send-keys -t mitsuhide:0.0 '○○について調査せよ'
tmux send-keys -t mitsuhide:0.0 Enter
```

### Step 4: 結果を確認

```bash
./status.sh        # 状態確認
cat dashboard.md   # ダッシュボード
```

**これで光秀軍団が動き出す！** 詳細は以下を参照。

---

## 使い方（詳細）

### 1. 起動
```bash
cd /path/to/mitsuhide
./launch.sh
```

### 2. 通知監視（別ターミナルで）
```bash
./watch_notification.sh
```

### 3. 指令を送る（Cursorなどから）
```bash
tmux send-keys -t mitsuhide:0.0 '調査対象について調べよ'
tmux send-keys -t mitsuhide:0.0 Enter
```

## 伝令（通信）ルール

### 下知の流れ（上→下）
```
総大将 → 軍師:   queue/director_to_manager.yaml + send-keys
軍師 → 侍大将:   queue/manager_to_lead.yaml + send-keys
侍大将 → 足軽:   queue/tasks/worker{N}.yaml + send-keys
侍大将 → 目付:   queue/tasks/tester{N}.yaml + send-keys
```

### 報告の流れ（下→上）
```
足軽/目付 → 侍大将: queue/reports/ に記す + send-keys
侍大将 → 殿:        status/notification.yaml を更新
```

## 設定ファイル（config/settings.yaml）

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

## 指令テンプレート

`templates/` に用意されたテンプレートを使用可能:

### 指令系（殿が総大将に送る）
| ファイル | 用途 | 説明 |
|----------|------|------|
| **research.md** | 調査指令 | 技術調査、競合分析、情報収集 |
| **implement.md** | 実装指令 | 新機能開発、コード実装 |
| **review.md** | レビュー指令 | コードレビュー、品質検査 |
| **bugfix.md** | バグ修正指令 | 不具合修正、デバッグ |

### 文書系（設計・仕様）
| ファイル | 用途 | 説明 |
|----------|------|------|
| **prd.md** | 要求仕様書 | 機能要件・非機能要件の定義 |
| **design.md** | 設計書 | アーキテクチャ・API・DB設計 |

### 報告系（足軽・目付が使用）
| ファイル | 用途 | 説明 |
|----------|------|------|
| **report.md** | 報告書 | 任務完了報告（足軽・目付共通） |

## エラー時の再試行

足軽が失敗した場合、侍大将が最大2回まで再試行を指示。
3回失敗した場合は殿に判断を仰ぐ。

## ログ機能

`logs/YYYY-MM-DD.log` に実行履歴が記録される。

## プロジェクト固有設定

他プロジェクトにコピーする際は `context/project.md` を編集:

```markdown
# プロジェクトコンテキスト
## 概要
このプロジェクトは...
## 技術スタック
- Next.js
- TypeScript
...
```

## tmux send-keys の掟

**必ず2回に分けて送れ**（1回では伝令が届かぬ）

```bash
tmux send-keys -t mitsuhide:0.X 'メッセージ'
tmux send-keys -t mitsuhide:0.X Enter
```

## 言葉遣い

- 「はっ！承知つかまつった」 - 了解
- 「出陣いたす」 - 作業開始
- 「任務完了でござる」 - タスク完了
- 「天晴れである」 - 称賛
- 「切腹ものである」 - 重大な違反
