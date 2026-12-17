#!/usr/bin/env bash
# ============================================================================
#  plasma-theme-backup installer
#  快照: 2026-12-14  /  Plasma 6.8.4 (Wayland)
#
#  这个脚本把备份包里的主题、图标、光标、字体、壁纸、SDDM 登录主题、
#  GRUB 主题、GTK/xsettingsd 配置、zsh / oh-my-zsh 的主题和插件以及
#  fcitx5 主题恢复到当前用户和系统。
#
#  用法:
#    ./install.sh                 # 完整恢复
#    ./install.sh --dry-run       # 只打印将执行的操作
#    ./install.sh --no-sddm       # 不安装 SDDM 登录主题
#    ./install.sh --no-grub       # 不安装 GRUB 主题
#    ./install.sh --no-fonts      # 不复制 SimSun 字体文件（系统已有字体时）
#    ./install.sh --no-zsh        # 不恢复 zsh / oh-my-zsh 配置
#    ./install.sh --no-fcitx      # 不恢复 fcitx5 主题
#    ./install.sh --no-restart    # 不重启 plasmashell
# ============================================================================
set -euo pipefail

HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)-$$"
BACKUP_ROOT="${XDG_STATE_HOME:-$HOME/.local/state}/plasma-theme-backup/$STAMP"
SYSTEM_BACKUP_ROOT="/var/backups/plasma-theme-backup/$STAMP"

# ---- 快照中正在使用的主题 ---------------------------------------------------
SCHEME_NAME="YabaiLightly"                 # 配色方案文件名 [General] ColorScheme
PLASMA_STYLE="WhiteSur-dark"               # Plasma 样式
ICON_THEME="Gruvbox-Plus-Light"            # 图标主题（会一并安装 Dark 作为回退）
CURSOR_THEME="Bibata-Modern-Ice"           # 光标主题
CURSOR_SIZE="24"                           # KDE 光标大小
DECORATION_THEME="Breeze 微风"             # 窗口装饰（系统自带 Breeze）
WIDGET_STYLE="Breeze"                      # 应用程序风格 / 控件风格
FONT_MAIN="SimSun,11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1,,0,0"
FONT_SMALL="SimSun,9,-1,5,400,0,0,0,0,0,0,0,0,0,0,1,,0,0"
SDDM_THEME="Apple-Sequoia-v1.Plasma6"      # SDDM 登录主题
WALLPAPER_NAME="Kite"                      # 壁纸 / 壁纸包名
GRUB_THEME_NAME="catppuccin-mocha-grub-theme"
GRUB_THEME_DIR="/boot/grub/themes/$GRUB_THEME_NAME"
GRUB_THEME_PATH="$GRUB_THEME_DIR/theme.txt"
GRUB_GFXMODE_VALUE="1920x1080,auto"
GRUB_GFXPAYLOAD_VALUE="keep"
ZSH_THEME_NAME="nicoulaj"                  # oh-my-zsh 内置主题
ZSH_PLUGINS="git zsh-autosuggestions zsh-syntax-highlighting"
ZSH_CUSTOM_PLUGINS="zsh-autosuggestions zsh-syntax-highlighting"
OMZ_DIR="$HOME/.oh-my-zsh"
OMZ_REPO="https://github.com/ohmyzsh/ohmyzsh.git"
FCITX_THEME_NAME="OriDark"                 # fcitx5 默认主题（黑色）
FCITX_THEMES="OriDark OriLight OriTransparent"

DO_SDDM=1
DO_GRUB=1
DO_FONTS=1
DO_ZSH=1
DO_FCITX=1
DO_RESTART=1
DRY_RUN=0

# ---- 输出 -------------------------------------------------------------------
if [ -t 1 ]; then
    C_INFO=$'\033[1;34m'; C_OK=$'\033[1;32m'; C_WARN=$'\033[1;33m'
    C_ERR=$'\033[1;31m'; C_DIM=$'\033[2m'; C_RST=$'\033[0m'
else
    C_INFO=''; C_OK=''; C_WARN=''; C_ERR=''; C_DIM=''; C_RST=''
fi

info() { printf '%s==>%s %s\n' "$C_INFO" "$C_RST" "$*"; }
ok()   { printf '%s  ✓%s %s\n' "$C_OK" "$C_RST" "$*"; }
warn() { printf '%s  ! %s%s\n' "$C_WARN" "$*" "$C_RST" >&2; }
die()  { printf '%s错误:%s %s\n' "$C_ERR" "$C_RST" "$*" >&2; exit 1; }

usage() {
    cat <<'EOF'
用法: ./install.sh [选项]

选项:
  --dry-run      只打印操作，不修改系统
  --no-sddm      不安装 SDDM 登录主题
  --no-grub      不安装 GRUB 主题
  --no-fonts     不复制 SimSun 字体文件（仍会恢复字体配置）
  --no-zsh       不恢复 zsh / oh-my-zsh 配置
  --no-fcitx     不恢复 fcitx5 主题
  --no-restart   不重启 plasmashell
  -h, --help     显示此帮助
EOF
    exit 0
}

run() {
    if [ "$DRY_RUN" -eq 1 ]; then
        printf '%s[dry-run]%s' "$C_DIM" "$C_RST"
        printf ' %q' "$@"
        printf '\n'
    else
        "$@"
    fi
}

run_soft() {
    if [ "$DRY_RUN" -eq 1 ]; then
        run "$@"
        return 0
    fi
    if ! "$@"; then
        warn "命令失败（已跳过）: $*"
        return 1
    fi
    return 0
}

