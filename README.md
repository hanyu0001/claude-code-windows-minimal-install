# Claude Code Windows 一键极简安装

这是一个面向 Windows 用户的 Claude Code 安装脚本仓库，目标是尽量减少环境折腾，让你在一台普通 Windows 电脑上更快跑起来。

这个仓库把文章里的脚本单独整理成可托管、可审查、可复用的 GitHub 项目，方便直接下载、查看和二次修改。

## 适合谁

- 想在 Windows 上快速安装 Claude Code 的用户
- 不想手动折腾 `Node.js`、`npm`、`Git`、环境变量的用户
- 希望走国内镜像和代理配置的用户

## 这个脚本会做什么

- 检查并安装 `winget`
- 自动安装 Node.js LTS
- 自动安装 Git for Windows
- 如果 `winget` 拉取 Git 失败，自动回退到国内镜像下载安装包
- 将 npm registry 切到 `npmmirror`
- 全局安装 `@anthropic-ai/claude-code`
- 写入 Claude Code 所需环境变量
- 写入 `~/.claude.json`，跳过首次 onboarding
- 禁用 `claude.ps1`，优先使用 `claude.cmd`
- 最后输出 `node`、`npm`、`claude` 的版本用于验证安装结果

## 默认配置

脚本默认使用以下配置：

- `ANTHROPIC_BASE_URL`: `https://coding.dashscope.aliyuncs.com/apps/anthropic`
- `ANTHROPIC_MODEL`: `kimi-k2.5`

如果你有自己的中转地址、兼容接口或者其他模型，可以直接修改 `install-claude-code.ps1` 顶部的 `$BASE_URL` 和 `$MODEL`。

## 使用方法

### 方式一：运行时输入 API Key

1. 用管理员身份打开 PowerShell
2. 进入当前仓库目录
3. 执行下面的命令
4. 根据提示输入你的 API Key

```powershell
Set-ExecutionPolicy Bypass -Scope Process -Force
.\install-claude-code.ps1
```

### 方式二：先在当前会话写入环境变量

如果你不想在运行时交互输入，也可以先设置环境变量：

```powershell
$env:ANTHROPIC_API_KEY = "your-api-key"
.\install-claude-code.ps1
```

安装完成后，关闭当前 PowerShell，重新打开一个新窗口，再执行：

```powershell
claude --version
claude
```

## 如何切换模型或代理

这套脚本主要通过用户环境变量控制 Claude Code 使用的接口地址、模型和 API Key。

### 临时切换当前会话

如果你只是想在当前 PowerShell 窗口里临时切换，可以直接执行：

```powershell
$env:ANTHROPIC_MODEL = "你的新模型名"
$env:ANTHROPIC_BASE_URL = "你的新接口地址"
$env:ANTHROPIC_API_KEY = "你的新APIKey"
```

这种方式只对当前窗口生效，关掉 PowerShell 就失效。

### 永久修改当前用户配置

如果你想永久修改，直接在 PowerShell 命令行执行：

```powershell
[Environment]::SetEnvironmentVariable("ANTHROPIC_MODEL", "你的新模型名", "User")
[Environment]::SetEnvironmentVariable("ANTHROPIC_BASE_URL", "你的新接口地址", "User")
[Environment]::SetEnvironmentVariable("ANTHROPIC_API_KEY", "你的新APIKey", "User")
```

执行完成后：

1. 关闭当前 PowerShell
2. 重新打开一个新窗口
3. 再运行 `claude`

你也可以先检查是否已经写入成功：

```powershell
echo $env:ANTHROPIC_MODEL
echo $env:ANTHROPIC_BASE_URL
echo $env:ANTHROPIC_API_KEY
```

## 注意事项

- 这个脚本需要管理员权限，因为会安装系统软件
- 如果你之前手动装过 Node.js、Git 或旧版 Claude Code，且环境已经比较乱，建议先清理旧环境再运行
- Git 安装回退到国内镜像时，下载可能会卡几十秒到几分钟，窗口不要关闭
- 运行任何自动化安装脚本前，建议先自己通读一遍源码

## 安全说明

- 不要把真实 API Key 写进仓库后再提交到 GitHub
- 当前脚本会优先读取 `ANTHROPIC_API_KEY`，如果没有再提示你手动输入
- 如果你 fork 这个仓库，推送前先检查是否误提交了敏感信息

## 文件说明

- `install-claude-code.ps1`：安装脚本主体
- `README.md`：项目说明文档
- `LICENSE`：MIT 开源许可证
- `.gitignore`：本地无关文件忽略规则

## 开源协议

本项目使用 `MIT` 许可证。
