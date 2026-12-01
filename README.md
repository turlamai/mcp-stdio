# mcp-stdio

**English** · [中文](README.zh-CN.md)

A planned small Racket library for serving Model Context Protocol tools over
standard input and output. This repository records the scope. A runnable
package is pending.

## Scope

The first implementation will cover JSON-RPC message framing, protocol discovery
or initialization for explicitly supported versions, tool registration and
dispatch, and consistent responses, errors and notifications. Logs belong on
standard error. Each application owns its tools, user approval, authorization
and audit policy.

The initial consumers are [Autarx], [Flashpilot] and [TermPilot]. Each has a
local stdio server declaring MCP version `2024-11-05`. Their installed behavior
and host compatibility will guide version support and migration.

Clients, HTTP transport, hosted authentication, workflow persistence, resources
and prompts are outside the initial scope.

## License

[MIT](LICENSE)

[Autarx]: https://github.com/turlamai/autarx/blob/main/racket/autarx/mcp.rkt
[Flashpilot]: https://github.com/turlamai/flashpilot/blob/main/app/mcp.rkt
[TermPilot]: https://github.com/turlamai/termpilot/blob/main/backend/mcp.rkt
