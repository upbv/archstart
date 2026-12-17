# Plasma 6 桌面外观备份（含 GRUB / SDDM / zsh / fcitx5）

从当前系统导出的“正在使用”的桌面外观，快照时间 **2026-12-14**，环境为
**Arch Linux + KDE Plasma 6.8.4（Wayland）+ GRUB 2.16**。换系统或重装后，
进入 Plasma 桌面，运行一次 `install.sh` 即可恢复。

## 一、备份了什么

| 项目 | 当前正在使用的值 | 文件 / 说明 |
|---|---|---|
| 配色方案 | **YabaiLightly**（显示名 Yabai Lightly） | `assets/color-schemes/YabaiLightly.colors` |
| Plasma 样式 | **WhiteSur-dark**（WhiteSur 暗黑苹果，v6.2.0） | `assets/plasma/desktoptheme/WhiteSur-dark/` |
| 图标 | **Gruvbox-Plus-Light**（依赖 Gruvbox-Plus-Dark） | `assets/icons/` 两个主题 |
| 光标 | **Bibata-Modern-Ice**，大小 24 | `assets/cursors/Bibata-Modern-Ice/` |
| 窗口装饰 | **Breeze**（`kwinrc` 中存的是本地化名 `Breeze 微风`） | 系统自带插件，无第三方文件 |
| 应用程序风格 | **Breeze** | 写入 `kdeglobals` |
| 界面字体 | **SimSun 11**，最小可读字体 SimSun 9 | `assets/fonts/windows-zh-cn/` + fontconfig |
| SDDM 登录主题 | **Apple-Sequoia-v1.Plasma6** | `sddm/themes/`，由脚本用 sudo 安装 |
| GRUB 主题 | **catppuccin-mocha-grub-theme** | `grub/themes/`，安装到 `/boot/grub/themes/` |
| GRUB 图形设置 | **1920x1080,auto**，`GRUB_GFXPAYLOAD_LINUX=keep` | 写入 `/etc/default/grub` |
| 桌面壁纸 | **Kite**（org.kde.image 壁纸包） | `assets/wallpapers/Kite/` |
| GTK3 外观 | **gtk-dark-keyitdev** + 自定义 `colors.css` / `gtk.css`（Rose Pine 强调色） | `assets/gtk-themes/` + `config/gtk-3.0/` |
| GTK4 外观 | settings.ini 里是 **Adwaita-dark**，另有 `colors.css`；dconf 为深色偏好 | `config/gtk-4.0/` + dconf |
| xsettingsd | 图标 Gruvbox、光标 Bibata、字体 SimSun、GTK 主题 keyitdev | `config/xsettingsd/xsettingsd.conf` |
| 全局主题包 | **没有启用**（各组件单独设置） | 因此按组件逐项恢复 |
| 启动画面 | 系统默认（没有自定义 splash） | 未单独备份 |
| zsh / oh-my-zsh | 主题 **nicoulaj**；插件 **git**、**zsh-autosuggestions**、**zsh-syntax-highlighting** | `config/zsh/.zshrc` + `assets/zsh/plugins/`（oh-my-zsh 本身在缺失时由脚本克隆） |
| fcitx5 主题 | 默认 **OriDark**（黑色），另含 OriLight、OriTransparent | `assets/fcitx5/themes/` + `config/fcitx5/conf/classicui.conf` |

> 说明：GTK 这一部分本来就是一个“混合状态”——GTK3 用 `gtk-dark-keyitdev`，
> GTK4 settings.ini 用 `Adwaita-dark`，dconf 的 `gtk-theme` 却是 `Breeze`，
> xsettingsd 又指向 `gtk-dark-keyitdev`。备份原样保留，恢复后与当前观感一致。

## 二、目录结构

```
plasma-theme-backup/
├── install.sh                 # 一键恢复脚本
├── README.md                  # 本文件
├── snapshot-info.txt          # 快照元数据
├── assets/
│   ├── color-schemes/         # 配色方案 .colors
│   ├── cursors/               # 光标主题
│   ├── fcitx5/themes/         # fcitx5 主题 OriDark / OriLight / OriTransparent
│   ├── fonts/                 # 仅 SimSun（simsun.ttc / simsunb.ttf）
│   ├── gtk-themes/            # GTK 主题 gtk-dark-keyitdev
│   ├── icons/                 # Gruvbox-Plus-Light + Dark
│   ├── plasma/desktoptheme/   # WhiteSur-dark
│   ├── wallpapers/            # Kite
│   └── zsh/plugins/           # oh-my-zsh 自定义插件（不含 .git）
├── config/
│   ├── gtk-3.0/               # settings.ini / gtk.css / colors.css / assets
│   ├── gtk-4.0/
│   ├── gtkrc-2.0
│   ├── xsettingsd/
│   ├── fontconfig/
│   ├── zsh/.zshrc             # zsh 配置（主题与插件列表）
│   ├── fcitx5/conf/classicui.conf  # fcitx5 经典界面主题设置
│   └── dconf-interface.dump   # /org/gnome/desktop/interface/ 的 dconf 数据
├── grub/themes/               # catppuccin-mocha-grub-theme
├── sddm/themes/               # Apple-Sequoia-v1.Plasma6
└── reference/                 # 原始配置全文（仅供参考，不会整体覆盖）
```

