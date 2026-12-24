function writeSession(folder,ses)
% Keep SES (see readSession) in the session file of FOLDER: written whole to a
% temporary file, then renamed into place. Throws when it cannot be written;
% the callers (recordRecording, the client's Database window and sender) say so.
file = sessionFile(folder);
x = struct('session_id',char(ses.session_id),'subject',char(ses.subject), ...
    'subject_id',char(ses.subject_id),'copy_of_session_from',char(ses.copy_of_session_from));
x.recording_event_ids = cellstr(ses.recording_event_ids);      % a list, also of one
txt = unicode2native(jsonencode(x,'PrettyPrint',true),'UTF-8');
tmp = [file '.tmp-' num2str(feature('getpid'))];
fid = fopen(tmp,'w');
if fid < 0, error('mabr:lab:sessionFile','cannot write %s',tmp); end
n = fwrite(fid,txt,'uint8');
closed = fclose(fid);
if n ~= numel(txt) || closed ~= 0                              % a full disk: what was there stays
    delete(tmp);
    error('mabr:lab:sessionFile','cannot write %s',tmp);
end
[ok,msg] = movefile(tmp,file,'f');
if ~ok, error('mabr:lab:sessionFile','%s',msg); end
end
