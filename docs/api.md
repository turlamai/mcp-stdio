# API

Require mcp-stdio. A tool contains a name, description, JSON Schema object and a handler accepting a JSON object. The handler returns an MCP result object; text-result constructs a text response with optional #:error?.

serve takes #:name, #:version, #:tools, optional #:in, #:out, #:log ports and #:max-frame-bytes (positive integer, default 1048576). It runs synchronously to EOF. Oversized input frames are discarded through LF and rejected; subsequent frames can be processed. CRLF is accepted.

The per-session lifecycle is new -> initializing -> ready. initialize advertises 2024-11-05; notifications/initialized transitions to ready. Duplicate initialization and premature tool discovery/calls are rejected. Ping remains available. Valid notifications are silent and do not invoke tools.

Tool handlers run with current output and error ports redirected to the log port. Applications must validate arguments, authorize operations, enforce user approval and own audit policy. Initialization requires a string protocolVersion, an object capabilities, and a clientInfo object with string name and version. Invalid initialization returns -32602 without advancing the session. Cancellation and concurrent dispatch are not yet implemented. Initial CI passed; newer tests and real consumer compatibility remain pending.

### Tool attempt observer

Optional `#:on-tool-attempt` accepts a two-argument procedure (requested name and raw arguments). It runs synchronously after session initialization and request-envelope validation but before tool lookup rejection or dispatch, including unknown names and invalid argument shapes. Its return value is ignored. An exception prevents dispatch and returns JSON-RPC -32603 with a generic message. Callback stdout/stderr are redirected to the configured log port. The default is a no-op. Notifications, pre-initialization calls and malformed request envelopes are not observed. Applications own audit persistence, redaction and authorization; never blindly log credential-bearing arguments.
