function [ses,found] = readSession(folder)
% The session file of an acquisition's session folder, as the lab database
% client's hooks and recordRecording use it (see register, writeSession).
%
%   ses.session_id            the session's id, "" when none is kept
%   ses.subject               the Subject ID as typed at acquisition
%   ses.subject_id            the subject a person assigned, "" until then
%   ses.recording_event_ids   the recordings made of the folder, oldest first
%   ses.recording_event_id    the first of them ("" for none; the client's name)
%   ses.copy_of_session_from  the id it had before it was found to be a copy
%
% FOUND is false, and SES blank, when there is no file or it cannot be read.
% Never throws.
ses = struct('session_id',"",'subject',"",'subject_id',"", ...
    'recording_event_ids',strings(1,0),'recording_event_id',"",'copy_of_session_from',"");
found = false;
try
    file = sessionFile(folder);
    if ~isfile(file), return; end
    x = jsondecode(fileread(file));
    if ~isstruct(x) || ~isscalar(x) || ~isfield(x,'session_id'), return; end
    r = ses;
    for f = ["session_id" "subject" "subject_id" "copy_of_session_from"]
        if isfield(x,f) && ~isempty(x.(f)), r.(f) = string(x.(f)); end
    end
    if isfield(x,'recording_event_ids') && ~isempty(x.recording_event_ids)
        r.recording_event_ids = reshape(string(x.recording_event_ids),1,[]);
        r.recording_event_id  = r.recording_event_ids(1);
    end
    ses = r;
    found = true;
catch me
    mabr.log.vprintf(1,'Lab database: the session file of %s could not be read (%s).',char(string(folder)),me.message);
end
end