整个目录约 **250 MB**，其中图标主题约 180 MB（Light + Dark 依赖），
SimSun 字体约 35 MB，GRUB 主题约 2.7 MB。

## 三、恢复方法

前提：已经装好 Arch + KDE Plasma 6，并且**已经登录到 Plasma 桌面**（不是纯 TTY），
因为要用 `plasma-apply-*` 和 D-Bus 实时应用主题。

```bash
# 1. 把整个 plasma-theme-backup 目录拷到新系统，例如 ~/plasma-theme-backup
cd ~/plasma-theme-backup

# 2. 先看一遍会做什么（可选）
./install.sh --dry-run

# 3. 完整恢复（中途会要求输入 sudo 密码，用于安装 SDDM 和 GRUB 主题）
./install.sh
```

> 脚本必须以**普通用户**运行（不要 `sudo ./install.sh`），只在安装 SDDM/GRUB 时自行调用 sudo。
> 如果通过 U 盘/FAT 等文件系统传输导致执行位丢失，改用 `bash install.sh` 即可。

常用参数：

| 参数 | 作用 |
|---|---|
| `--dry-run` | 只打印操作，不修改系统 |
| `--no-sddm` | 不安装 SDDM 登录主题 |
| `--no-grub` | 不安装 GRUB 主题 |
| `--no-fonts` | 不复制 SimSun 字体文件（系统里已经有 SimSun 时用） |
| `--no-zsh` | 不恢复 zsh / oh-my-zsh 配置 |
| `--no-fcitx` | 不恢复 fcitx5 主题 |
| `--no-restart` | 恢复完成后不重启 plasmashell |

完成后建议**注销并重新登录**（或重启），让 GTK 程序、字体和图标在所有程序里完全生效。
SDDM 登录主题会在下次注销/重启时显示，GRUB 主题会在下次启动时显示；脚本不会重启
SDDM 或 GRUB，以免中断当前会话。

### 脚本做了什么

1. 把旧的主题目录/配置移动到备份目录：
   `~/.local/state/plasma-theme-backup/<时间戳>/`
   （SDDM/GRUB 旧主题和旧 `grub.cfg` 备份到
   `/var/backups/plasma-theme-backup/<时间戳>/`）
2. 安装用户级主题到：
   - `~/.local/share/plasma/desktoptheme/WhiteSur-dark`
   - `~/.local/share/icons/Gruvbox-Plus-Light`、`Gruvbox-Plus-Dark`
   - `~/.icons/Bibata-Modern-Ice`
   - `~/.themes/gtk-dark-keyitdev`
   - `~/.local/share/color-schemes/YabaiLightly.colors`
   - `~/.local/share/fonts/windows-zh-cn/simsun*.ttf/ttc`
   - （仅在系统没有 Kite 时）`~/.local/share/wallpapers/Kite`
3. 写入 KDE 配置：配色方案、Plasma 样式、图标、光标、窗口装饰、
   Breeze 控件风格、SimSun 字体、对比度等。
4. 用 `plasma-apply-*` 实时应用配色、Plasma 样式、光标和壁纸。
5. 恢复 GTK3/GTK4 的 `settings.ini`、`gtk.css`、`colors.css`、按钮素材，
   以及 xsettingsd、fontconfig 和 dconf 设置。
6. 恢复 zsh / oh-my-zsh：如果 `~/.oh-my-zsh` 不存在就用 git 克隆官方仓库，
   把两个自定义插件复制到 `~/.oh-my-zsh/custom/plugins/`，再把
   `config/zsh/.zshrc` 恢复到 `~/.zshrc`（旧文件自动备份）。主题
   `nicoulaj` 是 oh-my-zsh 内置主题，无需额外文件。
7. 恢复 fcitx5 主题：把 `OriDark`、`OriLight`、`OriTransparent` 复制到
   `~/.local/share/fcitx5/themes/`，再把 `config/fcitx5/conf/classicui.conf`
   恢复到 `~/.config/fcitx5/conf/classicui.conf`（旧文件自动备份），默认使用
   黑色主题 `OriDark`；若 fcitx5 正在运行，会调用 `fcitx5-remote -r` 重新加载配置。