while [ $# -gt 0 ]; do
    case "$1" in
        --no-sddm)    DO_SDDM=0 ;;
        --no-grub)    DO_GRUB=0 ;;
        --no-fonts)   DO_FONTS=0 ;;
        --no-zsh)     DO_ZSH=0 ;;
        --no-fcitx)   DO_FCITX=0 ;;
        --no-restart) DO_RESTART=0 ;;
        --dry-run)    DRY_RUN=1 ;;
        -h|--help)    usage ;;
        *)            die "未知参数: $1（用 --help 查看用法）" ;;
    esac
    shift
done

# ============================================================================
#  环境检查
# ============================================================================
check_environment() {
    [ "$(id -u)" -ne 0 ] || die "请不要用 root / sudo 直接运行；脚本会在需要时自行调用 sudo。"

    if ! command -v plasmashell >/dev/null 2>&1; then
        warn "未找到 plasmashell：文件仍会安装，但无法实时应用主题。"
    else
        local ver
        ver="$(plasmashell --version 2>/dev/null | awk '{print $2}' || true)"
        case "$ver" in
            6.*) ok "检测到 Plasma $ver" ;;
            "")  warn "无法读取 Plasma 版本。" ;;
            *)   warn "此备份来自 Plasma 6.8.4，当前版本为 $ver，主题可能不完全兼容。" ;;
        esac
    fi

    if ! command -v kwriteconfig6 >/dev/null 2>&1; then
        warn "未找到 kwriteconfig6（plasma-workspace 提供的工具），KDE 配置项将不会被写入。"
    fi

    if [ "$DO_ZSH" -eq 1 ] && ! command -v zsh >/dev/null 2>&1; then
        warn "未找到 zsh：将跳过 oh-my-zsh 与 .zshrc 恢复（可先 sudo pacman -S zsh）。"
    fi

    if [ "$DO_FCITX" -eq 1 ] && ! command -v fcitx5 >/dev/null 2>&1; then
        warn "未找到 fcitx5：主题与配置仍会复制，安装 fcitx5 后即可使用。"
    fi

    if [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ] && pgrep -x plasmashell >/dev/null 2>&1; then
        HAVE_SESSION=1
    else
        HAVE_SESSION=0
        warn "当前不是运行中的 Plasma 桌面会话；主题文件会安装，但不会实时应用。请登录 Plasma 后重新运行本脚本。"
    fi
}

need() { [ -e "$1" ] || die "备份包不完整，缺少: $1"; }

validate_bundle() {
    need "$HERE/assets/plasma/desktoptheme/$PLASMA_STYLE"
    need "$HERE/assets/icons/$ICON_THEME"
    need "$HERE/assets/icons/Gruvbox-Plus-Dark"
    need "$HERE/assets/cursors/$CURSOR_THEME"
    need "$HERE/assets/gtk-themes/gtk-dark-keyitdev"
    need "$HERE/assets/color-schemes/$SCHEME_NAME.colors"
    need "$HERE/assets/wallpapers/$WALLPAPER_NAME"
    need "$HERE/config/gtk-3.0/settings.ini"
    need "$HERE/config/gtk-3.0/gtk.css"
    need "$HERE/config/gtk-3.0/colors.css"
    need "$HERE/config/gtk-4.0/settings.ini"
    need "$HERE/config/xsettingsd/xsettingsd.conf"
    need "$HERE/config/fontconfig/fonts.conf"
    [ "$DO_FONTS" -eq 0 ] || need "$HERE/assets/fonts/windows-zh-cn/simsun.ttc"
    [ "$DO_FONTS" -eq 0 ] || need "$HERE/assets/fonts/windows-zh-cn/simsunb.ttf"
    [ "$DO_SDDM" -eq 0 ]  || need "$HERE/sddm/themes/$SDDM_THEME"
    [ "$DO_GRUB" -eq 0 ]  || need "$HERE/grub/themes/$GRUB_THEME_NAME/theme.txt"
    if [ "$DO_ZSH" -eq 1 ]; then
        need "$HERE/config/zsh/.zshrc"
        local plugin
        for plugin in $ZSH_CUSTOM_PLUGINS; do
            need "$HERE/assets/zsh/plugins/$plugin"
        done
    fi
    if [ "$DO_FCITX" -eq 1 ]; then
        need "$HERE/config/fcitx5/conf/classicui.conf"
        local ftheme
        for ftheme in $FCITX_THEMES; do
            need "$HERE/assets/fcitx5/themes/$ftheme"
        done
    fi
}

# ============================================================================
#  备份辅助
# ============================================================================
backup_file() {
    local src="$1" rel dest
    [ -e "$src" ] || return 0
    rel="${src#"$HOME"/}"
    dest="$BACKUP_ROOT/home/$rel"
    run mkdir -p "$(dirname "$dest")"
    run cp -a "$src" "$dest"
}

backup_move() {
    local src="$1" rel dest
    [ -e "$src" ] || return 0
    rel="${src#"$HOME"/}"
    dest="$BACKUP_ROOT/home/$rel"
    run mkdir -p "$(dirname "$dest")"
    if [ "$DRY_RUN" -eq 1 ]; then
        run mv "$src" "$dest"
        return 0
    fi
    if ! mv "$src" "$dest" 2>/dev/null; then
        # XDG_STATE_HOME 与 HOME 不在同一文件系统时
        cp -a "$src" "$dest"
        rm -rf "$src"
    fi
}

