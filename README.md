# AquaCloud Codex Setup for CC Switch

Clean Windows setup packages for importing AquaCloud as a disabled Codex supplier in CC Switch.

中文说明见下方。

## Downloads

Use the ZIP package that matches your preferred language:

- English: [Download latest EN package](https://github.com/PH110110/CC-Swtich-Codex--/releases/latest/download/aquacloud-codex-setup-windows-en-v1.0.0.zip)
- 中文：[下载最新版中文包](https://github.com/PH110110/CC-Swtich-Codex--/releases/latest/download/aquacloud-codex-setup-windows-zh-CN-v1.0.0.zip)

Each ZIP contains a local setup UI, a default `.cmd` launcher, and a fallback `.bat` launcher.

## Before You Start

Install and open CC Switch once before running this setup package.

- CC Switch website: https://ccswitch.io/en/
- CC Switch GitHub Releases: https://github.com/farion1231/cc-switch/releases

For Windows, download the latest `CC-Switch-v{version}-Windows.msi` from the CC Switch Releases page.

## How It Works

1. Extract the full ZIP package to a normal folder.
2. Run `AquaCloud-Codex-Setup.cmd`.
3. Paste your AquaCloud API key and verify the connection.
4. Click `Import disabled supplier`.
5. Confirm the AquaCloud Codex provider import in CC Switch.
6. Manually enable AquaCloud in CC Switch only when you are ready to switch Codex.

The import uses `enabled=false`. It does not automatically switch Codex and does not directly edit live Codex configuration.

## Safety

This package does not:

- Store your AquaCloud API key in its own files.
- Import SQL files.
- Write the CC Switch database directly.
- Write Codex configuration directly.
- Register URL protocol handlers.
- Change system proxy settings.
- Change global environment variables.
- Auto-enable the AquaCloud provider.
- Select `OpenAI Official`.

If `AquaCloud-Codex-Setup.cmd` does nothing on a Windows computer, try `AquaCloud-Codex-Setup.bat` from the same extracted folder.

---

# AquaCloud Codex CC Switch 配置包

这是一个 Windows 纯净配置包，用于把 AquaCloud 导入为 CC Switch 里的“未启用” Codex 供应商。

## 下载

按语言选择对应 ZIP：

- 英文版：[Download latest EN package](https://github.com/PH110110/CC-Swtich-Codex--/releases/latest/download/aquacloud-codex-setup-windows-en-v1.0.0.zip)
- 中文版：[下载最新版中文包](https://github.com/PH110110/CC-Swtich-Codex--/releases/latest/download/aquacloud-codex-setup-windows-zh-CN-v1.0.0.zip)

每个 ZIP 都包含本地设置界面、默认 `.cmd` 启动器和备用 `.bat` 启动器。

## 使用前

请先安装 CC Switch，并至少成功打开一次。

- CC Switch 官网：https://ccswitch.io/en/
- CC Switch GitHub Releases：https://github.com/farion1231/cc-switch/releases

Windows 用户建议在 CC Switch Releases 页面下载最新的 `CC-Switch-v{version}-Windows.msi`。

## 使用流程

1. 先把整个 ZIP 完整解压到普通文件夹。
2. 运行 `AquaCloud-Codex-Setup.cmd`。
3. 粘贴 AquaCloud API key 并验证连接。
4. 点击 `导入未启用供应商`。
5. 在 CC Switch 中确认 AquaCloud Codex provider 导入。
6. 只有准备切换 Codex 时，再在 CC Switch 中手动启用 AquaCloud。

导入使用 `enabled=false`，不会自动切换 Codex，也不会直接修改当前 Codex 配置。

## 安全边界

这个包不会：

- 把 AquaCloud API key 保存到自己的文件。
- 导入 SQL 文件。
- 直接写 CC Switch 数据库。
- 直接写 Codex 配置。
- 注册 URL 协议处理器。
- 修改系统代理。
- 修改全局环境变量。
- 自动启用 AquaCloud provider。
- 选择 `OpenAI Official`。

如果某台 Windows 双击 `AquaCloud-Codex-Setup.cmd` 没反应，请改用同目录下的 `AquaCloud-Codex-Setup.bat`。
