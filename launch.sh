#!/bin/bash
# 光秀軍団 マルチプラットフォーム起動スクリプト
# WSL / Mac / Linux 対応

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo ""
echo "╔════════════════════════════════════════════════════════════╗"
echo "║     🏯 光秀軍団 出陣準備 🏯                                ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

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
echo "【検】環境検出: $OS_TYPE"

# === start.shを実行してtmuxセッション作成 ===
echo "【戦】tmuxセッション構築中..."
./start.sh

if [ $? -ne 0 ]; then
    echo "【誤】start.sh の実行に失敗！"
    exit 1
fi

# === 環境別ターミナル起動 ===
launch_terminal() {
    case "$OS_TYPE" in
        wsl)
            launch_wsl
            ;;
        mac)
            launch_mac
            ;;
        linux)
            launch_linux
            ;;
        *)
            launch_fallback
            ;;
    esac
}

# --- WSL (Windows Terminal) ---
launch_wsl() {
    echo "【戦】Windows Terminal で起動中..."

    if command -v wt.exe &> /dev/null; then
        wt.exe -w new --maximized wsl.exe tmux attach -t mitsuhide
        echo "【成】Windows Terminal で mitsuhide を起動しました"
    elif command -v cmd.exe &> /dev/null; then
        # Windows Terminal がない場合は cmd.exe 経由
        echo "【報】Windows Terminal が見つからぬ。cmd.exe で代替..."
        cmd.exe /c start wsl.exe tmux attach -t mitsuhide
        echo "【成】cmd.exe 経由で mitsuhide を起動しました"
    else
        echo "【誤】WSL環境だがターミナル起動手段が見つからぬ！"
        echo "      手動で実行: tmux attach -t mitsuhide"
        exit 1
    fi
}

# --- Mac (Terminal.app / iTerm2) ---
launch_mac() {
    echo "【戦】Mac ターミナルで起動中..."

    if [ -d "/Applications/iTerm.app" ]; then
        # iTerm2 優先
        osascript -e 'tell application "iTerm"
            create window with default profile
            tell current session of current window
                write text "cd '"$SCRIPT_DIR"' && tmux attach -t mitsuhide"
            end tell
        end tell'
        echo "【成】iTerm2 で mitsuhide を起動しました"
    elif [ -d "/Applications/Utilities/Terminal.app" ]; then
        # 標準Terminal.app
        osascript -e 'tell application "Terminal"
            do script "cd '"$SCRIPT_DIR"' && tmux attach -t mitsuhide"
            activate
        end tell'
        echo "【成】Terminal.app で mitsuhide を起動しました"
    else
        launch_fallback
    fi
}

# --- Linux (gnome-terminal / konsole / xterm) ---
launch_linux() {
    echo "【戦】Linux ターミナルで起動中..."

    if command -v gnome-terminal &> /dev/null; then
        gnome-terminal --maximize -- tmux attach -t mitsuhide &
        echo "【成】gnome-terminal で mitsuhide を起動しました"
    elif command -v konsole &> /dev/null; then
        konsole --fullscreen -e tmux attach -t mitsuhide &
        echo "【成】konsole で mitsuhide を起動しました"
    elif command -v xfce4-terminal &> /dev/null; then
        xfce4-terminal --maximize -e "tmux attach -t mitsuhide" &
        echo "【成】xfce4-terminal で mitsuhide を起動しました"
    elif command -v xterm &> /dev/null; then
        xterm -maximized -e "tmux attach -t mitsuhide" &
        echo "【成】xterm で mitsuhide を起動しました"
    else
        launch_fallback
    fi
}

# --- フォールバック ---
launch_fallback() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════╗"
    echo "║     ⚠️  自動起動に対応したターミナルが見つからぬ ⚠️       ║"
    echo "╚════════════════════════════════════════════════════════════╝"
    echo ""
    echo "  tmuxセッションは作成済みでござる。"
    echo "  以下のコマンドで手動接続されたし:"
    echo ""
    echo "    tmux attach -t mitsuhide"
    echo ""
    echo "  終了時: tmux kill-session -t mitsuhide"
    echo ""
}

# === メイン処理 ===
launch_terminal

echo ""
echo "  「天下布武！勝利を掴め！」"
echo ""