copy_dir() {
    local src="$1" dest="$2"
    [ -d "$src" ] || die "缺少目录: $src"
    if [ -e "$dest" ]; then backup_move "$dest"; fi
    run mkdir -p "$(dirname "$dest")"
    run cp -a "$src" "$dest"
}

copy_file() {
    local src="$1" dest="$2"
    [ -f "$src" ] || die "缺少文件: $src"
    if [ -e "$dest" ]; then backup_move "$dest"; fi
    run mkdir -p "$(dirname "$dest")"
    run cp -a "$src" "$dest"
}

copy_file_merge() {
    local src="$1" dest="$2"
    [ -f "$src" ] || die "缺少文件: $src"
    if [ -e "$dest" ]; then backup_file "$dest"; fi
    run mkdir -p "$(dirname "$dest")"
    run cp -a "$src" "$dest"
}

# ============================================================================
#  安装用户主题资源
# ============================================================================
install_assets() {
    info "安装 Plasma 样式、图标、光标、GTK 主题和配色方案..."
    copy_dir  "$HERE/assets/plasma/desktoptheme/$PLASMA_STYLE" \
              "$HOME/.local/share/plasma/desktoptheme/$PLASMA_STYLE"
    copy_dir  "$HERE/assets/icons/$ICON_THEME" \
              "$HOME/.local/share/icons/$ICON_THEME"
    copy_dir  "$HERE/assets/icons/Gruvbox-Plus-Dark" \
              "$HOME/.local/share/icons/Gruvbox-Plus-Dark"
    copy_dir  "$HERE/assets/cursors/$CURSOR_THEME" \
              "$HOME/.icons/$CURSOR_THEME"
    copy_dir  "$HERE/assets/gtk-themes/gtk-dark-keyitdev" \
              "$HOME/.themes/gtk-dark-keyitdev"
    copy_file "$HERE/assets/color-schemes/$SCHEME_NAME.colors" \
              "$HOME/.local/share/color-schemes/$SCHEME_NAME.colors"
    ok "主题资源已复制"
}

install_fonts() {
    if [ "$DO_FONTS" -eq 1 ]; then
        info "安装 SimSun 字体文件..."
        copy_file_merge "$HERE/assets/fonts/windows-zh-cn/simsun.ttc" \
                        "$HOME/.local/share/fonts/windows-zh-cn/simsun.ttc"
        copy_file_merge "$HERE/assets/fonts/windows-zh-cn/simsunb.ttf" \
                        "$HOME/.local/share/fonts/windows-zh-cn/simsunb.ttf"
        ok "SimSun 字体已复制"
    else
        warn "按参数跳过字体文件安装（仍会恢复字体配置）。"
    fi
}

prepare_wallpaper() {
    WALLPAPER_PATH=""
    if [ -d "/usr/share/wallpapers/$WALLPAPER_NAME" ]; then
        WALLPAPER_PATH="/usr/share/wallpapers/$WALLPAPER_NAME/"
    elif [ -d "$HOME/.local/share/wallpapers/$WALLPAPER_NAME" ]; then
        WALLPAPER_PATH="$HOME/.local/share/wallpapers/$WALLPAPER_NAME/"
    else
        info "系统中没有 $WALLPAPER_NAME 壁纸，安装备份内的副本..."
        copy_dir "$HERE/assets/wallpapers/$WALLPAPER_NAME" \
                 "$HOME/.local/share/wallpapers/$WALLPAPER_NAME"
        WALLPAPER_PATH="$HOME/.local/share/wallpapers/$WALLPAPER_NAME/"
    fi
}

# ============================================================================
#  KDE 配置项
# ============================================================================
install_kde_config() {
    if ! command -v kwriteconfig6 >/dev/null 2>&1; then
        warn "跳过 KDE 配置写入（缺少 kwriteconfig6）。"
        return 0
    fi

    info "写入 KDE 外观配置项..."
    backup_file "$HOME/.config/kdeglobals"
    backup_file "$HOME/.config/plasmarc"
    backup_file "$HOME/.config/kcminputrc"
    backup_file "$HOME/.config/kwinrc"

    run kwriteconfig6 --file "$HOME/.config/kdeglobals" --group Icons --key Theme "$ICON_THEME"
    run kwriteconfig6 --file "$HOME/.config/kdeglobals" --group KDE --key widgetStyle "$WIDGET_STYLE"
    run kwriteconfig6 --file "$HOME/.config/kdeglobals" --group KDE --key contrast "4"
    run kwriteconfig6 --file "$HOME/.config/kdeglobals" --group KDE --key frameContrast "0.2"

    run kwriteconfig6 --file "$HOME/.config/plasmarc" --group Theme --key name "$PLASMA_STYLE"
    run kwriteconfig6 --file "$HOME/.config/kcminputrc" --group Mouse --key cursorTheme "$CURSOR_THEME"
    run kwriteconfig6 --file "$HOME/.config/kcminputrc" --group Mouse --key cursorSize "$CURSOR_SIZE"
    run kwriteconfig6 --file "$HOME/.config/kwinrc" --group org.kde.kdecoration2 --key theme "$DECORATION_THEME"
    ok "KDE 配置项已写入"
}

