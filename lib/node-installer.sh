#!/bin/bash

# ============================================
# OpenClaw 一键安装 - Node.js 安装模块
# ============================================

source "$(dirname "$0")/common.sh"

# Node.js 最低版本要求
NODE_MIN_VERSION="22"

# ============================================
# 检测 Node.js 版本管理器
# ============================================

detect_node_manager() {
    # 检查 nvm
    if [ -d "$HOME/.nvm" ] || [ -n "$NVM_DIR" ]; then
        echo "nvm"
        return
    fi

    # 检查 fnm
    if command_exists fnm; then
        echo "fnm"
        return
    fi

    # 检查 n
    if command_exists n; then
        echo "n"
        return
    fi

    # 检查 volta
    if command_exists volta; then
        echo "volta"
        return
    fi

    echo "none"
}

# 使用版本管理器安装 Node.js
install_via_manager() {
    local manager=$(detect_node_manager)

    case $manager in
        nvm)
            log_info "检测到 nvm, 正在安装 Node.js 22..."

            # 加载 nvm
            export NVM_DIR="$HOME/.nvm"
            [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"

            nvm install 22
            nvm use 22
            nvm alias default 22
            return 0
            ;;
        fnm)
            log_info "检测到 fnm, 正在安装 Node.js 22..."
            fnm install 22
            fnm use 22
            fnm default 22
            return 0
            ;;
        n)
            log_info "检测到 n, 正在安装 Node.js 22..."
            n 22
            return 0
            ;;
        volta)
            log_info "检测到 volta, 正在安装 Node.js 22..."
            volta install node@22
            return 0
            ;;
    esac

    return 1
}

# ============================================
# macOS Node.js 安装
# ============================================

install_node_macos() {
    log_step "在 macOS 上安装 Node.js"

    # 先尝试使用版本管理器
    if install_via_manager; then
        verify_node_install
        return $?
    fi

    # 检查 Homebrew
    if ! command_exists brew; then
        log_info "正在安装 Homebrew..."
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

        # 添加到PATH
        if [[ $(uname -m) == 'arm64' ]]; then
            eval "$(/opt/homebrew/bin/brew shellenv)"
            # 永久添加
            if [[ "$SHELL" == */zsh ]]; then
                echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> "$HOME/.zprofile"
            fi
        else
            eval "$(/usr/local/bin/brew shellenv)"
        fi
    fi

    # 使用 Homebrew 安装 Node.js
    log_info "正在通过 Homebrew 安装 Node.js..."

    # 尝试安装 node@22, 如果失败则安装 node
    if brew install node@22 2>/dev/null; then
        log_success "已安装 node@22"
    else
        log_info "安装最新版 Node.js..."
        brew install node
    fi

    # 验证安装
    verify_node_install
}

# ============================================
# Linux Node.js 安装
# ============================================

install_node_linux() {
    log_step "在 Linux 上安装 Node.js"

    # 先尝试使用版本管理器
    if install_via_manager; then
        verify_node_install
        return $?
    fi

    local distro=$(detect_linux_distro)
    log_info "检测到发行版: $distro"

    case $distro in
        ubuntu|debian|linuxmint|pop)
            install_node_debian
            ;;
        fedora|rhel|centos|rocky|almalinux)
            install_node_rhel
            ;;
        arch|manjaro|endeavouros)
            install_node_arch
            ;;
        opensuse*|sles)
            install_node_suse
            ;;
        *)
            # 使用 nvm 作为后备方案
            log_info "未知发行版, 使用 nvm 安装..."
            install_node_nvm
            ;;
    esac
}

# Debian/Ubuntu 系
install_node_debian() {
    log_info "使用 NodeSource 仓库安装 Node.js..."

    # 安装 curl 和 ca-certificates
    if ! command_exists curl; then
        sudo apt-get update
        sudo apt-get install -y curl ca-certificates gnupg
    fi

    # 创建 keyrings 目录
    sudo mkdir -p /etc/apt/keyrings

    # 添加 NodeSource GPG key
    curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key | sudo gpg --dearmor -o /etc/apt/keyrings/nodesource.gpg

    # 添加 NodeSource 仓库
    echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_22.x nodistro main" | sudo tee /etc/apt/sources.list.d/nodesource.list

    # 更新并安装
    sudo apt-get update
    sudo apt-get install -y nodejs

    # 验证
    verify_node_install
}

