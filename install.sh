#!/bin/bash

# ============================================
# OpenClaw 一键安装脚本 (macOS / Linux)
# ============================================
#
# 功能：自动检测系统环境，安装所需依赖，完成 OpenClaw 部署
# 支持：macOS, Linux (Ubuntu/Debian/Fedora/Arch等), WSL
#
# 使用方法：
#   ./install.sh              # 正常安装
#   ./install.sh --dry-run    # 预览安装步骤
#   ./install.sh --no-onboard # 跳过新手引导
#   ./install.sh --help       # 显示帮助
#
# ============================================

set -e

# 获取脚本目录
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="$SCRIPT_DIR/lib"

# 加载函数库
source "$LIB_DIR/common.sh"
source "$LIB_DIR/node-installer.sh"

# ============================================
# 配置
# ============================================

OPENCLAW_INSTALL_URL="https://openclaw.ai/install.sh"
NODE_MIN_VERSION="22"
VERSION="1.0.0"

# 命令行参数
DRY_RUN=false
NO_ONBOARD=false
VERBOSE=false

# ============================================
# 解析命令行参数
# ============================================

parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            --dry-run)
                DRY_RUN=true
                shift
                ;;
            --no-onboard)
                NO_ONBOARD=true
                shift
                ;;
            --verbose|-v)
                VERBOSE=true
                shift
                ;;
            --help|-h)
                show_help
                exit 0
                ;;
            --version)
                echo "openclaw-installer v$VERSION"
                exit 0
                ;;
            *)
                log_error "未知参数: $1"
                show_help
                exit 1
                ;;
        esac
    done
}

show_help() {
    cat << EOF
OpenClaw 一键安装脚本 v$VERSION

用法: $0 [选项]

选项:
  --dry-run      预览安装步骤, 不执行实际操作
  --no-onboard   跳过新手引导 (onboard)
  --verbose, -v  显示详细输出
  --help, -h     显示此帮助信息
  --version      显示版本号

示例:
  $0                    # 正常安装
  $0 --dry-run          # 预览安装步骤
  $0 --no-onboard       # 安装但跳过新手引导

更多信息: https://docs.openclaw.ai/
EOF
}

# ============================================
# 显示 Banner
# ============================================