# 配色方案应用后，再把关键配置写一遍，避免 [KDE]/[WM] 组被配色方案重写时
# 丢掉 widgetStyle、frameContrast、activeFont 等项目。
finalize_kde_config() {
    if ! command -v kwriteconfig6 >/dev/null 2>&1; then
        return 0
    fi

    info "最终写入 KDE 关键配置..."
    run kwriteconfig6 --file "$HOME/.config/kdeglobals" --group Icons --key Theme "$ICON_THEME"
    run kwriteconfig6 --file "$HOME/.config/kdeglobals" --group KDE --key widgetStyle "$WIDGET_STYLE"
    run kwriteconfig6 --file "$HOME/.config/kdeglobals" --group KDE --key contrast "4"
    run kwriteconfig6 --file "$HOME/.config/kdeglobals" --group KDE --key frameContrast "0.2"
    run kwriteconfig6 --file "$HOME/.config/kdeglobals" --group General --key font "$FONT_MAIN"
    run kwriteconfig6 --file "$HOME/.config/kdeglobals" --group General --key menuFont "$FONT_MAIN"
    run kwriteconfig6 --file "$HOME/.config/kdeglobals" --group General --key toolBarFont "$FONT_MAIN"
    run kwriteconfig6 --file "$HOME/.config/kdeglobals" --group General --key smallestReadableFont "$FONT_SMALL"
    run kwriteconfig6 --file "$HOME/.config/kdeglobals" --group WM --key activeFont "$FONT_MAIN"
    run kwriteconfig6 --file "$HOME/.config/plasmarc" --group Theme --key name "$PLASMA_STYLE"
    run kwriteconfig6 --file "$HOME/.config/kcminputrc" --group Mouse --key cursorTheme "$CURSOR_THEME"
    run kwriteconfig6 --file "$HOME/.config/kcminputrc" --group Mouse --key cursorSize "$CURSOR_SIZE"
    run kwriteconfig6 --file "$HOME/.config/kwinrc" --group org.kde.kdecoration2 --key theme "$DECORATION_THEME"

    # 让 KWin 重新读取窗口装饰和标题栏字体
    if command -v qdbus6 >/dev/null 2>&1; then
        run_soft qdbus6 org.kde.KWin /KWin org.kde.KWin.reconfigure >/dev/null 2>&1 || true
    fi
    ok "KDE 关键配置已写入"
}

# ============================================================================
#  实时应用（需要运行中的 Plasma 会话）
# ============================================================================
apply_live() {
    if [ "$HAVE_SESSION" -ne 1 ] && [ "$DRY_RUN" -eq 0 ]; then
        warn "跳过实时应用：请登录 Plasma 桌面后重新运行 ./install.sh。"
        return 0
    fi

    info "应用到当前 Plasma 会话..."

    if command -v plasma-apply-colorscheme >/dev/null 2>&1; then
        run_soft plasma-apply-colorscheme "$SCHEME_NAME" || warn "配色方案应用失败，请稍后手动选择 $SCHEME_NAME。"
    else
        warn "未找到 plasma-apply-colorscheme，无法应用配色方案。"
    fi

    if command -v plasma-apply-desktoptheme >/dev/null 2>&1; then
        run_soft plasma-apply-desktoptheme "$PLASMA_STYLE" || warn "Plasma 样式应用失败。"
    else
        warn "未找到 plasma-apply-desktoptheme，无法应用 Plasma 样式。"
    fi

    if command -v plasma-apply-cursortheme >/dev/null 2>&1; then
        run_soft plasma-apply-cursortheme "$CURSOR_THEME" --size "$CURSOR_SIZE" || warn "光标主题应用失败。"
    else
        warn "未找到 plasma-apply-cursortheme，无法应用光标。"
    fi

    if [ -n "$WALLPAPER_PATH" ]; then
        if command -v plasma-apply-wallpaperimage >/dev/null 2>&1; then
            run_soft plasma-apply-wallpaperimage "$WALLPAPER_PATH" || warn "壁纸应用失败。"
        else
            warn "未找到 plasma-apply-wallpaperimage，无法应用壁纸。"
        fi
    fi

    # 通知正在运行的程序图标主题已变化（KGlobalSettings::IconChanged = 4）
    if command -v dbus-send >/dev/null 2>&1; then
        run_soft dbus-send --session --type=signal /KGlobalSettings \
            org.kde.KGlobalSettings.notifyChange int32:4 int32:0 >/dev/null 2>&1 || true
    fi

    ok "实时应用命令已执行"
}

# ============================================================================
#  GTK / xsettingsd / fontconfig / dconf
# ============================================================================
install_gtk_config() {
    info "恢复 GTK、xsettingsd 和 fontconfig 配置..."
    copy_file "$HERE/config/gtk-3.0/settings.ini"       "$HOME/.config/gtk-3.0/settings.ini"
    copy_file "$HERE/config/gtk-3.0/gtk.css"           "$HOME/.config/gtk-3.0/gtk.css"
    copy_file "$HERE/config/gtk-3.0/colors.css"        "$HOME/.config/gtk-3.0/colors.css"
    copy_dir  "$HERE/config/gtk-3.0/assets"            "$HOME/.config/gtk-3.0/assets"
    copy_file "$HERE/config/gtk-4.0/settings.ini"       "$HOME/.config/gtk-4.0/settings.ini"
    copy_file "$HERE/config/gtk-4.0/gtk.css"           "$HOME/.config/gtk-4.0/gtk.css"
    copy_file "$HERE/config/gtk-4.0/colors.css"        "$HOME/.config/gtk-4.0/colors.css"
    copy_dir  "$HERE/config/gtk-4.0/assets"            "$HOME/.config/gtk-4.0/assets"
    copy_file "$HERE/config/gtkrc-2.0"                 "$HOME/.config/gtkrc-2.0"
    copy_file "$HERE/config/xsettingsd/xsettingsd.conf" "$HOME/.config/xsettingsd/xsettingsd.conf"
    copy_file "$HERE/config/fontconfig/fonts.conf"     "$HOME/.config/fontconfig/fonts.conf"
    copy_file "$HERE/config/fontconfig/conf.d/09-Directories.conf" \
              "$HOME/.config/fontconfig/conf.d/09-Directories.conf"
    ok "GTK / xsettingsd / fontconfig 配置已恢复"
}

