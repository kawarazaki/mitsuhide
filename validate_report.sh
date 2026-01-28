#!/bin/bash
# 光秀軍団 報告書検証スクリプト
# 報告書の必須項目・形式を自動検証

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# === 終了コード定義 ===
EXIT_OK=0
EXIT_MISSING_FIELD=1
EXIT_FORMAT_ERROR=2

# === 検証結果 ===
ERRORS=()
WARNINGS=()

# === ユーティリティ関数 ===

add_error() {
  ERRORS+=("$1")
}

add_warning() {
  WARNINGS+=("$1")
}

# === 必須項目チェック ===

check_required_fields() {
  local file=$1
  local content
  content=$(cat "$file")

  # task_id チェック
  if ! echo "$content" | grep -qE "(task_id:|任務ID:|Task ID:|\*\*任務ID\*\*:|\*\*task_id\*\*:)"; then
    add_error "必須項目 'task_id' が見つかりませぬ"
  fi

  # status チェック
  if ! echo "$content" | grep -qE "(status:|状態:|Status:|\*\*状態\*\*:|\*\*status\*\*:)"; then
    add_error "必須項目 'status' が見つかりませぬ"
  else
    # status値の検証
    local status_value
    status_value=$(echo "$content" | grep -oE "(status|状態)[：:][ ]*(done|failed|blocked|完了|失敗)" | head -1)
    if [ -z "$status_value" ]; then
      add_warning "status値が標準値(done/failed/blocked)以外の可能性あり"
    fi
  fi

  # timestamp チェック
  if ! echo "$content" | grep -qE "(timestamp:|時刻:|Timestamp:|\*\*時刻\*\*:|\*\*timestamp\*\*:)"; then
    add_error "必須項目 'timestamp' が見つかりませぬ"
  fi

  # 結果概要/summary チェック
  if ! echo "$content" | grep -qiE "(結果概要|summary|## 結果|result:|成果物|修正内容|実装機能)"; then
    add_error "必須項目 '結果概要/summary' が見つかりませぬ"
  fi
}

# === 形式検証 ===

check_format() {
  local file=$1
  local ext="${file##*.}"
  local content
  content=$(cat "$file")

  # ファイル拡張子チェック
  if [[ "$ext" != "md" && "$ext" != "yaml" && "$ext" != "yml" ]]; then
    add_warning "非標準の拡張子: .$ext (推奨: .md または .yaml)"
  fi

  # タイムスタンプ形式チェック（ISO 8601）
  local timestamp_lines
  timestamp_lines=$(echo "$content" | grep -E "(timestamp|時刻)[：:]" || true)

  if [ -n "$timestamp_lines" ]; then
    # ISO 8601形式: YYYY-MM-DDTHH:MM:SS+09:00 または YYYY-MM-DDTHH:MM:SS
    if ! echo "$timestamp_lines" | grep -qE "[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}"; then
      add_error "タイムスタンプ形式が不正（ISO 8601形式: YYYY-MM-DDTHH:MM:SS+09:00 を使用せよ）"
    fi
  fi

  # YAML構文チェック（.yaml/.ymlファイルの場合）
  if [[ "$ext" == "yaml" || "$ext" == "yml" ]]; then
    # 基本的なYAML構文チェック
    # インデント不整合の簡易チェック
    if echo "$content" | grep -qE "^[[:space:]]*[^#[:space:]].*:[^[:space:]]" | grep -v "http"; then
      add_warning "YAML構文: コロン後にスペースがない可能性あり"
    fi

    # 閉じ括弧チェック
    local open_brackets close_brackets
    open_brackets=$(echo "$content" | grep -o '\[' | wc -l)
    close_brackets=$(echo "$content" | grep -o '\]' | wc -l)
    if [ "$open_brackets" -ne "$close_brackets" ]; then
      add_error "YAML構文: 括弧 [] の数が一致せぬ（開: $open_brackets, 閉: $close_brackets）"
    fi
  fi

  # Markdown構文チェック（.mdファイルの場合）
  if [[ "$ext" == "md" ]]; then
    # 見出しの存在確認
    if ! echo "$content" | grep -qE "^#"; then
      add_warning "Markdown: 見出し(#)が見つかりませぬ"
    fi

    # コードブロックの対応チェック
    local code_fence_count
    code_fence_count=$(echo "$content" | grep -c '```' || true)
    if [ $((code_fence_count % 2)) -ne 0 ]; then
      add_error "Markdown構文: コードブロック(\`\`\`)が閉じられておらぬ"
    fi

    # テーブル構文の簡易チェック
    if echo "$content" | grep -qE "^\|.*\|$"; then
      if ! echo "$content" | grep -qE "^\|[-:| ]+\|$"; then
        add_warning "Markdown: テーブルのヘッダー区切り行が見つかりませぬ"
      fi
    fi
  fi

  # 空ファイルチェック
  if [ ! -s "$file" ]; then
    add_error "ファイルが空でござる"
  fi

  # ファイルサイズチェック（極端に小さい場合）
  local file_size
  file_size=$(wc -c < "$file")
  if [ "$file_size" -lt 50 ]; then
    add_warning "ファイルサイズが極端に小さい（${file_size}bytes）"
  fi
}

