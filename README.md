# OpenClaw 一键安装工具

自动检测系统环境，安装所需依赖，完成 OpenClaw 部署的一键安装脚本。

## 支持系统

| 系统 | 支持状态 | 备注 |
|------|---------|------|
| macOS | ✅ 完全支持 | 使用 Homebrew 安装依赖 |
| Linux (Ubuntu/Debian) | ✅ 完全支持 | 使用 apt/NodeSource |
| Linux (Fedora/RHEL) | ✅ 完全支持 | 使用 dnf/yum |
| Linux (Arch) | ✅ 完全支持 | 使用 pacman |
| Windows (WSL2) | ✅ 推荐 | 最佳兼容性 |
| Windows (原生) | ⚠️ 有限支持 | 建议使用 WSL2 |

## 系统要求

- **Node.js >= 22** (脚本会自动安装)
- macOS / Linux / Windows WSL2

## 快速开始

### macOS / Linux

```bash
# 方法1: 直接运行
./install.sh

# 方法2: 从网络安装 (需要先上传到服务器)
curl -fsSL https://your-domain/install.sh | bash
```

### Windows

**方法1: 双击运行**
```
双击 install.bat 文件
```

**方法2: PowerShell**
```powershell
# 直接运行
.\install.ps1

# 或从网络安装
iwr -useb https://your-domain/install.ps1 | iex
```

## 安装流程

脚本会自动执行以下步骤：

```
1. 检测操作系统和架构
2. 检测/安装 Node.js (>= 22)
3. 配置 PATH 环境变量
4. 下载并安装 OpenClaw
5. 运行新手引导 (onboard)
6. 验证安装结果
```

## 安装后

安装完成后，可以使用以下命令：

```bash
openclaw dashboard    # 打开仪表板
openclaw status       # 查看状态
openclaw health       # 健康检查
openclaw doctor       # 诊断问题
openclaw --help       # 查看帮助
```

## 命令行参数

### macOS / Linux (install.sh)

```bash
./install.sh --help
```

### Windows PowerShell (install.ps1)

```powershell
.\install.ps1 -SkipWSL    # 跳过 WSL 检测，使用原生模式
.\install.ps1 -Force      # 强制重新安装
```

## 常见问题

### Q: `openclaw` 命令找不到

**解决方案：** 重启终端或重新加载配置：

```bash
# macOS / Linux
source ~/.zshrc   # 如果使用 zsh
source ~/.bashrc  # 如果使用 bash

# Windows
# 关闭并重新打开 PowerShell
```

### Q: Node.js 安装失败

**macOS:**
```bash
# 手动安装 Homebrew
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
brew install node@22
```

**Linux (Ubuntu/Debian):**
```bash
curl -fsSL https://deb.nodesource.com/setup_22.x | sudo -E bash -
sudo apt-get install -y nodejs
```

**Windows:**
```powershell
# 使用 winget
winget install OpenJS.NodeJS.LTS
```

### Q: Windows 上 WSL 安装问题

```powershell
# 手动安装 WSL
wsl --install

# 安装完成后重启电脑，然后重新运行安装脚本
```

### Q: sharp 安装失败

脚本已自动设置 `SHARP_IGNORE_GLOBAL_LIBVIPS=1` 环境变量来避免此问题。如果仍然失败：

```bash
npm install -g node-gyp
npm install -g openclaw@latest
```

## 文件结构

```
openclaw一键安装/
├── install.sh              # macOS/Linux 主安装脚本
├── install.ps1             # Windows PowerShell 脚本
├── install.bat             # Windows 批处理入口
├── lib/
│   ├── common.sh           # 通用函数库
│   └── node-installer.sh   # Node.js 安装模块
└── README.md
```

## 相关链接

- [OpenClaw 官方文档](https://docs.openclaw.ai/)
- [OpenClaw GitHub](https://github.com/openclaw/openclaw)

## 许可证

MIT License