load_dconf() {
    if ! command -v dconf >/dev/null 2>&1; then
        warn "未安装 dconf，跳过 dconf 的 GTK 设置。"
        return 0
    fi
    if [ ! -s "$HERE/config/dconf-interface.dump" ]; then
        warn "备份中没有 dconf 数据，跳过。"
        return 0
    fi

    info "恢复 dconf 中的 GTK 外观设置..."
    if [ "$DRY_RUN" -eq 1 ]; then
        printf '%s[dry-run]%s dconf load /org/gnome/desktop/interface/ < %q\n' \
            "$C_DIM" "$C_RST" "$HERE/config/dconf-interface.dump"
        return 0
    fi
    mkdir -p "$BACKUP_ROOT"
    dconf dump /org/gnome/desktop/interface/ > "$BACKUP_ROOT/dconf-interface.before.dump" 2>/dev/null || true
    if dconf load /org/gnome/desktop/interface/ < "$HERE/config/dconf-interface.dump"; then
        ok "dconf 设置已恢复"
    else
        warn "dconf load 失败，GTK 设置可能不完整。"
    fi
}

# ============================================================================
#  zsh / oh-my-zsh 主题与插件
# ============================================================================
install_zsh() {
    if [ "$DO_ZSH" -eq 0 ]; then
        info "按参数跳过 zsh / oh-my-zsh 配置。"
        return 0
    fi

    if ! command -v zsh >/dev/null 2>&1; then
        warn "未找到 zsh，跳过 oh-my-zsh 与 .zshrc 恢复（请先安装 zsh 后重新运行）。"
        return 0
    fi

    info "恢复 zsh / oh-my-zsh 主题与插件..."

    if [ ! -d "$OMZ_DIR" ]; then
        if ! command -v git >/dev/null 2>&1; then
            warn "未找到 oh-my-zsh 且系统没有 git，无法自动安装；跳过 zsh 配置。"
            return 0
        fi
        info "未检测到 oh-my-zsh，克隆 $OMZ_REPO ..."
        if [ "$DRY_RUN" -eq 1 ]; then
            run git clone --depth=1 "$OMZ_REPO" "$OMZ_DIR"
        elif ! git clone --depth=1 "$OMZ_REPO" "$OMZ_DIR"; then
            warn "克隆 oh-my-zsh 失败；跳过 zsh 配置。"
            return 0
        fi
    else
        ok "检测到已有 oh-my-zsh: $OMZ_DIR"
    fi

    local plugin
    for plugin in $ZSH_CUSTOM_PLUGINS; do
        copy_dir "$HERE/assets/zsh/plugins/$plugin" \
                 "$OMZ_DIR/custom/plugins/$plugin"
    done

    if [ "$DRY_RUN" -eq 0 ] && [ ! -f "$OMZ_DIR/themes/$ZSH_THEME_NAME.zsh-theme" ]; then
        warn "oh-my-zsh 中未找到内置主题 $ZSH_THEME_NAME.zsh-theme（ZSH_THEME 仍写入配置）。"
    fi

    copy_file "$HERE/config/zsh/.zshrc" "$HOME/.zshrc"
    ok "zsh 配置已恢复（主题: $ZSH_THEME_NAME；插件: $ZSH_PLUGINS）"
}

# ============================================================================
#  fcitx5 主题
# ============================================================================
install_fcitx() {
    if [ "$DO_FCITX" -eq 0 ]; then
        info "按参数跳过 fcitx5 主题。"
        return 0
    fi

    info "恢复 fcitx5 主题（默认 $FCITX_THEME_NAME）..."
    local theme
    for theme in $FCITX_THEMES; do
        copy_dir "$HERE/assets/fcitx5/themes/$theme" \
                 "$HOME/.local/share/fcitx5/themes/$theme"
    done
    copy_file "$HERE/config/fcitx5/conf/classicui.conf" \
              "$HOME/.config/fcitx5/conf/classicui.conf"

    # 让正在运行的 fcitx5 重新加载主题配置
    if command -v fcitx5-remote >/dev/null 2>&1; then
        run_soft fcitx5-remote -r 2>/dev/null || true
    fi
    ok "fcitx5 主题已恢复（默认: $FCITX_THEME_NAME；已安装主题: $FCITX_THEMES）"
}

refresh_caches() {
    info "刷新图标缓存、字体缓存和 xsettingsd..."

    if command -v gtk-update-icon-cache >/dev/null 2>&1; then
        run_soft gtk-update-icon-cache -f -t "$HOME/.local/share/icons/$ICON_THEME" >/dev/null 2>&1 || true
        run_soft gtk-update-icon-cache -f -t "$HOME/.local/share/icons/Gruvbox-Plus-Dark" >/dev/null 2>&1 || true
    fi

    if [ "$DO_FONTS" -eq 1 ] && command -v fc-cache >/dev/null 2>&1; then
        run_soft fc-cache -f "$HOME/.local/share/fonts" >/dev/null 2>&1 || true
    fi

    if command -v kbuildsycoca6 >/dev/null 2>&1; then
        run_soft kbuildsycoca6 --noincremental >/dev/null 2>&1 || true
    fi

    # 通知字体变化（KGlobalSettings::FontChanged = 1）
    if command -v dbus-send >/dev/null 2>&1; then
        run_soft dbus-send --session --type=signal /KGlobalSettings \
            org.kde.KGlobalSettings.notifyChange int32:1 int32:0 >/dev/null 2>&1 || true
    fi

    # 让 xsettingsd 重新读取配置（GTK2/3 与部分 XWayland 程序）
    if pgrep -x xsettingsd >/dev/null 2>&1; then
        run_soft pkill -HUP -x xsettingsd >/dev/null 2>&1 || true
    fi
    ok "缓存刷新完成"
}

