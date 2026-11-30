#!/bin/bash
# Fcitx5 安装、字体与 Locale 配置脚本 (Arch Linux)
# 功能：安装字体、Fcitx5、中文引擎，配置 locale 与 /etc/environment

set -euo pipefail

echo "==> 1. 安装 Noto CJK 与 Emoji 字体..."
sudo pacman -S --needed --noconfirm noto-fonts-cjk noto-fonts-emoji

echo "==> 2. 配置 Locale..."
# 开放 en_US.UTF-8 和 zh_CN.UTF-8
sudo sed -i 's/^#en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen
sudo sed -i 's/^#zh_CN.UTF-8 UTF-8/zh_CN.UTF-8 UTF-8/' /etc/locale.gen

# 生成 locale
sudo locale-gen

# 将系统默认 LANG 设为 en_US.UTF-8（避免 TTY 乱码）
echo "LANG=en_US.UTF-8" | sudo tee /etc/locale.conf > /dev/null
echo "    已设置 /etc/locale.conf: LANG=en_US.UTF-8"

echo "==> 3. 安装 Fcitx5 及中文输入引擎..."
sudo pacman -S --needed --noconfirm fcitx5-im fcitx5-chinese-addons

echo "==> 4. 写入环境变量到 /etc/environment..."
if [ ! -f /etc/environment.bak ]; then
    sudo cp /etc/environment /etc/environment.bak
    echo "    已备份原文件至 /etc/environment.bak"
fi

# 避免重复写入
if ! grep -q "GTK_IM_MODULE=fcitx" /etc/environment 2>/dev/null; then
    sudo tee -a /etc/environment > /dev/null <<'EOF'

# --- Fcitx5 输入法配置 ---
GTK_IM_MODULE=fcitx
QT_IM_MODULE=fcitx
XMODIFIERS=@im=fcitx
EOF
    echo "    已写入 Fcitx5 环境变量。"
else
    echo "    Fcitx5 环境变量已存在，跳过。"
fi

echo "==> 安装与配置完成。"
echo ""
echo "后续步骤："
echo "1. 注销并重新登录，使 locale 与环境变量生效。"
echo "2. 在应用菜单中启动 Fcitx5 配置工具，添加「拼音」输入法。"
echo "3. 如果使用 KDE Plasma Wayland 会话，请前往 系统设置 > 键盘 > 虚拟键盘，选择 Fcitx 5。"
echo "4. 使用 Ctrl + 空格 切换中英文输入。"
