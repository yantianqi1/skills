#!/bin/bash
# OpenClaw 一键配置脚本
# 适用于新服务器快速部署 OpenClaw + GLM-4.7 + Discord

set -e

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

info() { echo -e "${GREEN}[INFO]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1"; }

# 检查是否为 root
check_root() {
    if [ "$EUID" -ne 0 ]; then
        error "请使用 root 用户运行此脚本"
        exit 1
    fi
}

# 检测系统类型
detect_os() {
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        OS=$ID
        OS_VERSION=$VERSION_ID
    else
        error "无法检测系统类型"
        exit 1
    fi
    info "检测到系统: $OS $OS_VERSION"
}

# 安装 Node.js 和 pnpm
install_nodejs() {
    info "检查 Node.js..."

    if ! command -v node &> /dev/null; then
        info "安装 Node.js..."
        curl -fsSL https://deb.nodesource.com/setup_22.x | bash -
        apt-get install -y nodejs
    fi

    if ! command -v pnpm &> /dev/null; then
        info "安装 pnpm..."
        npm install -g pnpm
    fi

    node --version
    pnpm --version
}

# 安装 OpenClaw
install_openclaw() {
    info "安装 OpenClaw..."

    if [ ! -d ~/openclaw ]; then
        git clone https://github.com/openclaw/openclaw.git ~/openclaw
        cd ~/openclaw
        pnpm install
        pnpm build
    else
        info "OpenClaw 已存在，跳过安装"
    fi
}

# 配置 OpenClaw
configure_openclaw() {
    info "配置 OpenClaw..."

    # 设置 GLM API Key
    if [ -n "$ZAI_API_KEY" ]; then
        info "设置 ZAI_API_KEY..."
        cd ~/openclaw
        pnpm openclaw config set env.ZAI_API_KEY "$ZAI_API_KEY"
    else
        warn "未设置 ZAI_API_KEY 环境变量，跳过 GLM 配置"
    fi

    # 设置默认模型
    if [ -n "$ZAI_API_KEY" ]; then
        info "设置默认模型为 zai/glm-4.7..."
        pnpm openclaw config set agents.defaults.model.primary "zai/glm-4.7"
    fi

    # 设置 LAN 模式
    info "设置 Gateway 为 LAN 模式..."
    pnpm openclaw config set gateway.bind "lan"

    # 生成认证 token
    TOKEN="claw-token-$(head -c 16 /dev/urandom | xxd -p)"
    info "设置认证 token: $TOKEN"
    pnpm openclaw config set gateway.auth.token "$TOKEN"

    # 保存 token 到文件供用户查看
    echo "$TOKEN" > ~/.openclaw/gateway-token.txt
    chmod 600 ~/.openclaw/gateway-token.txt
}

# 配置 Discord
configure_discord() {
    if [ -n "$DISCORD_BOT_TOKEN" ]; then
        info "配置 Discord Bot..."
        cd ~/openclaw
        pnpm openclaw config set channels.discord.enabled "true"
        pnpm openclaw config set channels.discord.token "$DISCORD_BOT_TOKEN"
        info "Discord 配置完成"
    else
        warn "未设置 DISCORD_BOT_TOKEN 环境变量，跳过 Discord 配置"
    fi
}

# 配置防火墙
configure_firewall() {
    info "配置防火墙..."

    if command -v ufw &> /dev/null; then
        ufw allow 18789/tcp
        info "UFW 端口 18789 已开放"
    else
        warn "未检测到 UFW，请手动开放端口 18789/tcp"
    fi
}

# 安装 systemd 服务
install_service() {
    info "安装 systemd 服务..."

    cd ~/openclaw
    pnpm openclaw gateway install --runtime node --force

    # 启用并启动服务
    systemctl --user daemon-reload
    systemctl --user enable openclaw-gateway.service
    systemctl --user start openclaw-gateway.service

    sleep 3

    if systemctl --user is-active --quiet openclaw-gateway.service; then
        info "Gateway 服务已启动"
    else
        error "Gateway 服务启动失败"
        journalctl --user -u openclaw-gateway.service -n 20 --no-pager
    fi
}

# 安装基础工具
install_tools() {
    info "安装基础工具..."

    apt-get update -qq
    apt-get install -y -qq git curl jq ripgrep ffmpeg ufw

    # 安装 GitHub CLI
    if ! command -v gh &> /dev/null; then
        info "安装 GitHub CLI..."
        curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg
        echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | tee /etc/apt/sources.list.d/github-cli.list
        apt-get update -qq
        apt-get install -y gh
    fi

    # 安装 clawhub
    npm install -g clawhub
}

# 显示配置信息
show_info() {
    info ""
    info "=========================================="
    info "  OpenClaw 配置完成！"
    info "=========================================="
    info ""
    info "服务状态:"
    systemctl --user status openclaw-gateway.service --no-pager | head -5
    info ""
    info "端口监听:"
    ss -ltnp | grep 18789 || echo "  端口未监听"
    info ""
    info "Gateway Token:"
    if [ -f ~/.openclaw/gateway-token.txt ]; then
        echo "  $(cat ~/.openclaw/gateway-token.txt)"
    fi
    info ""
    info "访问地址:"
    echo "  ws://$(hostname -I | awk '{print $1}'):18789"
    info ""
    info "常用命令:"
    echo "  查看状态: openclaw gateway status"
    echo "  重启服务: systemctl --user restart openclaw-gateway.service"
    echo "  查看日志: journalctl --user -u openclaw-gateway.service -f"
    info ""
    info "=========================================="
}

# 主函数
main() {
    echo ""
    echo "=========================================="
    echo "  OpenClaw 一键配置脚本"
    echo "=========================================="
    echo ""

    check_root
    detect_os
    install_tools
    install_nodejs
    install_openclaw
    configure_openclaw
    configure_discord
    configure_firewall
    install_service
    show_info
}

main "$@"