# RHEL/Fedora/CentOS 系
install_node_rhel() {
    log_info "使用 NodeSource 仓库安装 Node.js..."

    # 安装 curl
    if ! command_exists curl; then
        if command_exists dnf; then
            sudo dnf install -y curl
        else
            sudo yum install -y curl
        fi
    fi

    # 添加 NodeSource 仓库 (新版方式)
    curl -fsSL https://rpm.nodesource.com/pub_22.x/nodistro/repo/nodesource-release-nodistro-1.noarch.rpm | sudo rpm -i -

    # 安装 Node.js
    if command_exists dnf; then
        sudo dnf install -y nodejs
    else
        sudo yum install -y nodejs
    fi

    # 验证
    verify_node_install
}

# Arch Linux 系
install_node_arch() {
    log_info "使用 pacman 安装 Node.js..."
    sudo pacman -Sy --noconfirm nodejs npm
    verify_node_install
}

# openSUSE 系
install_node_suse() {
    log_info "使用 zypper 安装 Node.js..."
    sudo zypper install -y nodejs20
    verify_node_install
}

# ============================================
# 使用 nvm 安装 (通用后备方案)
# ============================================

install_node_nvm() {
    log_info "使用 nvm 安装 Node.js..."

    # 安装 nvm
    if [ ! -d "$HOME/.nvm" ]; then
        log_info "正在安装 nvm..."
        curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.1/install.sh | bash
    fi

    # 加载 nvm
    export NVM_DIR="$HOME/.nvm"
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
    [ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"

    # 安装 Node.js 22
    nvm install 22
    nvm use 22
    nvm alias default 22

    # 验证
    verify_node_install
}

# ============================================
# 验证 Node.js 安装
# ============================================

verify_node_install() {
    # 重新加载环境
    hash -r 2>/dev/null || true

    local version=$(get_node_version)

    if version_ge "$version" "$NODE_MIN_VERSION"; then
        log_success "Node.js v$version 安装成功!"
        log_info "npm 版本: $(npm -v 2>/dev/null)"
        return 0
    else
        log_error "Node.js 版本不满足要求: v$version (需要 >= $NODE_MIN_VERSION)"
        return 1
    fi
}

# ============================================
# 检查并安装 Node.js (主入口)
# ============================================

check_and_install_node() {
    local os=$(detect_os)
    local current_version=$(get_node_version)

    log_step "检查 Node.js 环境"

    # 显示当前状态
    if [[ "$current_version" != "0" ]]; then
        log_info "当前 Node.js 版本: v$current_version"
    else
        log_info "未检测到 Node.js"
    fi

    # 检测版本管理器
    local manager=$(detect_node_manager)
    if [[ "$manager" != "none" ]]; then
        log_info "检测到 Node.js 版本管理器: $manager"
    fi

    # 检查版本是否满足要求
    if version_ge "$current_version" "$NODE_MIN_VERSION"; then
        log_success "Node.js v$current_version 满足要求 (>= $NODE_MIN_VERSION)"
        return 0
    fi

    # 需要安装或升级
    if [[ "$current_version" != "0" ]]; then
        log_warn "需要升级 Node.js 到版本 >= $NODE_MIN_VERSION"
    else
        log_info "需要安装 Node.js >= $NODE_MIN_VERSION"
    fi

    # 根据操作系统安装
    case $os in
        macos)
            install_node_macos
            ;;
        linux)
            if is_wsl; then
                log_info "检测到 WSL 环境"
            fi
            install_node_linux
            ;;
        *)
            log_error "不支持的操作系统: $os"
            return 1
            ;;
    esac
}

# 如果直接运行此脚本
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    check_and_install_node
fi