# === worker_id チェック（任意だが推奨） ===

check_worker_id() {
  local file=$1
  local content
  content=$(cat "$file")

  if ! echo "$content" | grep -qE "(worker_id:|担当:|報告者:)"; then
    add_warning "推奨項目 'worker_id/担当' が見つかりませぬ"
  fi
}

# === メイン処理 ===

usage() {
  echo "使用方法: $0 <報告書ファイル>"
  echo ""
  echo "例:"
  echo "  $0 queue/reports/task_001_report.md"
  echo "  $0 queue/reports/worker1_report.yaml"
  echo ""
  echo "終了コード:"
  echo "  0: 検証OK"
  echo "  1: 必須項目不足"
  echo "  2: 形式エラー"
  exit 1
}

# 引数チェック
if [ $# -lt 1 ]; then
  usage
fi

TARGET_FILE="$1"

# ファイル存在チェック
if [ ! -f "$TARGET_FILE" ]; then
  echo "【誤】ファイルが存在せぬ: $TARGET_FILE"
  exit 2
fi

echo ""
echo "╔════════════════════════════════════════════════════════════╗"
echo "║     📋 光秀軍団 報告書検証 📋                              ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""
echo "【検】対象ファイル: $TARGET_FILE"
echo ""

# 各検証実行
check_required_fields "$TARGET_FILE"
check_format "$TARGET_FILE"
check_worker_id "$TARGET_FILE"

# 結果表示
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# エラーがある場合
if [ ${#ERRORS[@]} -gt 0 ]; then
  echo "【凶】${#ERRORS[@]}件のエラーを検知！"
  echo ""
  for error in "${ERRORS[@]}"; do
    echo "  ❌ $error"
  done
  echo ""
fi

# 警告がある場合
if [ ${#WARNINGS[@]} -gt 0 ]; then
  echo "【注】${#WARNINGS[@]}件の警告を検知"
  echo ""
  for warning in "${WARNINGS[@]}"; do
    echo "  ⚠️  $warning"
  done
  echo ""
fi

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 終了コード決定
if [ ${#ERRORS[@]} -gt 0 ]; then
  # エラーの種類で終了コードを決定
  for error in "${ERRORS[@]}"; do
    if echo "$error" | grep -qE "(形式|構文|YAML|Markdown)"; then
      echo ""
      echo "【却】形式エラーにより検証失敗"
      exit $EXIT_FORMAT_ERROR
    fi
  done
  echo ""
  echo "【却】必須項目不足により検証失敗"
  exit $EXIT_MISSING_FIELD
fi

if [ ${#WARNINGS[@]} -gt 0 ]; then
  echo ""
  echo "【可】検証通過（警告あり）"
  exit $EXIT_OK
fi

echo ""
echo "【吉】検証通過！天晴れな報告書でござる！"
exit $EXIT_OK