# ============================================================================
#  SDDM 登录主题（系统级，需要 sudo）
# ============================================================================
install_sddm() {
    if [ "$DO_SDDM" -eq 0 ]; then
        info "按参数跳过 SDDM 登录主题。"
        return 0
    fi
    if ! command -v sudo >/dev/null 2>&1; then
        warn "未找到 sudo，跳过 SDDM 登录主题。"
        return 0
    fi
    if ! command -v sddm >/dev/null 2>&1; then
        warn "未安装 SDDM，跳过 SDDM 登录主题。"
        return 0
    fi

    local src="$HERE/sddm/themes/$SDDM_THEME"
    local dst="/usr/share/sddm/themes/$SDDM_THEME"

    info "安装 SDDM 登录主题 $SDDM_THEME ..."
    if [ "$DRY_RUN" -eq 0 ]; then
        if ! sudo -v; then
            warn "sudo 验证失败，跳过 SDDM 登录主题。"
            return 0
        fi
    fi

    if [ -e "$dst" ]; then
        run_soft sudo mkdir -p "$SYSTEM_BACKUP_ROOT" || return 0
        if ! run_soft sudo mv "$dst" "$SYSTEM_BACKUP_ROOT/$SDDM_THEME"; then
            warn "无法备份旧的 SDDM 主题，跳过 SDDM 安装。"
            return 0
        fi
    fi

    run_soft sudo mkdir -p /usr/share/sddm/themes || return 0
    if ! run_soft sudo cp -a "$src" "$dst"; then
        warn "复制 SDDM 主题失败。旧主题（如果有）在 $SYSTEM_BACKUP_ROOT"
        return 0
    fi
    run_soft sudo chown -R root:root "$dst" || true
    run_soft sudo chmod -R u+rwX,go+rX "$dst" || true

    run_soft sudo mkdir -p /etc/sddm.conf.d || true
    if command -v kwriteconfig6 >/dev/null 2>&1; then
        if ! run_soft sudo kwriteconfig6 --file /etc/sddm.conf.d/kde_settings.conf \
                --group Theme --key Current "$SDDM_THEME"; then
            warn "写入 SDDM 配置失败，请手动设置 [Theme] Current=$SDDM_THEME"
            return 0
        fi
        run_soft sudo chmod 644 /etc/sddm.conf.d/kde_settings.conf || true
    else
        warn "缺少 kwriteconfig6，请手动在 /etc/sddm.conf.d/*.conf 中设置 [Theme] Current=$SDDM_THEME"
        return 0
    fi

    ok "SDDM 登录主题已安装（下次登录/重启时生效）"
}

# ============================================================================
#  GRUB 主题
# ============================================================================
# 只修改 /etc/default/grub 中与外观有关的三项，不动内核参数、超时和终端设置。
grub_set_key() {
    local key="$1" value="$2" file="/etc/default/grub"

    if grep -qE "^[[:space:]]*#?[[:space:]]*${key}=" "$file"; then
        run_soft sudo sed -i -E \
            "s|^[[:space:]]*#?[[:space:]]*${key}=.*|${key}=\"${value}\"|" "$file" \
            || warn "写入 $key 失败，请手动修改 $file。"
    else
        if [ "$DRY_RUN" -eq 1 ]; then
            printf '%s[dry-run]%s printf %s=\"%s\" | sudo tee -a %s\n' \
                "$C_DIM" "$C_RST" "$key" "$value" "$file"
        else
            if ! printf '%s="%s"\n' "$key" "$value" | sudo tee -a "$file" >/dev/null; then
                warn "追加 $key 失败，请手动修改 $file。"
            fi
        fi
    fi
    return 0
}