8. 安装 SDDM 主题，并把 `/etc/sddm.conf.d/kde_settings.conf` 的
   `[Theme] Current` 改为 `Apple-Sequoia-v1.Plasma6`。
9. 安装 GRUB 主题到 `/boot/grub/themes/catppuccin-mocha-grub-theme`，更新
   `/etc/default/grub` 的 `GRUB_THEME`、`GRUB_GFXMODE`、`GRUB_GFXPAYLOAD_LINUX`，
   运行 `grub-mkconfig -o /boot/grub/grub.cfg`。
10. 重启 plasmashell，并输出一份当前配置校验表。

## 四、依赖

Plasma 6 自带大部分工具。建议确认这些包已安装（Arch）：

```bash
sudo pacman -S --needed \
  plasma-desktop plasma-workspace sddm grub \
  qt6-5compat qt6-declarative qt6-svg qt6-virtualkeyboard \
  xsettingsd dconf ttf-hack noto-fonts-cjk sound-theme-freedesktop \
  zsh git
```

- `grub`：提供 `grub-mkconfig`，用于重新生成 GRUB 配置
- `zsh` / `git`：zsh 配置需要 `zsh`；缺失 `~/.oh-my-zsh` 时用 `git` 克隆官方仓库
- `fcitx5`（可选）：恢复 fcitx5 主题需要已安装 fcitx5；脚本只复制主题和
  `classicui.conf`，不会安装 fcitx5 本体
- `qt6-5compat`：SDDM 主题使用 `Qt5Compat.GraphicalEffects`
- `qt6-virtualkeyboard`：SDDM 主题的屏幕键盘组件
- `xsettingsd` / `dconf`：GTK 外观设置
- `ttf-hack`：dconf 中的等宽字体 `Hack 10`（非主题关键）
- `noto-fonts-cjk`：fontconfig 中宋体之后的衬线回退
- `sound-theme-freedesktop`：GTK 的 `ocean` 音效主题（非主题关键）

SDDM 主题还引用系统自带的 `org.kde.breeze.components`
（`/usr/share/sddm/themes/breeze`，由 `plasma-workspace` 提供），请勿删除该目录。

## 五、重要说明 / 已知差异

1. **字体**：只备份了主题实际使用的 SimSun（`simsun.ttc`、`simsunb.ttf`）。
   原来 `~/.local/share/fonts/windows-zh-cn/` 里的微软雅黑、黑体、楷体、仿宋、
   等线等约 121 MB 字体没有打包；需要的话请从旧系统手动复制整个目录。
   SimSun 为微软版权字体，这里仅作个人系统备份，请勿分发。
2. **图标**：`Gruvbox-Plus-Light` 的 `index.theme` 继承
   `Gruvbox-Plus-Dark,breeze,hicolor`，所以 Dark 主题也一起打包，否则缺失图标
   会回退成 Breeze，观感会变。
3. **窗口装饰**：`kwinrc` 里记的是 `Breeze 微风`，这是系统 Breeze 插件的
   本地化名称，不需要额外主题文件。若新系统 locale 不同、KWin 找不到该名字，
   会自动回退到 Breeze，视觉效果相同。
4. **全局主题**：当前没有启用任何 Look-and-Feel 包，`kdeglobals` 里也没有
   `LookAndFeelPackage`，所以脚本只逐项恢复组件，不会套用全局主题。
5. **壁纸**：桌面壁纸用的是 Kite 壁纸包。`plasmashellrc` 里另有一个
   Bigscreen 首页组件的 `SafeLanding` 幻灯片配置，那不是当前桌面壁纸，
   未纳入恢复；原始值保存在 `reference/plasmashellrc`。
6. **没有备份的内容**：面板布局与插件、桌面图标及其位置、屏幕缩放/旋转、
   KWin 特效、键盘快捷键、其他已安装但未使用的主题、登录头像、GRUB 超时/
   内核参数/启动项（只恢复主题和图形分辨率）等。
   这些不属于“颜色与主题”，换机后按需重新设置。
7. **恢复后可改回**：如果以后想统一 GTK 外观，可把
   `~/.config/gtk-4.0/settings.ini` 的 `gtk-theme-name` 改成
   `gtk-dark-keyitdev`，并用 `gsettings set org.gnome.desktop.interface
   gtk-theme 'gtk-dark-keyitdev'` 同步 dconf；当前备份保留的是原混合状态。
