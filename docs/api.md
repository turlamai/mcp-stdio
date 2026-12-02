# Initial API

Require mcp-stdio. Construct a tool with a name, description, JSON Schema object and a procedure accepting a JSON object. The procedure returns an MCP result object; text-result creates a text response. serve accepts explicit input/output/log ports and runs synchronously until EOF. Only MCP 2024-11-05 is advertised. Tool authorization and argument schema validation remain caller responsibilities. This initial slice does not implement cancellation, strict lifecycle enforcement or bounded input; qualify those before release. Consumer compatibility tests remain pending.