install_grub() {
    if [ "$DO_GRUB" -eq 0 ]; then
        info "按参数跳过 GRUB 主题。"
        return 0
    fi

    local theme_src="$HERE/grub/themes/$GRUB_THEME_NAME"
    local theme_dst="$GRUB_THEME_DIR"
    local prod=""

    if ! command -v grub-mkconfig >/dev/null 2>&1; then
        warn "未找到 grub-mkconfig，跳过 GRUB 主题。"
        return 0
    fi
    if [ ! -f /etc/default/grub ] || [ ! -d /boot/grub ]; then
        warn "未找到 /etc/default/grub 或 /boot/grub，跳过 GRUB 主题。"
        return 0
    fi
    if [ ! -d "$theme_src" ]; then
        warn "备份包中缺少 GRUB 主题: $theme_src"
        return 0
    fi

    # 确认当前引导器是 GRUB，避免在 systemd-boot 系统上做无用修改
    if command -v bootctl >/dev/null 2>&1; then
        prod="$(bootctl status 2>/dev/null | sed -n 's/.*Product: //p' | head -n1 || true)"
        case "$prod" in
            GRUB*)
                ok "检测到引导器: $prod"
                ;;
            *systemd-boot*)
                warn "当前引导器是 systemd-boot（$prod），跳过 GRUB 主题。"
                return 0
                ;;
            *)
                if [ ! -f /boot/grub/grub.cfg ]; then
                    warn "无法确认 GRUB 引导器（bootctl: ${prod:-未知}），跳过 GRUB 主题。"
                    return 0
                fi
                ;;
        esac
    elif [ ! -f /boot/grub/grub.cfg ]; then
        warn "未找到 /boot/grub/grub.cfg，跳过 GRUB 主题。"
        return 0
    fi

    info "安装 GRUB 主题 $GRUB_THEME_NAME ..."
    if [ "$DRY_RUN" -eq 0 ]; then
        if ! sudo -v; then
            warn "sudo 验证失败，跳过 GRUB 主题。"
            return 0
        fi
    fi

    # 备份 /etc/default/grub（普通用户可读）
    run mkdir -p "$BACKUP_ROOT/etc/default"
    run cp -a /etc/default/grub "$BACKUP_ROOT/etc/default/grub"

    # 备份已有 GRUB 主题和 grub.cfg（需要 sudo）
    run_soft sudo mkdir -p "$SYSTEM_BACKUP_ROOT" || return 0
    if [ -e "$theme_dst" ]; then
        if ! run_soft sudo mv "$theme_dst" "$SYSTEM_BACKUP_ROOT/grub-theme-$GRUB_THEME_NAME"; then
            warn "无法备份旧的 GRUB 主题，跳过 GRUB 安装。"
            return 0
        fi
    fi
    if [ -f /boot/grub/grub.cfg ]; then
        run_soft sudo cp -a /boot/grub/grub.cfg "$SYSTEM_BACKUP_ROOT/grub.cfg" || true
    fi

    # 安装到 /boot/grub/themes：即使 /boot 是独立分区或根分区加密，GRUB 也能读取
    run_soft sudo mkdir -p /boot/grub/themes || return 0
    if ! run_soft sudo cp -a "$theme_src" "$theme_dst"; then
        warn "复制 GRUB 主题失败。旧主题（如果有）在 $SYSTEM_BACKUP_ROOT"
        return 0
    fi
    run_soft sudo chown -R root:root "$theme_dst" || true
    run_soft sudo chmod -R u+rwX,go+rX "$theme_dst" || true

    grub_set_key "GRUB_THEME" "$GRUB_THEME_PATH"
    grub_set_key "GRUB_GFXMODE" "$GRUB_GFXMODE_VALUE"
    grub_set_key "GRUB_GFXPAYLOAD_LINUX" "$GRUB_GFXPAYLOAD_VALUE"

    if grep -qE '^[[:space:]]*GRUB_TERMINAL(_OUTPUT)?=.*console' /etc/default/grub; then
        warn "检测到 GRUB_TERMINAL(_OUTPUT)=console，图形主题不会显示；本脚本未自动修改这一项。"
    fi

    info "重新生成 /boot/grub/grub.cfg ..."
    if [ "$DRY_RUN" -eq 1 ]; then
        run sudo grub-mkconfig -o /boot/grub/grub.cfg
    else
        if ! sudo grub-mkconfig -o /boot/grub/grub.cfg; then
            warn "grub-mkconfig 失败；/etc/default/grub 已修改，旧 grub.cfg 备份在 $SYSTEM_BACKUP_ROOT"
            return 0
        fi
    fi

    ok "GRUB 主题已安装（下次启动生效）"
}

# ============================================================================
#  重启 plasmashell
# ============================================================================
restart_plasmashell() {
    if [ "$DO_RESTART" -eq 0 ]; then
        info "按参数跳过 plasmashell 重启。"
        return 0
    fi
    if [ "$HAVE_SESSION" -ne 1 ] && [ "$DRY_RUN" -eq 0 ]; then
        return 0
    fi

    info "重启 plasmashell（面板和图标会短暂闪一下）..."
    if systemctl --user cat plasma-plasmashell.service >/dev/null 2>&1; then
        run_soft systemctl --user restart plasma-plasmashell.service || true
    else
        if command -v kquitapp6 >/dev/null 2>&1; then
            run_soft kquitapp6 plasmashell || true
        else
            run_soft pkill -x plasmashell || true
        fi
        [ "$DRY_RUN" -eq 0 ] && sleep 1
        if [ "$DRY_RUN" -eq 0 ]; then
            ( plasmashell --no-respawn >/dev/null 2>&1 & ) || true
        fi
    fi
    [ "$DRY_RUN" -eq 0 ] && sleep 2
    ok "plasmashell 已重启"
}

# ============================================================================
#  校验输出
# ============================================================================
verify_one() {
    local label="$1" value="$2"
    printf '  %-16s %s\n' "$label" "${value:-（空/未读取）}"
}