show_banner() {
    echo -e "${CYAN}"
    cat << "EOF"

   ____                  _____          __
  / __ \____ _(_) /_____ / ___/__  ___  / /__  ____
 / /_/ / __ `/_  // __ \\__ \/ _ \/ _ \/ / _ \/ __ \
/ ____/ /_/ /_  // /_/ /__/ /  __/  __/ /  __/ /_/ /
/_/    \__,_/ /___\____/____/\___/\___/_/\___/ .___/
                                            /_/
EOF
    echo -e "${NC}"
    echo -e "  一键安装脚本 v${VERSION}"
    echo -e "  支持系统: macOS, Linux, WSL"
    echo -e "  核心依赖: Node.js >= ${NODE_MIN_VERSION}"
    echo ""

    if [[ "$DRY_RUN" == true ]]; then
        echo -e "${YELLOW}[DRY-RUN 模式] 只显示将要执行的操作${NC}"
        echo ""
    fi
}

# ============================================
# 系统环境检测
# ============================================

check_system() {
    log_step "系统环境检测"

    local os=$(detect_os)

    case $os in
        macos)
            local macos_version=$(sw_vers -productVersion 2>/dev/null || echo '未知版本')
            log_success "操作系统: macOS $macos_version"
            log_info "架构: $(uname -m)"
            ;;
        linux)
            if is_wsl; then
                log_success "操作系统: Linux (WSL)"
                local wsl_version=$(cat /proc/version 2>/dev/null | grep -oP '(?<=WSL )[0-9]+' || echo "未知")
                log_info "WSL 版本: $wsl_version"
            else
                local distro=$(detect_linux_distro)
                log_success "操作系统: Linux ($distro)"
            fi
            log_info "架构: $(uname -m)"
            ;;
        windows)
            log_error "检测到 Windows 原生环境"
            log_info "请使用以下方式之一:"
            log_info "  1. 运行 install.ps1 (PowerShell)"
            log_info "  2. 在 WSL 中运行此脚本"
            exit 1
            ;;
        *)
            log_error "未知操作系统: $OSTYPE"
            exit 1
            ;;
    esac

    # 检测包管理器
    local pkg_manager=$(detect_package_manager)
    if [[ "$pkg_manager" != "none" ]]; then
        log_info "包管理器: $pkg_manager"
    fi

    # 检测 curl/wget
    if command_exists curl; then
        log_info "下载工具: curl"
    elif command_exists wget; then
        log_info "下载工具: wget"
    else
        log_warn "未检测到 curl 或 wget"
    fi

    echo ""
}

# ============================================
# 安装 OpenClaw
# ============================================

install_openclaw() {
    log_step "安装 OpenClaw"

    if [[ "$DRY_RUN" == true ]]; then
        log_info "[DRY-RUN] 将执行: curl -fsSL $OPENCLAW_INSTALL_URL | bash"
        return 0
    fi

    log_info "正在从官方源下载安装脚本..."

    # 设置环境变量避免 sharp 构建问题
    export SHARP_IGNORE_GLOBAL_LIBVIPS=1

    # 使用官方安装脚本
    if curl -fsSL "$OPENCLAW_INSTALL_URL" | bash; then
        log_success "OpenClaw CLI 安装成功"
    else
        log_error "OpenClaw 安装失败"
        log_info "尝试手动安装..."
        manual_install_openclaw
    fi
}

# 手动安装（备用方案）
manual_install_openclaw() {
    log_info "执行手动安装..."

    # 设置环境变量避免 sharp 构建问题
    export SHARP_IGNORE_GLOBAL_LIBVIPS=1

    # 全局安装
    if npm install -g openclaw@latest; then
        log_success "OpenClaw 手动安装成功"
    else
        log_error "手动安装失败"
        exit 1
    fi
}

# ============================================
# 配置 PATH
# ============================================

configure_path() {
    log_step "配置 PATH 环境变量"

    if [[ "$DRY_RUN" == true ]]; then
        log_info "[DRY-RUN] 将检查并配置 npm 全局目录到 PATH"
        return 0
    fi

    local npm_prefix=$(npm prefix -g 2>/dev/null)
    local npm_bin="$npm_prefix/bin"

    # macOS/Linux 都检查 bin 目录
    if [[ ":$PATH:" != *":$npm_bin:"* ]]; then
        log_info "正在添加 npm 全局目录到 PATH..."

        local shell_rc=""
        if [[ "$SHELL" == */zsh ]]; then
            shell_rc="$HOME/.zshrc"
        elif [[ "$SHELL" == */bash ]]; then
            shell_rc="$HOME/.bashrc"
        fi

        if [[ -n "$shell_rc" ]]; then
            # 检查是否已经添加过
            if ! grep -q "npm prefix -g" "$shell_rc" 2>/dev/null; then
                echo "" >> "$shell_rc"
                echo "# OpenClaw - npm global bin" >> "$shell_rc"
                echo "export PATH=\"\$(npm prefix -g)/bin:\$PATH\"" >> "$shell_rc"
                log_info "已添加到 $shell_rc"
            fi

            # 立即生效
            export PATH="$npm_bin:$PATH"
        fi
    else
        log_success "PATH 配置正确"
    fi
}

# ============================================
# 运行新手引导
# ============================================

run_onboard() {
    log_step "运行 OpenClaw 新手引导"

    if [[ "$DRY_RUN" == true ]]; then
        log_info "[DRY-RUN] 将执行: openclaw onboard --install-daemon"
        return 0
    fi

    # 刷新命令缓存
    hash -r 2>/dev/null || true

    if command_exists openclaw; then
        log_info "正在启动新手引导 (onboard)..."
        log_info "这将安装后台服务并完成初始化配置"
        echo ""

        if openclaw onboard --install-daemon; then
            log_success "新手引导完成"
        else
            log_warn "新手引导可能需要手动完成"
            log_info "请稍后运行: openclaw onboard --install-daemon"
        fi
    else
        log_warn "找不到 openclaw 命令"
        log_info "请重启终端后运行: openclaw onboard --install-daemon"
    fi
}

# ============================================
# 验证安装
# ============================================

verify_installation() {
    log_step "验证安装"

    if [[ "$DRY_RUN" == true ]]; then
        log_info "[DRY-RUN] 将验证 Node.js, npm 和 OpenClaw 安装"
        return 0
    fi

    echo ""
    local all_ok=true

    # 检查 Node.js
    if command_exists node; then
        local node_version=$(node -v)
        log_success "Node.js: $node_version"
    else
        log_error "Node.js: 未找到"
        all_ok=false
    fi

    # 检查 npm
    if command_exists npm; then
        local npm_version=$(npm -v)
        log_success "npm: $npm_version"
    else
        log_error "npm: 未找到"
        all_ok=false
    fi

    # 检查 OpenClaw
    if command_exists openclaw; then
        log_success "OpenClaw CLI: 已安装"

        echo ""
        log_info "运行 openclaw doctor 检查环境..."
        openclaw doctor 2>/dev/null || true
    else
        log_warn "OpenClaw: 未在 PATH 中找到"
        log_info "请重启终端或运行: source ~/.zshrc (或 ~/.bashrc)"
        all_ok=false
    fi

    echo ""
    return 0
}

# ============================================
# 显示完成信息
# ============================================

show_complete() {
    echo ""
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}         OpenClaw 安装完成!${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""

    if [[ "$DRY_RUN" == true ]]; then
        echo -e "${YELLOW}这是 DRY-RUN 模式, 没有执行实际安装${NC}"
        echo -e "${YELLOW}移除 --dry-run 参数以执行实际安装${NC}"
        echo ""
        return
    fi

    echo "常用命令:"
    echo ""
    echo "  openclaw dashboard    打开仪表板"
    echo "  openclaw status       查看状态"
    echo "  openclaw health       健康检查"
    echo "  openclaw doctor       诊断问题"
    echo "  openclaw --help       查看帮助"
    echo ""

    if [[ "$NO_ONBOARD" == true ]]; then
        echo -e "${YELLOW}提示: 已跳过新手引导, 稍后请运行:${NC}"
        echo "  openclaw onboard --install-daemon"
    fi

    echo ""
    echo -e "${CYAN}提示: 如果 openclaw 命令不可用, 请重启终端${NC}"
    echo ""
}

# ============================================
# 主函数
# ============================================

main() {
    # 解析参数
    parse_args "$@"

    # 显示 Banner
    show_banner

    # 1. 检测系统
    check_system

    # 2. 检查并安装 Node.js
    if [[ "$DRY_RUN" == true ]]; then
        log_step "检查 Node.js 环境"
        log_info "[DRY-RUN] 将检查并安装 Node.js >= $NODE_MIN_VERSION"
    else
        check_and_install_node
        if [[ $? -ne 0 ]]; then
            log_error "Node.js 安装失败, 无法继续"
            exit 1
        fi
    fi

    # 3. 配置 PATH
    configure_path

    # 4. 安装 OpenClaw
    install_openclaw

    # 5. 验证安装
    verify_installation

    # 6. 询问是否运行新手引导
    if [[ "$NO_ONBOARD" != true ]]; then
        if [[ "$DRY_RUN" != true ]]; then
            echo ""
            if confirm "是否运行新手引导 (onboard)? 这将安装后台服务" "y"; then
                run_onboard
            else
                log_info "跳过新手引导, 稍后可运行: openclaw onboard --install-daemon"
            fi
        fi
    fi

    # 7. 显示完成信息
    show_complete
}

# 运行主函数
main "$@"
