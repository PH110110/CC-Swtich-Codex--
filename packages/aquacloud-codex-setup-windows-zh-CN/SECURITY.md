# 安全说明

设置窗口只在本地运行。

AquaCloud API key 只用于：

- `GET https://apibeta.aquacloud.io/v1/models`
- 用户点击 `导入未启用供应商` 后，构造本地 `ccswitch://v1/import` provider 导入请求
- 用户点击 `复制 API key` 后复制到本地剪贴板

API key 会通过 CC Switch 的本地 deep link 导入流程交给 CC Switch，用于保存 provider 记录。这个配置包不会把 key 保存到自己的文件里，也不会写入日志。

禁止的发布行为：

- 自动启用 provider 的导入链接。
- 自动注册协议处理器。
- 为 URL 处理写注册表。
- 直接写 CC Switch 数据库。
- 修改系统代理。
- 修改全局环境变量。
- 选择 `OpenAI Official` 预设 provider。

如果 key 被意外分享，请在 AquaCloud 后台轮换。