verify() {
    [ "$DRY_RUN" -eq 1 ] && return 0
    info "当前配置校验"

    verify_one "配色方案" "$(kreadconfig6 --file "$HOME/.config/kdeglobals" --group General --key ColorScheme 2>/dev/null || true)"
    verify_one "Plasma 样式" "$(kreadconfig6 --file "$HOME/.config/plasmarc" --group Theme --key name 2>/dev/null || true)"
    verify_one "图标主题" "$(kreadconfig6 --file "$HOME/.config/kdeglobals" --group Icons --key Theme 2>/dev/null || true)"
    verify_one "光标主题" "$(kreadconfig6 --file "$HOME/.config/kcminputrc" --group Mouse --key cursorTheme 2>/dev/null || true)"
    verify_one "光标大小" "$(kreadconfig6 --file "$HOME/.config/kcminputrc" --group Mouse --key cursorSize 2>/dev/null || true)"
    verify_one "窗口装饰" "$(kreadconfig6 --file "$HOME/.config/kwinrc" --group org.kde.kdecoration2 --key theme 2>/dev/null || true)"
    verify_one "控件风格" "$(kreadconfig6 --file "$HOME/.config/kdeglobals" --group KDE --key widgetStyle 2>/dev/null || true)"
    verify_one "界面字体" "$(kreadconfig6 --file "$HOME/.config/kdeglobals" --group General --key font 2>/dev/null || true)"
    verify_one "SimSun 匹配" "$(fc-match -f '%{family}' SimSun 2>/dev/null || true)"
    verify_one "GTK3 主题" "$(grep -m1 '^gtk-theme-name=' "$HOME/.config/gtk-3.0/settings.ini" 2>/dev/null | cut -d= -f2- || true)"
    verify_one "GTK4 主题" "$(grep -m1 '^gtk-theme-name=' "$HOME/.config/gtk-4.0/settings.ini" 2>/dev/null | cut -d= -f2- || true)"
    verify_one "壁纸" "$(grep -m1 '^Image=' "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" 2>/dev/null | cut -d= -f2- || true)"
    if [ "$DO_SDDM" -eq 1 ]; then
        verify_one "SDDM 主题" "$(kreadconfig6 --file /etc/sddm.conf.d/kde_settings.conf --group Theme --key Current 2>/dev/null || true)"
    fi
    if [ "$DO_GRUB" -eq 1 ]; then
        verify_one "GRUB 主题" "$(grep -m1 '^GRUB_THEME=' /etc/default/grub 2>/dev/null | cut -d= -f2- || true)"
        verify_one "GRUB 分辨率" "$(grep -m1 '^GRUB_GFXMODE=' /etc/default/grub 2>/dev/null | cut -d= -f2- || true)"
        verify_one "GRUB 主题文件" "$( [ -f "$GRUB_THEME_PATH" ] && echo "$GRUB_THEME_PATH" || echo '缺失' )"
    fi
    if [ "$DO_ZSH" -eq 1 ]; then
        verify_one "zsh 主题" "$(grep -m1 '^ZSH_THEME=' "$HOME/.zshrc" 2>/dev/null | cut -d= -f2- | tr -d '"' || true)"
        verify_one "zsh 插件" "$(grep -m1 '^plugins=' "$HOME/.zshrc" 2>/dev/null | cut -d= -f2- || true)"
        verify_one "oh-my-zsh" "$( [ -d "$OMZ_DIR" ] && echo "$OMZ_DIR" || echo '缺失' )"
    fi
    if [ "$DO_FCITX" -eq 1 ]; then
        verify_one "fcitx5 主题" "$(grep -m1 '^Theme=' "$HOME/.config/fcitx5/conf/classicui.conf" 2>/dev/null | cut -d= -f2- || true)"
        verify_one "fcitx5 主题文件" "$( [ -d "$HOME/.local/share/fcitx5/themes/$FCITX_THEME_NAME" ] && echo "$HOME/.local/share/fcitx5/themes/$FCITX_THEME_NAME" || echo '缺失' )"
    fi
    return 0
}

finish() {
    echo
    info "完成。"
    if [ -d "$BACKUP_ROOT" ]; then
        printf '  %-16s %s\n' "用户配置备份" "$BACKUP_ROOT"
    fi
    if [ -d "$SYSTEM_BACKUP_ROOT" ]; then
        printf '  %-16s %s\n' "系统文件备份" "$SYSTEM_BACKUP_ROOT"
    fi
    echo "  建议注销并重新登录（或重启），让 GTK 程序、字体和图标完全生效。"
    if [ "$DO_SDDM" -eq 1 ]; then
        echo "  SDDM 登录界面主题会在下次注销/重启时显示。"
    fi
    if [ "$DO_GRUB" -eq 1 ]; then
        echo "  GRUB 主题会在下次启动时显示。"
    fi
    if [ "$DO_ZSH" -eq 1 ]; then
        echo "  zsh 配置将在新开的 zsh 会话中生效（主题 $ZSH_THEME_NAME，插件: $ZSH_PLUGINS）。"
        local login_shell zsh_path login_real zsh_real
        login_shell="$(getent passwd "$(id -un)" 2>/dev/null | cut -d: -f7 || true)"
        zsh_path="$(command -v zsh 2>/dev/null || true)"
        login_real="$(readlink -f "$login_shell" 2>/dev/null || echo "$login_shell")"
        zsh_real="$(readlink -f "$zsh_path" 2>/dev/null || echo "$zsh_path")"
        if [ -n "$zsh_path" ] && [ "$login_real" != "$zsh_real" ]; then
            echo "  当前登录 shell 是 ${login_shell:-未知}，切换为 zsh 请运行: chsh -s $zsh_path"
        fi
    fi
    if [ "$DO_FCITX" -eq 1 ]; then
        echo "  fcitx5 主题已恢复（默认 $FCITX_THEME_NAME），运行中的 fcitx5 会自动重载。"
    fi
}

# ============================================================================
main() {
    info "Plasma 主题备份恢复开始（快照 2026-12-14 / Plasma 6.8.4）"
    [ "$DRY_RUN" -eq 1 ] && info "当前为 dry-run 模式，只打印操作，不修改系统。"
    check_environment
    validate_bundle

    install_assets
    install_fonts
    prepare_wallpaper
    install_kde_config
    apply_live
    finalize_kde_config
    install_gtk_config
    load_dconf
    install_zsh
    install_fcitx
    refresh_caches
    install_sddm
    install_grub
    restart_plasmashell
    verify
    finish
}

main "$@"
