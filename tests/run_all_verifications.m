function results = run_all_verifications()
% run_all_verifications  Run the MABR no-hardware verification suite.
%
%   run_all_verifications          runs every script, printing each one's
%                                  output, its verdict and how long it took,
%                                  and ends with the failures listed by name
%   R = run_all_verifications      also returns a struct array, one row per
%                                  script: Name, Passed, Seconds, Message
%                                  (the failure's first line, '' on a pass)
%                                  -- so a build job can do
%                                  assert(all([R.Passed])) and exit non-zero
%
%   Runs, in order:
%       verify_logging           - MABR's printing and logging, which run
%                                  through granary (external/granary): the
%                                  host wiring, every calling shape, caller
%                                  attribution, the literal-text format
%                                  policy, the separate console and file
%                                  verbosity gates, one record per exception,
%                                  and that a clone missing the submodule
%                                  still prints. FIRST because everything
%                                  below it logs
%       verify_isi_jitter        - presentation timing: fixed grid vs uniformly
%                                  randomized ISI, and what still reads it back
%       verify_strategies        - the built-in strategies present the designs
%                                  they are named for (conventional,
%                                  interleaved, random), both ordered ones
%                                  follow Order by / then by, and old names
%                                  still load with the order they stood for
%       verify_play_plan         - mabr.stim.PlayPlan: frames synthesized on
%                                  demand are bit-identical to a whole-matrix
%                                  render, and the worker streams from one
%       verify_background        - stimuli embedded in an ongoing background
%                                  (a tone in noise, AM, a gap, FM of a tone):
%                                  the plan renders background, gain, phase
%                                  and additions as a naive whole-run render
%                                  does and the same however it is sliced,
%                                  one background per run, the lead-in and
%                                  fades, a Test Mode run aligned against the
%                                  plan, and the background in every record
%                                  and file name
%       verify_engine_loopback   - acquisition engine (ring buffer, Pause/Stop/Kill)
%       verify_device_reuse      - the worker keeps its audio device open and
%                                  clocked between runs, rebuilding it only on
%                                  a changed setting (a real worker over a
%                                  stand-in device, since Test Mode opens none)
%       verify_data_roundtrip    - .abr writer satisfies the offline pipeline
%       verify_legacy_import     - legacy .abr import shim
%       verify_analysis          - the offline analysis classes
%                                  (+mabr/+analysis): a synthetic session on
%                                  disk taken through parse, segment, reject,
%                                  detect, threshold, grid, plot, save and
%                                  reload, with the recovered thresholds
%                                  checked against the level the response was
%                                  built to appear at
%       verify_offline_files     - the offline file reader (AbrFile) over
%                                  every naming style, layout and units era,
%                                  plus Stats and the prefGuard test helper
%       verify_offline_stats     - single-trial statistics (SingleTrial) under
%                                  H0 and with a response, and wave picking
%                                  and tracking (Peaks) against the truth
%       verify_offline_thresholds- the named threshold methods
%                                  (SeriesThreshold) on real permutation
%                                  p-values, censoring, curation values, the
%                                  Firth GLM, and the analysis Settings
%       verify_offline_session   - Session part A: pools, condition keys,
%                                  acquisition modes, windowed processing,
%                                  atomic steps, results v2
%       verify_offline_analyze   - Session part B and Batch: measures,
%                                  thresholds, curation surviving
%                                  re-analysis, peaks, edits, replication,
%                                  conduction delay, the batch loop
%       verify_offline_catalog   - study discovery (Catalog) and the project
%                                  store (Project): sessions, notes, where
%                                  results go, the cache, labels, pools,
%                                  study aggregation -- nothing written
%                                  under the data
%       verify_offline_export    - the tidy tables (Export): censoring
%                                  columns, CSV/XLSX/Parquet/MAT, the R
%                                  script, the dictionary, raw tables
%       verify_offline_script    - the replication script (ScriptWriter):
%                                  exact literals, and a generated script
%                                  reproducing an edited analysis bit for bit
%       verify_offline_app       - the analysis window's shell (AnalysisApp,
%                                  Model): events, keys, autosave, undo,
%                                  busy/cancel, prefs, static scans
%       verify_offline_browser   - the analysis window's browser and Session
%                                  tab: tree, filter, labels, files, overrides
%       verify_offline_grid      - the Grid tab: columns, dividers,
%                                  significance, overlays, gestures, keys
%       verify_offline_series    - the Series tab: threshold and peak curation
%                                  by button, key and gesture, side plots
%       verify_offline_trials    - the Trials tab: single sweeps, hand
%                                  rejection, the single-trial panels
%       verify_offline_study     - the Study tab: labels, duplicates,
%                                  threshold, growth and waveform plots
%       verify_offline_dialogs   - the analysis window's dialogs (settings,
%                                  export, batch, batch report, review,
%                                  levels), driven by their Tags
%       verify_lab_database      - the lab database door (mabr.lab) over the
%                                  client's fake backend: off without the
%                                  submodule, a batch, the analysis model and
%                                  a schedule's rest recorded once, nothing
%                                  sent while a run goes on, results the same
%                                  with it on and off
%       verify_online_advance    - online correlation-threshold early stop
%       verify_custom_advance    - the custom advance-function contract:
%                                  context, validator, template, and a
%                                  file-resolved user criterion stopping early
%       verify_custom_strategy   - the custom presentation-strategy contract:
%                                  context, the accepted return shapes, the
%                                  validator, the template, polarity parity
%                                  with the built-ins, and a file-resolved
%                                  user strategy driving the run order
%       verify_artifact_rejection- artifact criteria, prefs, and make-up runs
%       verify_loop_mode         - Loop: a pass of the run in progress inserted
%                                  behind it until Loop is cleared, then the
%                                  plan goes on; Advance still moves on, Abort
%                                  still halts; each pass its own block and
%                                  file; an intermixed plan never looped;
%                                  and no .abr ever overwritten by a
%                                  same-second one
%       verify_filters           - display filter chain, and that it never
%                                  reaches the saved trace
%       verify_live_plot         - live view: per-stimulus means, time base,
%                                  amplitude scaling, control strip, and the
%                                  parameter-aware labelling, ordering,
%                                  grouping, Grid/Stacked layouts, and the
%                                  SD/SEM/CI error bands and their statistics
%       verify_live_refresh      - the live view keeps its frame rate with the
%                                  progress and analysis windows open: the
%                                  two timers, AuxPeriod, and the realized
%                                  refresh rate during a real loopback run
%       verify_live_pipeline     - the live statistics are incremental and
%                                  exact: those of the sweeps, bit-identical
%                                  however the run is sliced, and rebuilt
%                                  exactly on a policy, gain or chain change
%       verify_run_archive       - a run of any length: a recorded run longer
%                                  than the ring buffer archived as it
%                                  streams -- the incremental onsets and
%                                  decimation equal to the whole read, a run
%                                  seven laps long finalized as if the ring
%                                  held it, a lost lap detected and stopped
%                                  at, an unarchived wrapped block refused,
%                                  the schedule rendering it, the write head
%                                  past 2^32
%       verify_compute_worker    - the compute workers: publish buffers, a
%                                  run served by the DSP worker with no
%                                  in-process DSP, bit-identical parity with
%                                  the in-process pipeline, priorities, and
%                                  the metrics worker (SKIPS the worker parts
%                                  where the pool cannot hold three workers)
%       verify_stimulus_alignment- the correspondence everything else rests
%                                  on: the samples recorded at the onset the
%                                  timing pulse marks ARE the stimulus the
%                                  schedule placed there. Onset recovery,
%                                  de-interleaving, per-condition metrics,
%                                  the live statistics, polarity, and the
%                                  same through the compute workers. Also a
%                                  rig check -- see its help for the
%                                  'Testing',false invocation
%       verify_test_mode         - TEST MODE: the stimulus buffer copied into
%                                  the acquisition ring buffer, the alignment
%                                  report MABR draws from it after every run
%                                  (including that it can FAIL), and the mark
%                                  a Test Mode block and its .abr carry
%       verify_progress_monitor  - acquisition progress window: the tally,
%                                  simple/bar/heat-map views, counts vs
%                                  percent, and the mid-run attribution
%       verify_presentation_order- presentation-order window: the active
%                                  condition highlighted where the live count
%                                  says, and switching upcoming conditions
%                                  off (Schedule.setEnabled)
%       verify_metric_plot       - online analysis: the metric library and its
%                                  contract, per-condition values, the plot
%                                  adapting to 0/1/2 parameters (lines, bars,
%                                  heat map, contour, surface), live
%                                  conditions, the right-click aesthetics, and
%                                  two independent windows
%       verify_trace_organizer   - TraceOrganizer scaling/spacing/save/load,
%                                  split/order/label by stimulus parameter
%       verify_trace_inspector   - TraceInspector peak picking, and the
%                                  transfer of peaks back to the organizer
%       verify_notes             - session notes: run/sweep stamping, the
%                                  editable log, the plain-text crash journal,
%                                  and the notebook reaching the .abr, the
%                                  stimulation log, and a .torg
%       verify_audio_settings    - ASIO device/channel settings: prefs,
%                                  graceful device query, schedule wiring
%       verify_input_calibration - the recorder input's full scale in volts:
%                                  the tone fit, and the loop-back
%                                  measurement's autorange and refusals over
%                                  a stand-in device with a known gain
%       verify_view_prefs        - what MABR recalls between sessions beyond
%                                  those settings: which windows open at
%                                  Start (mabr.ViewPolicy), the whole window
%                                  layout as one snapshot, and the live and
%                                  analysis views' look
%       verify_window_arrange    - the Arrange windows button's layout: the
%                                  strip beside the main window, cut into
%                                  non-overlapping cells
%       verify_icons             - the toolbar pictograms (mabr.ui.Icon):
%                                  each renders to NaN-transparent 16x16
%                                  CData blended only at its edges, no two
%                                  alike, and every glyph a toolbar or a Run
%                                  panel button names is one Icon draws (the
%                                  buttons' PNGs keep their own alpha)
%       verify_recent_banks      - the recent stimulus banks list behind the
%                                  Stimulus panel's Bank dropdown
%                                  (mabr.stim.BankHistory): newest first,
%                                  repeats move up, the cap and what it drops,
%                                  remove, distinct labels, and a pref that
%                                  holds anything still loads
%       verify_history_remove    - the - beside Subject ID and Output: the
%                                  entry on show leaves the list and the field
%                                  moves on, a value never used changes
%                                  nothing, an emptied list starts over from
%                                  its default; and the buttons lock with
%                                  their fields
%       verify_panel_collapse    - every main-window panel but Run folds to
%                                  its title bar: the window's height fitted
%                                  to the panels, a saved list read back
%                                  forgivingly, the chevrons never locked
%       verify_folder_scheme     - session folders (mabr.FolderScheme): the
%                                  default Subject\Subject_yyMMddTHHmmss, the
%                                  tokens, per-condition levels, unsafe
%                                  patterns refused, a block written into the
%                                  resolved folder, and the prefs round trip
%       verify_stimgen_import    - stimgen bank -> StimulusSet: one variant per
%                                  entry, regenerated at the DAC rate, and the
%                                  waveform matching its own label. SKIPS when
%                                  the external/stimgen submodule is absent.
%       verify_calibration_latency- the calibration adapter removes the
%                                  device round trip, read off the timing
%                                  loop-back, from every record, so a
%                                  conduction delay is the acoustic path.
%                                  Its stimgen part SKIPS without the
%                                  submodule.
%       verify_stimulation_only  - playback + timing pulse with no recording:
%                                  the setting, the flag on the render spec,
%                                  and a schedule that runs to completion with
%                                  no loop-back, no blocks, and no files
%       verify_timing_selftest   - pre-run timing loop-back self-test does
%                                  not regress a normal Start
%       verify_spectrum          - the input spectrum: the Welch estimate and
%                                  the noise figures read off it (mains and
%                                  harmonics, floor, in-band RMS, the largest
%                                  other line), incremental = one-shot, the
%                                  window driven as a user drives it, and the
%                                  INPUT MONITOR through a Test Mode worker --
%                                  silent laps kept out of the run machinery,
%                                  and a Start straight after it
%       verify_timing_loopback   - timing pulse recovery: count, jitter, clock
%                                  drift, and detection margin. Also the rig
%                                  diagnostic -- see its help for the
%                                  hardware ('Testing',false) invocation.
%       verify_test_runner       - the window that runs this list
%                                  (mabr.ui.TestRunner): discovery, ordering,
%                                  output capture, verdicts
%       verify_stimgen_launcher  - the stimgen tools launcher: settings and
%                                  their two persistence routes, the rig
%                                  (Test Mode / Offline / adapter reuse), the
%                                  designer opened at the rig's rate with
%                                  capture routed through it, a shared
%                                  calibration window, the inspector, and a
%                                  vanished calibration file. Skips without
%                                  the stimgen submodule.
%       verify_shutdown_pool     - MABR gives the parallel pool back when the
%                                  GUI closes, and declines to touch a BUSY
%                                  one. LAST because it ends with no pool
%                                  open -- anything after it would pay the
%                                  relaunch.
%
%   This file is also the ORDER mabr.ui.TestRunner lists the suite in -- it
%   parses the calls below rather than keeping a second copy of them.
%
%   Requires the Parallel Computing Toolbox (all but verify_logging,
%   verify_isi_jitter, verify_strategies, verify_analysis,
%   verify_offline_files, verify_offline_stats, verify_offline_thresholds,
%   verify_offline_session, verify_offline_analyze, verify_offline_catalog,
%   verify_offline_export, verify_offline_script, verify_offline_app,
%   verify_offline_browser, verify_offline_grid, verify_offline_series,
%   verify_offline_trials, verify_offline_study, verify_offline_dialogs,
%   verify_filters, verify_live_plot, verify_run_archive,
%   verify_progress_monitor, verify_presentation_order, verify_metric_plot,
%   verify_trace_organizer,
%   verify_trace_inspector, verify_audio_settings, verify_input_calibration,
%   verify_view_prefs, verify_window_arrange, verify_icons,
%   verify_recent_banks, verify_history_remove, verify_panel_collapse,
%   verify_folder_scheme,
%   verify_stimgen_launcher, and
%   verify_calibration_latency).
%   None require audio hardware.
%
% Daniel Stolzberg (c) 2026

tests = {@verify_logging, @verify_isi_jitter, @verify_strategies, @verify_play_plan, ...
         @verify_background, ...
         @verify_engine_loopback, @verify_device_reuse, @verify_data_roundtrip, ...
         @verify_legacy_import,  @verify_analysis, ...
         @verify_offline_files, @verify_offline_stats, @verify_offline_thresholds, ...
         @verify_offline_session, @verify_offline_analyze, @verify_offline_catalog, ...
         @verify_offline_export, @verify_offline_script, @verify_offline_app, ...
         @verify_offline_browser, @verify_offline_grid, @verify_offline_series, ...
         @verify_offline_trials, @verify_offline_study, @verify_offline_dialogs, ...
         @verify_lab_database, ...
         @verify_online_advance, ...
         @verify_custom_advance, @verify_custom_strategy, ...
         @verify_artifact_rejection, @verify_loop_mode, @verify_filters, ...
         @verify_live_plot, @verify_live_refresh, ...
         @verify_live_pipeline, @verify_run_archive, ...
         @verify_compute_worker, @verify_stimulus_alignment, ...
         @verify_test_mode, ...
         @verify_progress_monitor, @verify_presentation_order, @verify_metric_plot, ...
         @verify_trace_organizer, @verify_trace_inspector, ...
         @verify_notes, @verify_audio_settings, @verify_input_calibration, ...
         @verify_view_prefs, ...
         @verify_window_arrange, @verify_icons, @verify_recent_banks, ...
         @verify_history_remove, @verify_panel_collapse, @verify_folder_scheme, ...
         @verify_stimgen_import, @verify_stimgen_launcher, @verify_calibration_latency, ...
         @verify_stimulation_only, ...
         @verify_timing_selftest, @verify_spectrum, ...
         @verify_timing_loopback, @verify_test_runner, ...
         @verify_shutdown_pool};

lab = mabr.lab.isolate(); %#ok<NASGU>   % no verification reaches the lab database
R = struct('Name',cellfun(@func2str,tests,'UniformOutput',false), ...
           'Passed',false,'Seconds',NaN,'Message','');
tAll = tic;
for i = 1:numel(tests)
    t0 = tic;
    try
        tests{i}();
        R(i).Passed = true;
    catch me
        R(i).Message = strtok(me.message,newline);
        fprintf(2,'\n*** %s FAILED: %s\n%s\n\n',R(i).Name,me.message,getReport(me,'basic'));
    end
    R(i).Seconds = toc(t0);
    fprintf('     (%s %.1f s)\n',R(i).Name,R(i).Seconds);
end

nPass  = sum([R.Passed]);
failed = {R(~[R.Passed]).Name};
fprintf('\n==== %d / %d verifications passed (%.0f s) ====\n',nPass,numel(tests),toc(tAll));
% The names again at the end, where a long transcript is read from: a
% failure 40 scripts back is otherwise found only by scrolling.
if ~isempty(failed)
    fprintf(2,'FAILED: %s\n',strjoin(failed,', '));
end
if nargout > 0, results = R; end
end
