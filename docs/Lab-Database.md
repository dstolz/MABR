# The lab database

MABR can tell the lab database what it recorded and what it analysed. It is
optional and quiet: with the client missing, the database off, or the server out
of reach, MABR behaves and computes exactly as before. Recording never raises an
error, never opens a dialog and never makes you wait.

## For people

- **The light.** A small button at the right of the status line of both
  windows shows the state (off, connected, offline, attention) and what waits
  to be sent. Click it, or use **File ▸ Database…** (analysis window:
  Ctrl+Shift+D), to set up the server, login and storage roots once for this
  computer.
- **What is recorded.** (1) When an acquisition schedule comes to rest —
  finished, stopped or aborted — the `.abr` files it wrote (the notes are inside them; the growing notes journal is not a file of the recording),
  as one *recording* for the Subject ID (acquisition system `mabr`, modality
  `ephys`; sample rate of the stored traces, how long the schedule ran and a
  sentence on the stimuli, nothing else). Never in Test Mode or stimulation-only
  mode. A run that a device error cut short is saved after the schedule has
  already rested; its files are then a recording of their own. (2) When an analysis has finished, a batch has analysed a session, or a
  sitting of review of a session ends, its results file as one *analysis* with
  the session's `.abr` files as inputs and the settings used. Written again, a
  results file replaces the version recorded before. Autosaves record nothing.
  The analysis is recorded for the Subject ID as it was typed at acquisition
  (each `.abr` holds it), so it is the subject the recording was recorded for;
  when a session's files do not agree on one typed ID, for the session's own
  `SUBJ-ID-<ID>` spelling.
- **When it is sent.** Records are kept on this computer and sent by a timer, never while a
  schedule runs or an analysis job runs. A subject the database does not know
  holds the record until a person assigns it in the Database window.
- **Needs** MATLAB R2024b or later with the Database Toolbox; on less, the
  menu entry says so and nothing else changes.

## For developers

- The client is the submodule `external/CarasLabDB-client`
  (https://github.com/dstolz/CarasLabDB-client). Never edit inside it; never put
  it on the path with `genpath` (MABR.m, MABRAnalysis.m, the replication script,
  `examples/quick_analysis.m` and `docs/tools/make_wiki_shots.m` leave it out).
  `useLabClient(10)` loads it.
- **One door: `+mabr/+lab`.** Only it names `labclient`; it must parse on R2021b.
  `available`, `start`, `lamp`, `openWindow`, `suspend`, `flush`,
  `recordRecording`, `recordAnalysis`; `isolate` for tests.
- **Hooks.** `AcqController.set_state` → `lab_rest` (the one place a schedule
  ends) and `lab_begin` (holds sending); `analysis.Model` (`runJob` holds
  sending; `labRecord` after an analysis and in `leaveSession`);
  `analysis.Batch.one` and the end of `Batch.run`.
- **Remembered ids.** The ids of the last record of each results file are kept in
  `.labdb.json` next to the results file (so they travel with it); written whole to a temporary file and
  renamed, and only when a record is made (opening a folder writes nothing).
  Recordings need none.
- Verified by `tests/verify_lab_database.m` (the client's `FakeBackend`; never a
  server). `python external/CarasLabDB-client/tools/check_integration.py .` must say OK.
