# 故障排查

## AquaCloud 连接失败

请检查：

- API key 是否完整。
- key 是否属于你要使用的 AquaCloud 账号。
- 当前网络是否能访问 `https://apibeta.aquacloud.io/v1/models`。
- 账号是否有 OpenAI 兼容端点访问权限。

## CC Switch 导入窗口已打开

只有预览内容符合以下信息时才确认：

- App: Codex
- Provider: AquaCloud
- Endpoint: `https://apibeta.aquacloud.io/v1`

如果显示 `OpenAI Official`，请取消。

## Codex 没有自动切换

这是预期行为。导入使用 `enabled=false`。

需要切换 Codex 时，请打开 CC Switch，并手动启用 AquaCloud 供应商。

## 双击 CMD 没反应

请先尝试同目录下的 `AquaCloud-Codex-Setup.bat`。

如果 `.bat` 可以运行，但 `.cmd` 没反应，可能是 Windows 的 `.cmd` 文件关联被改坏了。一个已知错误状态是：

```cmd
assoc .cmd
```

返回：

```text
.cmd=camdfile
```

正常值应该是：

```text
.cmd=cmdfile
```

管理员可以用下面的命令恢复：

```cmd
assoc .cmd=cmdfile
```

## Codex 仍然使用 OpenAI

请确认你已经在 CC Switch 中手动启用了导入的 AquaCloud 供应商。不要选择 `OpenAI Official`。

## 设置工具是否写入 Codex 配置

不会。设置工具不会编辑 `.codex/config.toml`。它只请求 CC Switch 创建一个未启用供应商记录。只有你在 CC Switch 中手动启用供应商时，CC Switch 才会写入当前 Codex 配置。

## 是否应该导入 SQL

不应该。SQL 导入是完整的 CC Switch 数据库恢复路径，可能覆盖已有设置。
