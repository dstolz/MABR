function register()
% Make MABR known to the lab database client in this MATLAB, with the three
% hooks a recording's session folder needs (labclient.Sync.registerTool): they
% read and write the folder's session file. Does nothing when that is done.
% Called by available once the client is loaded. Never throws.
try
    if labclient.Sync.hasHooks("mabr"), return; end
    labclient.Sync.registerTool("mabr",struct( ...
        'readSession',  @(folder,name) readSession(folder), ...
        'copyOfSession',@(folder,name,sessionId,kind,eventId) copyOfSession(folder,sessionId,kind,eventId), ...
        'assignSubject',@(folder,name,subjectId) assignSubject(folder,subjectId)));
catch me
    mabr.log.vprintf(1,'Lab database: MABR could not be registered (%s).',me.message);
end
end

function assignSubject(folder,subjectId)
% A person said, in the Database window, which subject the folder's session is
% of. The Subject ID as typed stays as it was, and so does the folder. An error
% goes to that window, which shows it.
[ses,found] = readSession(folder);
if ~found && isfile(sessionFile(folder))
    error('mabr:lab:sessionFile','the session file %s cannot be read',sessionFile(folder));
end
ses.subject_id = string(subjectId);
writeSession(folder,ses);
end

function copyOfSession(folder,sessionId,kind,eventId)
% The folder's files are, byte for byte, those of a recording the database
% has: the folder takes that recording's session, and that event as its first.
[ses,found] = readSession(folder);
if ~found, return; end
if ses.session_id ~= string(sessionId)
    ses.copy_of_session_from = ses.session_id;
    ses.session_id = string(sessionId);
end
if string(kind) == "recording" && string(eventId) ~= ""
    ses.recording_event_ids = unique([string(eventId) ses.recording_event_ids],'stable');
end
writeSession(folder,ses);
end
