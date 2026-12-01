# Maintainer guide

- Keep this package a small, headless Racket stdio server library. Application
  tools, authorization, approvals and audit policies stay in the consumers.
- Specify supported MCP revisions against the upstream spec and verify the host
  compatibility used by the existing consumers. Keep stdout for protocol
  messages and send diagnostics to stderr.
- Use deterministic fake tools in protocol tests. Verify actual products with
  read-only smoke checks. Keep hardware and external services out of library CI.
- Keep the English and Chinese READMEs aligned. Ship public API changes with
  reference documentation and tests. Before the first release, require a clean
  package install, the package tests, declared dependency checking and a
  documentation build.
- Use the existing protocol implementation issue for decisions, verification
  evidence and handoff.
