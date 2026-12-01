# mcp-stdio

[English](README.md) · **中文**

计划中的小型 Racket 库，通过标准输入和输出提供 Model Context Protocol 工具。
此仓库先记录实现范围，可运行的包待开发。

## 范围

首版涵盖 JSON-RPC 消息分帧、明确支持版本的协议发现或初始化、工具注册与分派，
以及一致的响应、错误和通知语义。日志写入标准错误。各应用负责各自的工具、
用户确认、授权和审计策略。

首批使用方是 [Autarx]、[Flashpilot] 和 [TermPilot]。三个项目目前各自维护一个
声明 MCP `2024-11-05` 版本的本地 stdio 服务。版本支持与迁移方案以现有安装版本
的行为和宿主兼容性为依据。

客户端、HTTP 传输、远程身份认证、工作流持久化、资源和提示词暂不纳入首版。

## 许可证

[MIT](LICENSE)

[Autarx]: https://github.com/turlamai/autarx/blob/main/racket/autarx/mcp.rkt
[Flashpilot]: https://github.com/turlamai/flashpilot/blob/main/app/mcp.rkt
[TermPilot]: https://github.com/turlamai/termpilot/blob/main/backend/mcp.rkt
