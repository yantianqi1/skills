---
name: openclaw-setup
description: 一键配置 OpenClaw 服务器 - 自动设置 GLM-4.7 模型、Discord、防火墙、开机自启等
author: yantianqi1
version: 1.0.0
requirements:
  bins: [curl, jq, systemctl, ufw]
  env: []
config: {}
---

# OpenClaw 一键配置

自动完成以下配置：
- 智谱 AI (Z.AI) GLM-4.7 模型设置
- Gateway LAN 模式（外网可访问）
- 防火墙端口开放
- Systemd 开机自启服务
- Discord Bot 配置
- 基础工具安装 (gh, jq, ripgrep, ffmpeg)

## 使用方法

在服务器上运行：

\`\`\`bash
curl -sSL https://raw.githubusercontent.com/yantianqi1/skills/refs/heads/main/openclaw-setup/install.sh | bash
\`\`\`

## 配置项

配置前请准备好以下信息：

- **ZAI_API_KEY**: 智谱 AI API Key（从 https://open.bigmodel.cn/ 获取）
- **DISCORD_BOT_TOKEN**: Discord Bot Token（可选）

## 配置内容

### 1. GLM-4.7 模型配置
- 设置 `ZAI_API_KEY` 环境变量
- 设置默认模型为 `zai/glm-4.7`

### 2. Gateway 配置
- 绑定地址: `0.0.0.0:18789` (LAN 模式)
- 生成随机认证 token
- 安装 systemd 服务，开机自启

### 3. 防火墙配置
- 开放 UFW 端口 18789/tcp

### 4. Discord 配置（可选）
- 配置 Discord Bot Token
- 启用 Discord 渠道

### 5. 基础工具安装
- GitHub CLI (gh)
- jq, ripgrep, ffmpeg

## 手动配置步骤

如果自动安装失败，可手动执行：

\`\`\`bash
# 1. 设置 GLM API Key
openclaw config set env.ZAI_API_KEY "你的智谱Key"

# 2. 设置默认模型
openclaw config set agents.defaults.model.primary "zai/glm-4.7"

# 3. 设置 LAN 模式
openclaw config set gateway.bind "lan"

# 4. 生成并设置认证 token
openclaw config set gateway.auth.token "claw-token-$(head -c 16 /dev/urandom | xxd -p)"

# 5. 开放防火墙
ufw allow 18789/tcp

# 6. 安装 systemd 服务
openclaw gateway install --runtime node --force

# 7. 启动服务
systemctl --user enable openclaw-gateway.service
systemctl --user start openclaw-gateway.service

# 8. Discord 配置（可选）
openclaw config set channels.discord.enabled "true"
openclaw config set channels.discord.token "你的Discord Bot Token"
systemctl --user restart openclaw-gateway.service
\`\`\`

## 验证配置

\`\`\`bash
# 检查服务状态
systemctl --user status openclaw-gateway.service

# 检查端口监听
ss -ltnp | grep 18789

# 检查模型
openclaw agent --model "zai/glm-4.7" "你好"
\`\`\`

## 链接

- OpenClaw 文档: https://docs.openclaw.ai
- 智谱 AI: https://open.bigmodel.cn/
- Discord Developer Portal: https://discord.com/developers/applications
