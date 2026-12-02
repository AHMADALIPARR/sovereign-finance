# Unavailable records (BLACK BOX §1, §5)

The following records were requested by the suspension order but are NOT
accessible to this chat. Each is marked UNAVAILABLE. None was reconstructed
or fabricated.

- **Complete conversation transcripts** — UNAVAILABLE. Transcripts are held
  by the runtime, not as files this chat can copy. The compacted summary at
  the head of this chat's context and the process history in
  PROCESS-HISTORY.md are the records available here.
- **Agent task histories beyond the process list** — UNAVAILABLE. The
  runtime's process list (PROCESS-HISTORY.md) is the available record;
  subagent internals, if any, are not exportable from this chat.
- **Tool invocation records beyond process.list** — UNAVAILABLE. No
  exportable tool-call log exists on disk for this chat.
- **Terminal command histories** — UNAVAILABLE. No `~/.bash_history` file
  exists on this host (checked 21:48 PST). The exec sessions in
  PROCESS-HISTORY.md are the available command record.
- **Codespace connection logs** — UNAVAILABLE. No Codespace tooling, logs,
  or credentials are accessible from this host/chat. The reconciliation in
  PROVENANCE.md rests on the absence of any Codespace reference in the
  workspace and in the command record, not on Codespace-side logs.
- **Git commits, diffs and remote revision records (this workspace)** —
  UNAVAILABLE. No `.git` repository exists under
  `~/workspace/.scratch/hermetic-crystallization/`. The related repositories
  (Reimann-Operator, monorepo/Kuda, sovereign-beam-mojo, willow-mums) live
  elsewhere and their git records are outside this archive.
- **SSE telemetry stream state** — UNAVAILABLE. The octree Space's live
  telemetry state is held by the artifact runtime, not on disk. The Space's
  builder handoff (21:40 PST) is preserved as a handoff record only.
- **Model inference receipts (llama-server internals)** — UNAVAILABLE.
  llama-server's internal logs are not accessible. What is preserved: the
  two ENKI attempts as recorded by this chat (enki-advisory.json, the empty
  first response; the second attempt's timeout with no output file), and the
  health checks (ok at 21:36, down at freeze).
- **Compiler diagnostics beyond build output** — PARTIAL. Build outputs are
  preserved in PROCESS-HISTORY.md (exit codes and stdout summaries). Full
  per-build stderr transcripts were not separately saved; the builds that
  ran exited 0 with `-Werror` (any warning would have failed the build).
- **Main-chat and hermetic-chat records** — UNAVAILABLE from this chat.
  The liboqs build, PQH1 work, and the other chats' transcripts and
  processes are outside this archive. Each chat received the same order.
