# Shutdown receipts (BLACK BOX §3)

## Experiment-owned processes in this chat's scope

Checked 2026-12-01 ~21:48–21:50 PST via `ps`, `pgrep`, and the runtime
process list (PROCESS-HISTORY.md):

- **No experiment-owned process was running.** All exec sessions in this
  chat had already completed or failed before the suspension order. The ENKI
  advisory curl (session proc_5cacddf4c950) had failed (timeout) at 21:36.
  The Octree Space builder had completed at 21:40. The last build
  (`./build.sh`, session proc_17b731cf35b2) completed at 21:47.
- **No SSE streamer process was found.** No `sse_streamer` / `sse` process
  appears in `ps` output. The octree telemetry streamer referenced in
  earlier memory (PID 7408) is not running in this process table. Nothing
  was killed by this chat; there was nothing to kill.
- **No hermetic build, test, or inference job was running.** No `g++`,
  `hermetic`, `cmake`, `ninja`, or `make` process appears in `ps` output.
- **llama-server (127.0.0.1:8080) is NOT responding** at freeze time
  (curl exit 7, connection refused; record in records/llama-health-freeze.txt).
  It was responding at 21:36 (health ok). Per the BLACK BOX record in the
  main chat (MEMORY.md), the main chat's suspension stopped llama-server
  (PID 3737) as part of its own BLACK BOX execution — this chat did not stop
  it. It is a shared service; it was not terminated by this chat and its
  shutdown is not claimed by this chat.

## Processes deliberately NOT terminated

- PID 1 systemd, PID 17 systemd-journal, PID 706 hatch, PID 792 hatch-execd:
  host runtime infrastructure, not experiment-owned.
- PID 827 `/bin/sh` (hatch OS-intent replay) and its children (apt-get,
  dpkg): host runtime package-state replay, not experiment-owned. Left alone.
- The liboqs build in the main chat's scope: outside this chat; not touched.
  That chat received the same suspension order.

## Verification

`records/ps-snapshot-freeze.txt` holds the full `ps -eo pid,ppid,etime,comm`
output at freeze time. A second `ps` check after the archive build showed
no new experiment process started by this chat (the only processes created
were the preservation commands themselves, which completed).
