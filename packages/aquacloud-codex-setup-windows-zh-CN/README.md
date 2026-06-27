# AquaCloud Codex CC Switch 配置包

这个包会把 AquaCloud 导入为 CC Switch 里的一个“未启用”的 Codex 自定义供应商。

它不包含 CC Switch。请先从官方来源安装 CC Switch。

## 前置要求

使用这个配置包前，请先安装 CC Switch，并至少成功打开一次。

- 官方网站：https://ccswitch.io/en/
- GitHub Releases：https://github.com/farion1231/cc-switch/releases

Windows 用户请在最新版本里选择其中一种：

- `CC-Switch-v{version}-Windows.msi`：安装版，推荐。
- `CC-Switch-v{version}-Windows-Portable.zip`：便携版。

安装完成后，先启动一次 CC Switch，确认应用能正常打开。这样可以确认 Windows 已经能处理这个配置包使用的 `ccswitch://` 导入链接。

## 三步流程

1. 先把整个 ZIP 压缩包完整解压到普通文件夹，再双击 `AquaCloud-Codex-Setup.cmd`，粘贴 AquaCloud API key，并验证连通性。如果这台 Windows 双击 `.cmd` 没反应，请改用同目录下的 `AquaCloud-Codex-Setup.bat`。
2. 点击 `Import disabled supplier`。
3. 在 CC Switch 里确认导入 Codex provider `AquaCloud`，准备切换 Codex 时再手动启用。

导入时会设置 `enabled=false`，所以这个包不会自动切换 Codex，也不会自动覆盖当前正在使用的 Codex 配置。

## 导入按钮做什么

`Import disabled supplier` 会：

- 先创建本地备份快照。
- 打开 CC Switch 官方 provider 导入确认框。
- 导入名为 `AquaCloud` 的 Codex provider。
- 使用 Base URL `https://apibeta.aquacloud.io/v1`。
- 把你在工具里输入的 API key 交给 CC Switch 保存到该 provider 记录。
- 设置 `enabled=false`。

只有你在 CC Switch 里确认导入后，CC Switch 才会保存这个 provider。只有你手动启用后，它才会成为 Codex 当前供应商。

## 安全边界

这个包不会：

- 注册或修复 `ccswitch://` 协议。
- 导入 SQL 文件。
- 直接写 CC Switch 数据库。
- 直接写 Codex 配置文件。
- 修改系统代理。
- 修改全局环境变量。
- 选择 `OpenAI Official`。
- 自动启用 AquaCloud provider。

导入前，它会在 `%LOCALAPPDATA%\AquaCloud\CodexSetup\backups` 创建本地备份快照。

## 恢复

如果配置尝试出错，重新打开配置窗口，点击 `Restore previous backup`。

## 故障排查

如果点击 `Import disabled supplier` 后没有打开 CC Switch，请确认 CC Switch 已经安装，并且至少成功启动过一次。

如果 Windows 提示找不到 AquaCloud setup script，通常是因为你直接在 ZIP 压缩包预览窗口里运行了 `AquaCloud-Codex-Setup.cmd`。请先完整解压整个 ZIP，再从解压后的文件夹里运行 `.cmd` 文件。

如果双击 `AquaCloud-Codex-Setup.cmd` 完全没反应，可能是这台 Windows 的 `.cmd` 文件关联被改坏了。请先尝试同目录下的 `AquaCloud-Codex-Setup.bat`。如需修复系统关联，可用管理员身份打开命令提示符，执行 `assoc .cmd=cmdfile`。
