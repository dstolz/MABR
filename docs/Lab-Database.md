# Lab database

MABR can tell the lab database what it recorded and what it analysed. It is
optional and quiet: with the client missing, the database off, or the server out
of reach, MABR behaves and computes exactly as before. Recording never raises an
error, never opens a dialog and never makes you wait.

## What is recorded

- **A recording.** When an acquisition schedule comes to rest — finished,
  stopped or aborted — the `.abr` files it wrote (the notes are inside them; the
  growing notes journal is not a file of the recording), as one *recording* for
  the Subject ID as typed (acquisition system `mabr`, modality `ephys`; sample
  rate of the stored traces, how long the schedule ran and a sentence on the
  stimuli, nothing else). A run that a device error cut short is saved after
  the schedule has already rested; its files are then a recording of their own.
  A recording is filed under its **session folder**, which is one session in the
  lab database: every schedule run into the folder is a recording of that
  session. So **Settings ▸ Session Folders…** must be on, as it is by default.
  With files going straight into the Output folder nothing is recorded, because
  that folder is shared by every animal, and the log says so; nor is a recording
  in a folder that is already another subject's session (a folder pattern
  without `{Subject}` can do that).
- **The session file.** MABR keeps `.labdb-session.json` in the session folder:
  the session's id, the Subject ID as typed, the subject a person assigned (if
  one did) and the ids of the folder's recordings. Leave it with the data.
- **An analysis.** When an analysis has finished, a batch has analysed a
  session, or a sitting of review of a session ends, its results file as one
  *analysis* with the session's `.abr` files as inputs and the settings used.
  Written again, a results file replaces the version recorded before; the same
  bytes are the same file, which keeps its file id and is not recorded again.
  The code version is the MABR commit the results file names, with `-dirty`
  added only when, as the record is made, MABR's files are at that commit and
  have uncommitted changes. The
  analysis is recorded for the Subject ID as it was typed at acquisition (each
  `.abr` holds it), so it is the subject the recording was recorded for; when a
  session's files do not agree on one typed ID, for the session's own
  `SUBJ-ID-<ID>` spelling.
- **Not recorded:** Test Mode, stimulation-only mode, a Preview, and autosaves.

## When it is sent

Records are kept on this computer and sent by a timer, never while a schedule,
the input monitor or an analysis job runs. A batch run from a script, with no window open,
sends what it recorded when it ends. Work done while the database was off is
not recorded afterwards: analyse or save the session again with it on.

## Turning it on

The lamp, a small button at the right end of the status line of both windows,
shows the state (off, connected, offline, attention) and what waits to be sent.
Click it, or use **File ▸ Lab Database...** (analysis window: Ctrl+Shift+D), to
open the Database window and set up the server, login and storage roots once for
this computer. Every lab program on the computer shares that setup.

The **Help** menu of both windows has **Lab Database Help** (this page),
**Help: the lamp** and **Help: the Database window** (the client's own pages;
this page without the client).

## Records that need you

The lamp says "need you" when a record is held. The record is kept on this
computer, not sent and not lost; the Database window gives the reason.

- **A subject the database does not know.** A person assigns one in the Database
  window (**Assign subjects...**). Until the lab has cut over from its master
  log, new animals are entered there, and the record is released once the animal
  has arrived in the database. For a recording made as `SUBJ-ID-0123`, say, the
  subject assigned is written to the session file and holds for every recording
  of that session folder; the folder and its files are not renamed. An analysis
  held for the same subject is assigned there too.
- **A file under no storage root** holds its record until the root is mapped in
  the Database window.
- **A file or folder name the database does not take** (a character outside
  printable ASCII, one of `< > : " | ? *`, or a name ending in a period or a
  space) holds the record. Renaming the file does not release it, and a
  recording is not recorded a second time: use plain characters in the Subject
  ID, the Output folder and the folder pattern.
- **An unreadable record file** (cut short or damaged) is no record any more, and
  nothing sends it. Look at it (**Details**), record the work again if it was not
  sent, then discard it.

## Working without the client

The client needs MATLAB R2024b or later with the Database Toolbox, and the
submodule checked out. Without one of them the lamp's place holds a grey button,
**Database: not available**, whose tooltip and click say why, and
**File ▸ Lab Database...** says the same. Nothing else changes.

## For developers

- The client is the submodule `external/CarasLabDB-client`
  (https://github.com/dstolz/CarasLabDB-client). Never edit inside it; never put
  it on the path with `genpath` (MABR.m, MABRAnalysis.m, the replication script,
  `examples/quick_analysis.m` and `docs/tools/make_wiki_shots.m` leave it out).
  `useLabClient(23)` loads it (interface version 23, for the client's help). Its `INTEGRATING.md`, "One shape for every
  program", says how the door, the lamp, the menu entry and the records are to
  look in every lab program.
- **One door: `+mabr/+lab`**, tool name `mabr`. Only it names `labclient`; it
  must parse on R2021b. `available()`, `start(Parent=)`, `suspend()`,
  `flush(Budget=)`, `lamp(grid,Row=,Column=,Parent=)`, `openWindow(Parent=)`,
  `recordRecording`, `recordAnalysis`, `openHelp(topic,Parent=)` (`"page"`,
  `"lamp"`, `"database_window"`); `isolate()` for tests. None of them
  throws; the program calls them with no check around them.
- **Hooks.** `AcqController.set_state` → `lab_rest` (the one place a schedule
  ends) and `lab_begin` (holds sending; `start` holds it for the timing self-test
  and `startMonitor` for the input monitor); `analysis.Model` (`runJob` holds
  sending; `labRecord` after an analysis and in `leaveSession`);
  `analysis.Batch.one` and the end of `Batch.run`.
- **Remembered ids.** The ids of the last record of each results file are kept in
  `.labdb.json` next to the results file (so they travel with it), with the
  file's SHA-256, which decides whether it was written again; written whole to a temporary file and
  renamed, and only when a record is made (opening a folder writes nothing).
  A recording's are in `.labdb-session.json` in its session folder (`session_id`,
  `subject`, `subject_id`, `recording_event_ids`, `copy_of_session_from`), written
  the same way and only when a recording is recorded, a person assigns a
  subject, or the client finds the folder to be a copy of a recording it has.
- **Session folders.** `recordRecording` names the folder (`Dataset=`), never the
  subject alone: the database refuses a recording with no session. `available()`
  registers the tool with the three hooks the client reads and writes the
  session file through (`+mabr/+lab/private/register.m`).
- Verified by `tests/verify_lab_database.m` (the client's `FakeBackend`; never a
  server); `run_all_verifications` and the test window hold `mabr.lab.isolate()`
  for the whole run. `python external/CarasLabDB-client/tools/check_integration.py .` must say OK.
