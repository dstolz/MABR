function ok = recordRecording(info)
% mabr.lab.recordRecording  Record an acquisition session, now at rest, as a recording event.
%
%   ok = mabr.lab.recordRecording(info)   INFO is what the acquisition
%   controller knows when a schedule comes to rest (mabr.ui.AcqController):
%     Subject          the Subject ID of the session
%     Start            when the schedule began (a zoned datetime)
%     Files            the .abr files it wrote, as paths (a cell array)
%     Notes            the notes journal of the session, '' when there is none
%     SampleRate       the rate the traces in the files were stored at (Hz)
%     Stimulus         a sentence on what was presented, '' when not known
%     Testing, StimulationOnly   the run's mode
%   A Test Mode or stimulation-only session is never recorded, nor one that
%   saved no file. The record goes to the outbox of the client (one small file on
%   this computer); a timer sends it later, and never while a schedule runs.
%   Only what MABR itself knows is put in it: no channel count, no probe.
%   OK is true when a record was kept. Never throws, never opens a dialog.
%
%   See also mabr.lab.recordAnalysis, mabr.ui.AcqController.
ok = false;
try
    if info.Testing || info.StimulationOnly || isempty(info.Files), return; end
    if ~ready(), return; end
    files = reshape(string(info.Files),1,[]);
    outs = arrayfun(@(f) labclient.Bundles.item(f,Role="raw",Format="abr"),files);
    if ~isempty(info.Notes) && isfile(info.Notes)
        outs(end+1) = labclient.Bundles.item(string(info.Notes),Role="other",Kind="notes",Format="notes");
    end
    d = struct("acquisition_system_code","mabr","modality","ephys");
    if isfinite(info.SampleRate) && info.SampleRate > 0, d.sample_rate_hz = info.SampleRate; end
    d.duration_s = seconds(datetime('now','TimeZone',info.Start.TimeZone) - info.Start);
    if ~isempty(info.Stimulus), d.stimulus_protocol = string(info.Stimulus); end
    b = labclient.Bundles.event(Tool="mabr",EventId=labclient.Bundles.newId(), ...
        EventType="recording",SubjectId=string(info.Subject), ...
        OccurredAt=labclient.Bundles.timeText(info.Start),Detail=d,Outputs=outs);
    labclient.Outbox.put(labclient.Bundles.seal(b));
    ok = true;
catch me
    mabr.log.vprintf(1,'Lab database: the session was not recorded (%s).',me.message);
end
end