8. **dconf**：脚本只恢复 `/org/gnome/desktop/interface/`，不会清空其他 dconf 键。
9. **GRUB 主题**：快照时 `GRUB_THEME` 指向
   `/usr/share/grub/themes/catppuccin-mocha-grub-theme/theme.txt`。为了让独立
   `/boot` 分区或加密根分区也能读到主题，`install.sh` 会把主题安装到
   `/boot/grub/themes/catppuccin-mocha-grub-theme/` 并指向该路径，视觉效果相同。
   脚本只修改 `GRUB_THEME`、`GRUB_GFXMODE`、`GRUB_GFXPAYLOAD_LINUX` 三项，
   不动内核参数、超时、终端和启动项；随后运行
   `grub-mkconfig -o /boot/grub/grub.cfg`。如果当前引导器是 systemd-boot，
   脚本会自动跳过；如果 `/etc/default/grub` 显式设置了
   `GRUB_TERMINAL_OUTPUT=console`，图形主题不会显示，脚本会给出警告。
   非 Arch 的 GRUB 配置路径（例如 `/boot/grub2`）不在支持范围内。
10. **zsh / oh-my-zsh**：主题为 oh-my-zsh 内置的 `nicoulaj`，插件为
    `git`（内置）、`zsh-autosuggestions`（v0.7.1）和
    `zsh-syntax-highlighting`（0.8.1-dev），后两个随备份包放在
    `assets/zsh/plugins/`（已去掉 `.git`）。`install.sh` 只在
    `~/.oh-my-zsh` 缺失时用 `git clone --depth=1` 安装官方 oh-my-zsh，
    已存在则保留。`config/zsh/.zshrc` 原样备份，其中的
    `/home/puppy/flutter/bin`、nvm 和 `~/.venv` 等路径与用户名相关，
    换用户名后可自行修改。脚本不会自动执行 `chsh`，如果需要把默认 shell
    改成 zsh，请手动运行 `chsh -s /usr/bin/zsh` 并重新登录。
11. **fcitx5 主题**：备份了 `OriDark`（默认黑色）、`OriLight`、`OriTransparent`
    三个主题和 `classicui.conf`（`UseDarkTheme=True`、`Theme=OriDark`、
    `DarkTheme=OriDark`）。脚本只恢复主题和经典界面配置，不安装 fcitx5
    本体，也不备份 `profile`、拼音词库等其他输入法配置；旧的
    `classicui.conf` 会被移动到备份目录。

## 六、回滚

如果恢复后想退回原来的外观：

1. 用户配置备份在 `~/.local/state/plasma-theme-backup/<时间戳>/home/...`，
   把对应文件/目录拷回原位置即可。
2. 系统级备份在 `/var/backups/plasma-theme-backup/<时间戳>/`：
   - SDDM 旧主题：用 sudo 拷回 `/usr/share/sddm/themes/`，并改回
     `/etc/sddm.conf.d/kde_settings.conf` 的 `[Theme] Current`。
   - GRUB 旧主题和旧 `grub.cfg`：拷回 `/boot/grub/themes/` 和
     `/boot/grub/grub.cfg`；`/etc/default/grub` 的原始文件备份在用户备份目录，
     恢复后运行 `sudo grub-mkconfig -o /boot/grub/grub.cfg`。
3. 注销/重新登录，或手动用“系统设置 → 颜色和主题”重新选择。

## 七、来源与许可

- **WhiteSur-dark**：Vince Liuice，WhiteSur KDE 主题（GPL-3.0）
  <https://github.com/vinceliuice/WhiteSur-kde>
- **Gruvbox Plus Icon Pack**（GPL-3.0）
  <https://github.com/SylEleuth/gruvbox-plus-icon-pack>
- **Bibata Cursor**：ful1e5（MIT）
  <https://github.com/ful1e5/Bibata_Cursor>
- **Apple-Sequoia-v1.Plasma6**：zayronxio（metadata 标注 GPL-3.0）
- **Catppuccin GRUB Theme**（Mocha）：<https://github.com/catppuccin/grub>
- **Kite** 壁纸：KDE Plasma 自带壁纸（plasma-workspace）
- **YabaiLightly** 配色方案、**gtk-dark-keyitdev** GTK 主题：本机已有文件，
  打包时未找到明确的上游信息
- **SimSun / 宋体**：© Microsoft，仅作个人备份
- **zsh-autosuggestions**：Thiago de Arruda / Eric Freese（MIT）
  <https://github.com/zsh-users/zsh-autosuggestions>
- **zsh-syntax-highlighting**：zsh-syntax-highlighting contributors（BSD-3-Clause）
  <https://github.com/zsh-users/zsh-syntax-highlighting>
- **Oh My Zsh**：<https://github.com/ohmyzsh/ohmyzsh>（MIT），由脚本在缺失时克隆
- **fcitx5 Ori 主题（OriDark / OriLight / OriTransparent）**：Reverier，
  本机已有文件（见各主题 `theme.conf`），打包时未找到明确的上游信息

打包内容仅用于在同一用户的新系统上恢复外观，请遵守各组件的许可证，
不要公开分发包含微软字体或他人主题的压缩包。
