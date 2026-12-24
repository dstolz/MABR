function ok = recordRecording(info)
% mabr.lab.recordRecording  Record an acquisition session, now at rest, as a recording event.
%
%   ok = mabr.lab.recordRecording(info)   INFO is what the acquisition
%   controller knows when a schedule comes to rest (mabr.ui.AcqController):
%     Subject          the Subject ID of the session
%     Start            when the schedule began (a zoned datetime)
%     Folder           the session folder the files are in, '' when they went
%                      straight into the Output folder
%     Files            the .abr files it wrote, as paths (a cell array)
%     SampleRate       the rate the traces in the files were stored at (Hz)
%     Stimulus         a sentence on what was presented, '' when not known
%     Testing, StimulationOnly   the run's mode
%   A Test Mode or stimulation-only session is never recorded, nor one that
%   saved no file. The record goes to the outbox of the client (one small file on
%   this computer); a timer sends it later, and never while a schedule runs.
%   A recording is a record of its session FOLDER: the database makes one
%   session of the folder, and every schedule run into it is a recording of that
%   session. The session's id, the Subject ID as typed and the recordings' ids are kept in
%   .labdb-session.json there (private/readSession). With no folder of its
%   own (Session Folders off) nothing is recorded: the Output folder is shared,
%   and every later animal would be filed under the first one's session. Nor
%   when the folder's session file names another subject than INFO.
%   The notes journal is not a file of the recording: it grows with every note,
%   so each schedule would register new bytes at the same path (the notes
%   are inside each .abr). Only what MABR itself knows is put in it: no channel count, no probe.
%   OK is true when a record was kept. Never throws, never opens a dialog.
%
%   See also mabr.lab.recordAnalysis, mabr.ui.AcqController.
ok = false;
try
    if info.Testing || info.StimulationOnly || isempty(info.Files), return; end
    if ~ready(), return; end
    files = reshape(string(info.Files),1,[]);
    outs = arrayfun(@(f) labclient.Bundles.item(f,Role="raw",Format="abr"),files);
    [folder,ses] = sessionOf(info);
    d = struct("acquisition_system_code","mabr","modality","ephys");
    if isfinite(info.SampleRate) && info.SampleRate > 0, d.sample_rate_hz = info.SampleRate; end
    d.duration_s = seconds(datetime('now','TimeZone',info.Start.TimeZone) - info.Start);
    if ~isempty(info.Stimulus), d.stimulus_protocol = string(info.Stimulus); end
    began = labclient.Bundles.timeText(info.Start);
    [~,nm,ext] = fileparts(folder);                % (a folder's name may hold a dot)
    ds = struct("name",string([nm ext]),"folder",string(folder),"session_id",ses.session_id, ...
        "subject_folder_id",strtrim(string(info.Subject)),"recording_start",began);
    b = labclient.Bundles.event(Tool="mabr",EventId=labclient.Bundles.newId(), ...
        EventType="recording",Dataset=ds,OccurredAt=began,Detail=d,Outputs=outs);
    labclient.Outbox.put(labclient.Bundles.seal(b));
    ok = true;
    if ses.session_id ~= ""
        ses.recording_event_ids(end+1) = b.bundle_id;
        keep(folder,ses);
    end
catch me
    mabr.log.vprintf(1,'Lab database: the session was not recorded (%s).',me.message);
end
end

function [folder,ses] = sessionOf(info)
% The session folder of the recording and what its session file holds, the file
% made (with a new session id) when there is none. An error, whose message is
% the reason in the log, when the recording cannot be filed under the folder.
folder = '';
if isfield(info,'Folder'), folder = regexprep(char(info.Folder),'[\\/]+$',''); end
if isempty(folder)
    error('mabr:lab:noFolder','%s', ...
        'recordings need a session folder of their own: Settings > Session Folders');
end
subject = strtrim(string(info.Subject));
[ses,found] = readSession(folder);
if ~found && isfile(sessionFile(folder))
    error('mabr:lab:sessionFile','its session file %s cannot be read',sessionFile(folder));
elseif found && ses.subject ~= "" && ses.subject ~= subject
    error('mabr:lab:otherSubject', ...
        'the folder %s is a session of %s, not of %s: Settings > Session Folders', ...
        folder,char(ses.subject),char(subject));
elseif ~found
    ses.session_id = labclient.Bundles.newId();
    ses.subject    = subject;
    % not kept: the client finds the folder's session, or makes it, when it sends
    if ~keep(folder,ses), ses.session_id = ""; end
end
end

function ok = keep(folder,ses)
ok = false;
try
    writeSession(folder,ses);
    ok = true;
catch me
    mabr.log.vprintf(1,'Lab database: the session file was not kept (%s).',me.message);
end
end
