function ok = recordAnalysis(S,file)
% mabr.lab.recordAnalysis  Record a session's results file, just written, as an analysis event.
%
%   ok = mabr.lab.recordAnalysis(S,file)   S is the mabr.analysis.Session, FILE
%   its results file as it was written. The event has the session's .abr files
%   (each with its SHA-256, so the client links them to the recording that
%   registered them) as inputs, the results file as its output, the settings used (read back
%   from the file, so they are the ones it holds) as parameters and the MABR
%   commit as the code version. Called once per finished analysis and at the
%   end of a sitting of review (mabr.ui.analysis.Model), once per session of
%   a batch (mabr.analysis.Batch); never per autosave. A session read from
%   Test Mode files is never recorded.
%
%   The subject is named as the acquisition named it: the Subject ID as it
%   was typed, which every .abr holds and the recording was recorded under.
%   The session's own Subject is a canonical spelling (SUBJ-ID-<ID>, for
%   grouping files) and is used only when the files do not agree on one typed
%   ID that stands for it; a subject the database does not know holds the
%   record for a person, it is never made to fit.
%
%   A file written again replaces the version recorded before. To say which,
%   the ids of the last record of each results file are kept in
%   .labdb.json beside it, written whole to a temporary file and
%   renamed into place, and only here: opening a folder writes nothing. The
%   new record is sent after the one it replaces.
%
%   Nothing here changes a result or waits for the database. Never throws.
%
%   See also mabr.lab.recordRecording, mabr.analysis.Batch.
ok = false;
try
    file = string(file);
    if S.TestMode || ~isfile(file) || ~ready(), return; end
    R = load(char(file),'Provenance','Settings');
    F = S.Files;
    keep = find(F.Include).';
    paths = arrayfun(@(k) string(fullfile(char(F.folder(k)),char(F.fileName(k)))),keep);
    ins = arrayfun(@input,paths);
    if isempty(ins), ins = labclient.Bundles.noItems(); end
    [~,nm,ext] = fileparts(char(file));
    idFile = fullfile(fileparts(char(file)),'.labdb.json');
    before = recorded(idFile,[nm ext]);
    out = labclient.Bundles.item(file,Role="derived",Format="mat", ...
        ArtifactId=labclient.Bundles.newId(),Replaces=before.artifact_id);
    out.sha256 = labclient.Hasher.hashNow(out);
    after = strings(1,0);
    if before.event_id ~= "", after = before.event_id; end
    detail = struct("pipeline_name","mabr/offline_analysis","status","succeeded", ...
        "code_version",string(R.Provenance.MABRVersion),"parameters",R.Settings);
    b = labclient.Bundles.event(Tool="mabr",EventId=labclient.Bundles.newId(), ...
        EventType="analysis",SubjectId=subjectOf(S,paths),OccurredAt=labclient.Bundles.now(), ...
        Detail=detail,Inputs=ins,Outputs=out,After=after);
    labclient.Outbox.put(labclient.Bundles.seal(b));
    ok = true;
    remember(idFile,[nm ext],b.bundle_id,out.artifact_id);
catch me
    mabr.log.vprintf(1,'Lab database: the analysis was not recorded (%s).',me.message);
end
end

function it = input(path)
% An input file with its SHA-256, which is how the client finds the recording
% that registered it. Hashed in this MATLAB once per path, size and modification
% time, and only here, when a record is really being made (a batch does not read
% every file again for each record); a file that cannot be hashed stays unhashed
% and the client lists it as unresolved.
persistent known
if isempty(known), known = containers.Map('KeyType','char','ValueType','char'); end
it = labclient.Bundles.item(path,Role="raw",Format="abr");
key = sprintf('%s|%d|%s',char(path),it.bytes,char(it.mtime));
if isKey(known,key)
    it.sha256 = string(known(key));
else
    h = labclient.Hasher.hashNow(it);
    if h ~= "", known(key) = char(h); it.sha256 = h; end
end
end

function id = subjectOf(S,paths)
% The subject the record names: the one ID the included files were acquired
% under, as typed (see the function's help), else the session's Subject.
id = string(S.Subject);
try
    typed = strings(1,0);
    for j = 1:numel(paths)
        [c,raw] = fileSubject(paths(j));
        raw = strtrim(raw);
        if c == id && raw ~= "", typed(end+1) = raw; end %#ok<AGROW>
    end
    typed = unique(typed,'stable');
    if isscalar(typed), id = typed; end
catch me
    mabr.log.vprintf(2,'Lab database: the subject as typed could not be read (%s).',me.message);
end
end

function [c,raw] = fileSubject(path)
% The subject of one .abr, canonical and as spelled, by the one reader
% (mabr.analysis.AbrFile). Read once in this MATLAB per path, size and
% modification time; "" for a file that cannot be read.
persistent known
if isempty(known), known = containers.Map('KeyType','char','ValueType','any'); end
d = dir(char(path));
key = '';
if isscalar(d), key = sprintf('%s|%d|%.10f',char(path),d.bytes,d.datenum); end
if ~isempty(key) && isKey(known,key)
    v = known(key);
else
    rec = mabr.analysis.AbrFile.read(path,ReadTrace=false);
    v = {string(rec.Subject),string(rec.SubjectRaw)};
    if ~isempty(key), known(key) = v; end
end
c = v{1};  raw = v{2};
end

function r = recorded(idFile,name)
% The ids kept for results file NAME: event_id and artifact_id, "" for none.
r = struct("event_id","","artifact_id","");
if ~isfile(idFile), return; end
try
    L = jsondecode(fileread(idFile));
    for k = 1:numel(L)
        if strcmp(L(k).file,name)
            r = struct("event_id",string(L(k).event_id),"artifact_id",string(L(k).artifact_id));
        end
    end
catch
end
end

function remember(idFile,name,eventId,artifactId)
% Keep the ids of the record just made, replacing those of the file's last one.
% A folder that cannot be written costs only the "replaces" of the next record.
try
    L = struct("file",{},"event_id",{},"artifact_id",{});
    if isfile(idFile)
        try
            L = jsondecode(fileread(idFile));
            L = L(~strcmp({L.file},name));
        catch
        end
    end
    L(end+1) = struct("file",name,"event_id",char(eventId),"artifact_id",char(artifactId));
    tmp = [idFile '.tmp-' num2str(feature('getpid'))];
    fid = fopen(tmp,'w','n','UTF-8');
    if fid < 0, error('cannot write %s',tmp); end
    fprintf(fid,'%s',jsonencode(L,PrettyPrint=true));
    fclose(fid);
    [ok,msg] = movefile(tmp,idFile,'f');
    if ~ok, error('%s',msg); end
catch me
    mabr.log.vprintf(1,'Lab database: the ids of %s were not kept (%s).',name,me.message);
end
end
