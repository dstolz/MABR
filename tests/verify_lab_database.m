function verify_lab_database()
% verify_lab_database  MABR's connection to the lab database (mabr.lab), against labclient.FakeBackend.
%
%   Part A  the door. Without the submodule (or on a MATLAB that cannot use
%           it) every function answers "off" and nothing throws; the client
%           is named nowhere outside +mabr/+lab; its code uses nothing newer
%           than R2021b; no path MABR builds, and no generated script,
%           includes external/CarasLabDB-client.
%   Part B  an analysis (no pool): a batch records one analysis event per
%           session, sends them when no job runs, and the results are the
%           same with the database on and off; a file written again replaces
%           the version recorded before, and the same bytes keep their artifact
%           id; Test Mode sessions are not recorded;
%           the subject is the Subject ID as typed at acquisition; a recording
%           is one session, of its session folder; with no folder of its own, or
%           in another subject's, it is not recorded; an unknown subject
%           holds it until a person assigns one.
%   Part C  the analysis model: opening writes nothing, an analysis is one
%           record, autosaves are none, the end of a sitting is one more; a
%           job suspends sending; the Database... menu entry and the light; the
%           client's help pages.
%   Part D  acquisition (needs the Parallel Computing Toolbox, no hardware): a
%           Test Mode schedule holds sending while it runs, releases it at
%           rest, and records nothing; the same session in a real mode is
%           recorded once, with what MABR knows; stimulation only is not. The
%           input monitor holds sending while it streams.
%
%   No server: the client's fake backend and temporary stores stand in
%   (mabr.lab.isolate); nothing of this computer's settings is read.
%
%   Run:  >> verify_lab_database
%
% Daniel Stolzberg (c) 2026

fprintf('== verify_lab_database ==\n');
root = fileparts(fileparts(mfilename('fullpath')));
partE_sender();                          % before the isolate of this test: it needs a sender that runs
iso = mabr.lab.isolate(); %#ok<NASGU>
[ok,why] = mabr.lab.available();

partA_door(root,ok,why);
if ~ok
    fprintf('  SKIPPED Parts B-D: %s\n',why);
    return
end
pg = mabrtest.prefGuard("WindowPos_Database"); %#ok<NASGU>
fake = labclient.FakeBackend();
stand = labclient.DB.useBackend(@() fake); %#ok<NASGU>
partB_batch(fake);
partC_model(fake);
partC3_help();
if license('test','Distrib_Computing_Toolbox')
    partD_acquisition(fake);
else
    fprintf('  SKIPPED Part D: the Parallel Computing Toolbox is not available\n');
end
end

% =========================================================================
%  Part A -- the door
% =========================================================================
function partA_door(root,ok,why)
% a program root with no submodule: off, with the sentence that says what to do
empty = string(tempname);
mkdir(empty);
cleanup = onCleanup(@() rmdir(empty,'s'));
[off,reason] = mabr.lab.available(Folder=empty);
assert(~off && contains(reason,"git submodule update --init"),'a missing submodule must say how to get it: %s',reason);
% ... and as the apps see it when that is the answer for this MATLAB
mabr.lab.available(Folder=empty,Remember=true);
undo = onCleanup(@() mabr.lab.available(Reset=true));
[o2,w2] = mabr.lab.available();
assert(~o2 && w2 == reason,'the answer was not kept');
info = struct('Subject','SUBJ-ID-1','Start',datetime('now','TimeZone','local'),'Folder',tempdir,'Files',{{which('verify_lab_database')}}, ...
    'SampleRate',12000,'Stimulus','x','Testing',false,'StimulationOnly',false);
assert(isempty(mabr.lab.suspend()),'suspend with no client gave something to clear');
assert(~mabr.lab.start() && isempty(mabr.lab.lamp([])),'start/lamp with no client');
f0 = uifigure('Visible','off');
b0 = mabr.lab.lamp(uigridlayout(f0,[1 1]));          % the lamp's place says the database is not available, and why
assert(isa(b0,'matlab.ui.control.Button') && string(b0.Text) == "Database: not available" && ...
    contains(string(b0.Tooltip),"git submodule update --init"),'with no client the lamp''s place must say so and why');
delete(f0);
assert(~mabr.lab.recordRecording(info),'a recording was kept with no client');
assert(~mabr.lab.recordAnalysis(struct('TestMode',false),which('verify_lab_database')),'an analysis was kept with no client');
mabr.lab.flush(Budget=1);
mabr.lab.openWindow();                    % says why in the log; opens nothing
clear undo
[o3,~] = mabr.lab.available(Reset=true);
assert(o3 == ok,'Reset did not bring back the real answer');
fprintf('  PASS Part A1: with no submodule everything is off, says why, and throws nothing\n');

% the client is named in the door only
hits = strings(0,1);
for f = sourceFiles(root)
    if contains(f,[filesep '+lab' filesep]), continue; end
    if contains(string(fileread(f)),"labclient"), hits(end+1,1) = f; end %#ok<AGROW>
end
assert(isempty(hits),'labclient is named outside mabr.lab:\n%s',strjoin(hits,newline));
% ... and what the door says parses and runs on R2021b
newer = ["writelines","isMATLABReleaseOlderThan","dictionary(","fontsize(","clim(","xregion(","yregion(","pagemtimes", ...
    "readlines(","exportgraphics(","matlab.lang.OnOffSwitchState","tiledlayout("];
door = dir(fullfile(root,'+mabr','+lab','**','*.m'));
assert(numel(door) >= 8,'the door is not where it should be');
for k = 1:numel(door)
    f = fullfile(door(k).folder,door(k).name);
    code = stripComments(string(fileread(f)));
    assert(~any(contains(code,newer)),'%s uses something newer than R2021b',f);
end
fprintf('  PASS Part A2: labclient is named only in +mabr/+lab, whose code is R2021b\n');

% no path built by MABR, and no script written, includes the submodule
for f = ["MABR.m","MABRAnalysis.m"]
    t = string(fileread(fullfile(root,char(f))));
    assert(contains(t,"|templates|CarasLabDB-client)([\\/]|$)"),'%s does not leave the client off its path',f);
end
% (the filter those two share, applied to a path of the client)
rx = '[\\/](\.git\w*|\.error_logs|\.runtime_data|docs|plans|documentation|templates|CarasLabDB-client)([\\/]|$)';
assert(~isempty(regexp('C:\x\external\CarasLabDB-client\matlab\+labclient',rx,'once')),'the filter does not match');
for f = [fullfile("+mabr","+analysis","ScriptWriter.m"),fullfile("examples","quick_analysis.m"), ...
        fullfile("docs","tools","make_wiki_shots.m")]
    assert(contains(string(fileread(fullfile(root,char(f)))),"CarasLabDB-client"),'%s does not leave the client off its path',f);
end
if ok
    onPath = string(strsplit(path,pathsep));
    assert(~any(endsWith(onPath,[filesep 'external' filesep 'CarasLabDB-client' filesep 'tests'])), ...
        'a client test folder is on the path');
    assert(~any(contains(onPath,[filesep 'CarasLabDB-client' filesep 'python'])) && ...
        ~any(contains(onPath,[filesep 'CarasLabDB-client' filesep 'docs'])),'the client was added with genpath');
end
fprintf('  PASS Part A3: the paths MABR.m, MABRAnalysis.m, the replication script, quick_analysis and make_wiki_shots build leave the client out\n');
if ~ok, fprintf('  (the client is not usable here: %s)\n',why); end
end

function files = sourceFiles(root)
% Every .m of MABR itself: not the submodules, the tests or the documentation.
d = dir(fullfile(root,'**','*.m'));
f = string(fullfile({d.folder},{d.name}));
skip = contains(f,[filesep 'external' filesep]) | contains(f,[filesep 'tests' filesep]) | ...
    contains(f,[filesep 'docs' filesep]) | contains(f,[filesep 'plans' filesep]);
files = reshape(f(~skip),1,[]);
end

function code = stripComments(text)
lines = splitlines(text);
for k = 1:numel(lines)
    i = strfind(char(lines(k)),'%');
    if ~isempty(i), lines(k) = extractBefore(lines(k),i(1)); end
end
code = join(lines,newline);
end

% =========================================================================
%  Part B -- a batch
% =========================================================================
function partB_batch(fake)
F = mabrtest.OfflineFixture.make();                  % analysed with the database off
c = mabr.analysis.Catalog(F.Root,'CacheFolder',F.CacheFolder,'ResultsFolder',F.ResultsFolder);
c.scan();
p = mabr.analysis.Project.open(string(c.ResultsFolder));
p.ensureSessions(c);
items = mabrtest.OfflineFixture.items(c,p,F.Keys);
logFile = string(fullfile(F.ResultsFolder,'logs','lab_batch.csv'));
run = @() mabr.analysis.Batch.run(items,F.Settings,'SkipCurrent',false,'LogFile',logFile,'Project',p);

subjects = ["SUBJ-ID-9001","SUBJ-ID-9002"];
world(fake,subjects,["data" "results"],[F.Root F.ResultsFolder],false);
assert(height(labclient.Outbox.list(Tool="mabr")) == 0,'an outbox to start from');
before = results(F);
T1 = run();                                           % database on but not set up: nothing is kept
assert(height(labclient.Outbox.list(Tool="mabr")) == 0 && isempty(dir(fullfile(F.ResultsFolder,'**','.labdb.json'))), ...
    'a batch kept records while the database was off here');
same(before,results(F),'with the database off');

world(fake,subjects,["data" "results"],[F.Root F.ResultsFolder],true);
T2 = run();
done = T2.Status ~= "skipped" & T2.Status ~= "failed" & T2.Status ~= "cancelled";
n = nnz(done);
assert(n >= 2,'the fixture analysed %d session(s)',n);
same(before,results(F),'with the database on (results are not influenced by it)');
assert(isequal(T1.Status,T2.Status),'the batch reports differ with the database on');
assert(height(labclient.Outbox.list(State="done",Tool="mabr")) == n && numel(fake.Events) == n, ...
    'expected %d analysis events sent at the end of the batch, got %d in the fake and %d done', ...
    n,numel(fake.Events),height(labclient.Outbox.list(State="done",Tool="mabr")));
ev = fake.Events(1);
assert(ev.event_type == "analysis" && ev.detail.pipeline_name == "mabr/offline_analysis" && ev.detail.status == "succeeded", ...
    'the analysis event: %s',jsonencode(ev.detail));
pj = ""; if isfield(ev.detail,'parameters'), pj = string(ev.detail.parameters); elseif isfield(ev.detail,'parameters_json'), pj = string(ev.detail.parameters_json); end
assert(contains(pj,"NumPermutations") && ~isempty(char(ev.detail.code_version)), ...
    'the settings used and the code version are in the event');
assert(any(fake.Artifacts.role == "derived") && any(endsWith(fake.Artifacts.relative_path,".mat")),'the results file is an output');
assert(~isempty(dir(fullfile(F.ResultsFolder,'**','.labdb.json'))),'the ids of the records were not kept');
fprintf('  PASS Part B1: a batch records one analysis per session (%d), results identical with the database on and off\n',n);

% a file written again replaces the version recorded before
T3 = run(); %#ok<NASGU>
assert(numel(fake.Events) == 2*n && nnz(fake.Dispositions.disposition == "replaced") == n, ...
    'a second batch should replace each file once (%d events, %d replaced)',numel(fake.Events), ...
    nnz(fake.Dispositions.disposition == "replaced"));
fprintf('  PASS Part B2: the results written again replace the files recorded before\n');

% nothing is sent while a job runs: flush does nothing while suspended
busy = mabr.lab.suspend();
labclient.Outbox.put(oneRecord());
mabr.lab.flush(Budget=2);
assert(height(labclient.Outbox.list(State="pending",Tool="mabr")) == 1,'flush sent while sending was suspended');
clear busy
mabr.lab.flush(Budget=5);
assert(height(labclient.Outbox.list(State="pending",Tool="mabr")) == 0,'flush did not send once released');

% Test Mode is never recorded
S = struct('TestMode',true,'Files',table(),'Subject',"SUBJ-ID-9001");
assert(~mabr.lab.recordAnalysis(S,which('verify_lab_database')),'a Test Mode session was recorded');
fprintf('  PASS Part B3: nothing is sent while sending is suspended; Test Mode is not recorded\n');

% loading the client registers MABR, hooks included: flush alone then sends
labclient.Sync.unregisterTool("mabr");
mabr.lab.available(Reset=true);
assert(labclient.Sync.hasHooks("mabr"),'available() did not register MABR with its hooks');

% the inputs of an analysis are linked to the recording that registered them
abr = dir(fullfile(F.Root,'**','*.abr'));
paths = string(fullfile({abr.folder},{abr.name}));
mine = contains(paths,"SUBJ-ID-9001");
assert(any(mine) && any(~mine),'the fixture has .abr files of two subjects');
info = struct('Subject','SUBJ-ID-9001','Start',datetime('now','TimeZone','local') - minutes(1), ...
    'Folder',char(fullfile(F.Root,'SUBJ-ID-9001')),'Files',{cellstr(paths(mine))},'SampleRate',12000,'Stimulus','fixture','Testing',false,'StimulationOnly',false);
assert(mabr.lab.recordRecording(info),'the fixture recording was not kept');
mabr.lab.flush(Budget=20);
rec = fake.Events(end);
assert(rec.event_type == "recording",'the recording was not sent');
assert(height(fake.Sessions) == 1 && fake.Sessions.subject_id(1) == "SUBJ-ID-9001" && ...
    fake.Sessions.relative_path(1) == "SUBJ-ID-9001" && rec.session_id == fake.Sessions.session_id(1) && ...
    rec.subject_id == "SUBJ-ID-9001",'the recording is not one session, of its folder and its subject');
kept = sessionJson(info.Folder);
assert(string(kept.session_id) == rec.session_id && string(kept.subject) == "SUBJ-ID-9001" && ...
    isequal(string(kept.recording_event_ids),rec.event_id),'the session file: %s',jsonencode(kept));
recArt = fake.Artifacts.artifact_id(fake.Artifacts.produced_by_event_id == rec.event_id);
assert(numel(recArt) == nnz(mine),'the recording registered %d of %d files',numel(recArt),nnz(mine));
nEv = numel(fake.Events);
run();
mabr.lab.flush(Budget=20);
new = fake.Events(nEv+1:end);
assert(numel(new) == n,'expected %d analysis events, got %d',n,numel(new));
linked = 0;  loose = 0;
for e = new
    edges = fake.Inputs.artifact_id(fake.Inputs.event_id == e.event_id);
    unresolved = contains(string(e.attributes),"unresolved_inputs");
    if e.subject_id == "SUBJ-ID-9001"
        assert(~isempty(edges) && all(ismember(edges,recArt)) && ~unresolved, ...
            'an analysis of the recorded subject is not linked to its recording (%d edges, unresolved %d)',numel(edges),unresolved);
        linked = linked + 1;
    else
        assert(isempty(edges) && unresolved,'an analysis of a never recorded .abr must list it as unresolved');
        loose = loose + 1;
    end
end
assert(linked > 0 && loose > 0,'the fixture should give analyses of both kinds (%d, %d)',linked,loose);
fprintf('  PASS Part B4: the inputs of %d analyses name the recording''s artifacts; %d of never recorded files are recorded, with them unresolved\n',linked,loose);
partB5_subject(fake,F,paths(mine));
partB6_folder(fake,F);
partB7_same(fake,F,paths(find(mine,1)));
end

function partB7_same(fake,F,abr)
% A results file is compared by its bytes: the same bytes are the same file.
world(fake,["SUBJ-ID-9001","SUBJ-ID-9002"],["data" "results"],[F.Root F.ResultsFolder],true);
d = dir(fullfile(F.ResultsFolder,'**','*.mat'));
d = d(~strcmp({d.name},'project.mat') & ~contains({d.folder},'.history') & ~contains({d.folder},'logs'));
out = fullfile(F.ResultsFolder,'same_bytes');
mkdir(out);
file = fullfile(out,d(1).name);
copyfile(fullfile(d(1).folder,d(1).name),file);
marker = 1;
save(file,'marker','-append');                       % bytes no other part has recorded
[folder,nm,ext] = fileparts(char(abr));
S = struct('TestMode',false,'Subject',"SUBJ-ID-9001", ...
    'Files',table(true,string(folder),string([nm ext]),'VariableNames',{'Include','folder','fileName'}));
kept = @() jsondecode(fileread(fullfile(out,'.labdb.json')));
replaced = @() nnz(fake.Dispositions.disposition == "replaced");
n0 = numel(fake.Events);
assert(mabr.lab.recordAnalysis(S,file),'the results file was not recorded');
mabr.lab.flush(Budget=10);
first = kept();
r0 = replaced();
assert(numel(fake.Events) == n0 + 1 && strlength(string(first.sha256)) == 64,'the SHA-256 was not kept');
assert(mabr.lab.recordAnalysis(S,file),'the same bytes should count as recorded');
mabr.lab.flush(Budget=10);
assert(numel(fake.Events) == n0 + 1 && replaced() == r0 && isequal(kept(),first), ...
    'the same bytes recorded again must keep the artifact id and replace nothing');
marker = 2;
save(file,'marker','-append');
assert(mabr.lab.recordAnalysis(S,file),'the changed results file was not recorded');
mabr.lab.flush(Budget=10);
second = kept();
assert(numel(fake.Events) == n0 + 2 && replaced() == r0 + 1 && ...
    ~strcmp(second.artifact_id,first.artifact_id), ...
    'other bytes must be a new artifact id that replaces the first');
fprintf('  PASS Part B7: the same bytes keep their artifact id; other bytes are a new file replacing it\n');
end

function partB6_folder(fake,F)
% A recording is filed under its session folder, and under no other animal's.
world(fake,["SUBJ-ID-9001","SUBJ-ID-9002"],["data" "results"],[F.Root F.ResultsFolder],true);
folder = char(fullfile(F.Root,'SUBJ-ID-7777','SUBJ-ID-7777_v1.2'));       % (a dot in its name)
mkdir(folder);
count = @() height(labclient.Outbox.list(Tool="mabr"));
info = struct('Subject','SUBJ-ID-7777','Start',datetime('now','TimeZone','local') - minutes(1), ...
    'Folder','','Files',{{newFile(folder,'one.abr')}},'SampleRate',12000,'Stimulus','fixture', ...
    'Testing',false,'StimulationOnly',false);
n0 = count();
assert(~mabr.lab.recordRecording(info) && ~mabr.lab.recordRecording(rmfield(info,'Folder')) && count() == n0, ...
    'a recording with no folder of its own was kept');

% a subject the database does not have holds it, and a person assigns one
info.Folder = folder;
nEv = numel(fake.Events);  nSes = height(fake.Sessions);
assert(mabr.lab.recordRecording(info) && count() == n0 + 1,'the recording was not kept');
mabr.lab.flush(Budget=10);
T = labclient.Sync.subjectHolds();
T = T(T.folder_id == "SUBJ-ID-7777",:);
assert(height(T) == 1 && T.name == "SUBJ-ID-7777_v1.2" && numel(fake.Events) == nEv && height(fake.Sessions) == nSes, ...
    'the recording of an unknown subject is not held for one');
labclient.Sync.release("SUBJ-ID-7777","SUBJ-ID-9002",T);
kept = sessionJson(folder);
assert(string(kept.subject) == "SUBJ-ID-7777" && string(kept.subject_id) == "SUBJ-ID-9002", ...
    'the subject assigned is not in the session file: %s',jsonencode(kept));
mabr.lab.flush(Budget=10);
assert(numel(fake.Events) == nEv + 1 && height(fake.Sessions) == nSes + 1,'the recording was not sent once assigned');
ev = fake.Events(end);
assert(ev.event_id == T.bundle_id && ev.subject_id == "SUBJ-ID-9002" && ev.session_id == string(kept.session_id), ...
    'the recording was not sent for the subject assigned');

% another recording of the folder is the same session's
info.Files = {newFile(folder,'two.abr')};
assert(mabr.lab.recordRecording(info),'the second recording was not kept');
mabr.lab.flush(Budget=10);
assert(numel(fake.Events) == nEv + 2 && height(fake.Sessions) == nSes + 1 && ...
    fake.Events(end).session_id == ev.session_id && fake.Events(end).subject_id == "SUBJ-ID-9002", ...
    'a second recording of the folder is not in its session');
kept = sessionJson(folder);
assert(isequal(reshape(string(kept.recording_event_ids),1,[]),[ev.event_id fake.Events(end).event_id]), ...
    'the session file does not hold both recordings');

% another animal in the same folder is not recorded under this one's session
info.Subject = 'SUBJ-ID-9001';
info.Files = {newFile(folder,'three.abr')};
n1 = count();
assert(~mabr.lab.recordRecording(info) && count() == n1,'a recording was kept in another subject''s session folder');
fprintf('  PASS Part B6: a recording is filed under its session folder; an unknown subject holds it until assigned; no folder of its own, or another subject''s, is not recorded\n');
end

function file = newFile(folder,name)
% A small file no other one is the copy of.
file = fullfile(folder,name);
fid = fopen(file,'w');
fprintf(fid,'%s %s',name,labclient.Bundles.newId());
fclose(fid);
end

function x = sessionJson(folder)
x = jsondecode(fileread(fullfile(folder,'.labdb-session.json')));
end

function partB5_subject(fake,F,abr)
% The analysis names the subject as the acquisition did: the Subject ID as
% typed, which each .abr holds, not the canonical spelling the session files
% it under -- so a recording and its analysis are one subject's in the database.
world(fake,["SUBJ-ID-9001","SUBJ-ID-9002","9001"],["data" "results"],[F.Root F.ResultsFolder],true);
d = dir(fullfile(F.ResultsFolder,'**','*.mat'));
d = d(~strcmp({d.name},'project.mat') & ~contains({d.folder},'.history') & ~contains({d.folder},'logs'));
src = string(tempname);
mkdir(src);
cleanup = onCleanup(@() mabrtest.SyntheticABR.rmdirQuiet(src)); %#ok<NASGU>
typed = ["9001" "9001";               % every file typed alike: that ID
         "9001" "SUBJ-ID-9001"];      % two spellings: the session's own
want  = ["9001" "SUBJ-ID-9001"];
for c = 1:2
    folder = fullfile(src,sprintf('case%d',c));
    mkdir(folder);
    names = strings(2,1);
    for k = 1:2
        A = load(char(abr(k)),'-mat');
        A.ABR_Data.Subject = char(typed(c,k));
        [~,nm,ext] = fileparts(char(abr(k)));
        names(k) = string([nm ext]);
        save(fullfile(folder,[nm ext]),'-struct','A');
    end
    out = fullfile(F.ResultsFolder,sprintf('typed_subject_%d',c));
    mkdir(out);
    file = fullfile(out,d(1).name);
    copyfile(fullfile(d(1).folder,d(1).name),file);
    S = struct('TestMode',false,'Subject',"SUBJ-ID-9001", ...
        'Files',table(true(2,1),repmat(string(folder),2,1),names,'VariableNames',{'Include','folder','fileName'}));
    n0 = numel(fake.Events);
    assert(mabr.lab.recordAnalysis(S,file),'the analysis of case %d was not kept',c);
    mabr.lab.flush(Budget=10);
    assert(numel(fake.Events) == n0 + 1,'the analysis of case %d was not sent',c);
    assert(fake.Events(end).subject_id == want(c),'case %d names the subject %s, not %s', ...
        c,string(fake.Events(end).subject_id),want(c));
end
fprintf('  PASS Part B5: an analysis names the Subject ID as typed at acquisition; files that disagree, the session''s own\n');
end

function b = oneRecord()
% a record of the tool, for the outbox (an analysis of no subject, no files)
b = labclient.Bundles.seal(labclient.Bundles.event(Tool="mabr",EventId=labclient.Bundles.newId(), ...
    EventType="analysis",OccurredAt=labclient.Bundles.now(),Detail=struct("pipeline_name","x")));
end

function R = results(F)
% The analysed content of every results file (not the times and hosts it was made at).
d = dir(fullfile(F.ResultsFolder,'**','*.mat'));
d = d(~strcmp({d.name},'project.mat') & ~contains({d.folder},'.history') & ~contains({d.folder},'logs'));
assert(~isempty(d),'no results files');
R = struct();
for k = 1:numel(d)
    X = load(fullfile(d(k).folder,d(k).name),'Means','Thresholds','Detection','Peaks','Conditions');
    R.(matlab.lang.makeValidName(fullfile(d(k).folder,d(k).name))) = X;
end
end

function same(a,b,what)
assert(isequaln(a,b),'the results differ %s',what);
end

function world(fake,subjects,rootNames,rootPaths,enabled)
% The fake database and this computer's settings for it.
n = numel(rootNames);
fake.Roots = table((1:n)',reshape(rootNames,[],1),repmat("",n,1),'VariableNames',{'root_id','name','description'});
fake.Subjects = table(reshape(subjects,[],1),repmat("P1",numel(subjects),1), ...
    repmat("meriones_unguiculatus",numel(subjects),1),repmat("F",numel(subjects),1), ...
    'VariableNames',{'subject_id','project_id','species_code','sex'});
s = labclient.Settings.defaults();
s.Enabled = enabled;
s.Server = "labdb.test";
s.Username = "jdoe";
s.Roots = struct("Name",cellstr(rootNames),"Path",cellstr(rootPaths));
labclient.Settings.save(s);
labclient.Secrets.setFake(labclient.Settings.load(),fake.Password);
end

% =========================================================================
%  Part C -- the analysis model and the windows
% =========================================================================
function partC_model(fake)
F = mabrtest.OfflineFixture.make('Analyse',false);
world(fake,["SUBJ-ID-9001","SUBJ-ID-9002"],["data" "results"],[F.Root F.ResultsFolder],true);
n0 = numel(fake.Events);
m = mabr.ui.analysis.Model('AutoRefresh',false,'Interactive',false,'CacheFolder',char(F.CacheFolder), ...
    'ResultsFolderOverride',F.ResultsFolder,'SettingsOverride',F.Settings);
seen = containers.Map('KeyType','char','ValueType','logical');
m.ProgressFcn = @(op,title) markSuspended(seen,title);
c0 = height(labclient.Outbox.list(Tool="mabr"));      % (Part B's records are still listed, as done)
count = @() height(labclient.Outbox.list(Tool="mabr")) - c0;
m.openRoot(F.Root);
key = F.Keys(1);
m.openSession(key);
assert(count() == 0 && isempty(dir(fullfile(F.ResultsFolder,'**','.labdb.json'))),'opening a folder or a session wrote or recorded something');
assert(~isempty(seen.keys()) && all(cell2mat(seen.values())),'a job ran without sending being suspended');
assert(~labclient.Sync.suspended(),'sending is still suspended after the jobs');
m.analyze();
assert(count() == 1,'a finished analysis should be one record (got %d)',count());
% edits are autosaved, never recorded; the end of the sitting is one record
sk = m.seriesKeys();
m.selectSeries(sk(1));
m.acceptFit();
m.flush();
m.setNoResponse();                          % a second edit, a second write
m.flush();
assert(count() == 1,'an autosave was recorded (%d records)',count());
m.closeSession();
assert(count() == 2,'the end of the sitting should record once more (%d records)',count());
mabr.lab.flush(Budget=10);
assert(numel(fake.Events) - n0 == 2 && any(fake.Dispositions.disposition == "replaced"), ...
    'the second record should replace the first version of the results file');
fprintf('  PASS Part C1: open writes nothing; an analysis is one record, autosaves none, the end of a sitting one that replaces\n');
delete(m);

% the window: the light and Database... in the menu, the key, the position
app = mabr.ui.AnalysisApp(F.Root,Visible="off",ResultsFolder=F.ResultsFolder,CacheFolder=F.CacheFolder, ...
    Settings=F.Settings,Restore=false,RememberState=false,ProgressMode="none",AutoRefresh=false);
closer = mabrtest.OfflineFixture.closer(app,F); %#ok<NASGU>
f = app.Figure;
assert(~isempty(findall(f,'Tag','LabClientLamp')),'the analysis window has no database light');
mi = findall(f,'Tag','AnalysisMenuDatabase');
assert(isscalar(mi) && contains(string(mi.Text),"Database") && contains(string(mi.Text),"Ctrl+Shift+D"),'the Lab Database... menu entry');
assert(mabr.ui.analysis.Commands.keyText("file.database") == "Ctrl+Shift+D",'the key of Database...');
app.runCommand("file.database");
panel = labclient.Panel.open(Visible=false);
assert(~isempty(panel.Fig) && isvalid(panel.Fig),'the Database window did not open');
delete(panel.Fig);
assert(ispref('MABR','WindowPos_Database'),'the Database window''s position was not remembered');
fprintf('  PASS Part C2: the light, Database... (Ctrl+Shift+D) and the remembered position in the analysis window\n');
end

function partC3_help()
% The client's help topics go through the client, to a stand-in for the
% browser. ("page" opens a real browser and is not called here.)
seen = containers.Map('KeyType','char','ValueType','logical');
restore = labclient.Help.useBrowser(@(u) markUrl(seen,u)); %#ok<NASGU>
for topic = ["lamp" "database_window"]
    mabr.lab.openHelp(topic);
    assert(seen.isKey(char(labclient.Help.url(topic))),'the help of %s was not asked of the client',topic);
end
assert(seen.Count == 2,'the two topics should be two pages');
fprintf('  PASS Part C3: Help: the lamp and Help: the Database window open the client''s pages\n');
end

function status = markUrl(seen,url)
seen(char(url)) = true; %#ok<NASGU>
status = 0;
end

function p = markSuspended(seen,title)
seen(char(title)) = labclient.Sync.suspended(); %#ok<NASGU>
p = [];
end

% =========================================================================
%  Part D -- acquisition
% =========================================================================
function partD_acquisition(fake)
cfg = mabr.Config;
out = string(tempname);
mkdir(out);
cleanup = onCleanup(@() mabrtest.SyntheticABR.rmdirQuiet(out)); %#ok<NASGU>
world(fake,"SUBJ-ID-4242","rig",out,true);
n0 = numel(fake.Events);
c0 = height(labclient.Outbox.list(Tool="mabr"));      % earlier parts' records are still listed, as done

ctrl = mabr.ui.AcqController(cfg,true);          % Test Mode loopback
dctrl = onCleanup(@() delete(ctrl)); %#ok<NASGU>
ctrl.waitUntilReady();
bank = mabr.stim.demoStimuli(cfg,'Frequencies',8,'Levels',[30 60],'PipDuration',0.002);
ctrl.setStimuli(bank);
ctrl.Schedule.Strategy        = 'conventional';
ctrl.Schedule.Repetitions     = 6;
ctrl.Schedule.ISI             = 0.02;
ctrl.Schedule.build();
ctrl.Schedule.TestingFrameDelay = 0.001;
ctrl.Session.Subject.ID = 'SUBJ-ID-4242';
ctrl.Session.OutputPath = char(out);
ctrl.Session.Folders = mabr.FolderScheme();        % a session folder of its own, as the app gives it
ctrl.Session.FolderContext = mabr.FolderScheme.context('Subject','SUBJ-ID-4242');

ctrl.start();
assert(labclient.Sync.suspended(),'sending is not held while a schedule runs');
waitState(ctrl,mabr.ui.ProgState.SchedComplete,90);
assert(~labclient.Sync.suspended(),'sending is still held after the schedule rested');
info = ctrl.LastLabInfo;
files = dir(fullfile(out,'**','*.abr'));
assert(info.Testing && numel(info.Files) == numel(files) && numel(files) == 2 && info.Subject == "SUBJ-ID-4242", ...
    'the rest handed over %d file(s) of %d for %s',numel(info.Files),numel(files),string(info.Subject));
assert(startsWith(info.Folder,char(out)) && ~strcmp(info.Folder,char(out)) && ...
    numel(dir(fullfile(info.Folder,'*.abr'))) == 2,'the rest handed over the session folder %s',info.Folder);
assert(height(labclient.Outbox.list(Tool="mabr")) == c0 && numel(fake.Events) == n0 && ...
    ~isfile(fullfile(info.Folder,'.labdb-session.json')),'a Test Mode session was recorded');
fprintf('  PASS Part D1: a Test Mode schedule holds sending while it runs, releases it at rest, records nothing\n');

% the same rest in a real mode: one recording, what MABR knows, nothing else
info.Testing = false;
assert(mabr.lab.recordRecording(info),'the session was not recorded');
assert(height(labclient.Outbox.list(State="pending",Tool="mabr")) == 1,'expected one record waiting');
mabr.lab.flush(Budget=10);
assert(numel(fake.Events) == n0 + 1,'the recording was not sent');
ev = fake.Events(end);
d = ev.detail;
assert(ev.event_type == "recording" && ev.subject_id == "SUBJ-ID-4242" && d.acquisition_system_code == "mabr" && ...
    d.modality == "ephys" && d.sample_rate_hz == cfg.ADCSampleRate && d.duration_s > 0 && ~isempty(char(d.stimulus_protocol)), ...
    'the recording event: %s',jsonencode(d));
mine = fake.Sessions(fake.Sessions.subject_id == "SUBJ-ID-4242",:);
assert(height(mine) == 1 && ev.session_id == mine.session_id,'the recording is not one session of its subject');
assert(~isfield(d,'n_channels') && ~isfield(d,'probe_id'),'a recording says more than MABR knows');
assert(nnz(endsWith(rigPaths(fake,n0),".abr")) == 2,'the two .abr files are the outputs');
info.StimulationOnly = true;
assert(~mabr.lab.recordRecording(info),'a stimulation-only session was recorded');
fprintf('  PASS Part D2: a real-mode session is one recording of its .abr files; stimulation only is not recorded\n');

% an abort rests too, and releases sending
ctrl.Schedule.Repetitions = 60;
ctrl.Schedule.build();
ctrl.Schedule.TestingFrameDelay = 0.001;
ctrl.start();
assert(labclient.Sync.suspended(),'sending is not held');
ctrl.abort();
waitState(ctrl,mabr.ui.ProgState.Idle,60);
assert(~labclient.Sync.suspended(),'sending is still held after an abort');
fprintf('  PASS Part D3: an abort is a rest, and sending goes on\n');

% two schedules of one session never give two outputs at one path, and the notes journal is no output
ctrl.Schedule.Repetitions = 6;
ctrl.Schedule.build();
ctrl.Schedule.TestingFrameDelay = 0.001;
ctrl.start();
waitState(ctrl,mabr.ui.ProgState.SchedComplete,90);
info2 = ctrl.LastLabInfo;
assert(~isfield(info2,'Notes'),'the notes journal is handed to the database');
info2.Testing = false;
assert(mabr.lab.recordRecording(info2),'the second schedule was not recorded');
mabr.lab.flush(Budget=10);
p = rigPaths(fake,n0);
assert(numel(unique(p)) == numel(p) && ~any(endsWith(p,".notes")) && nnz(endsWith(p,".abr")) == 4, ...
    'two schedules of one session gave %d outputs, %d distinct paths',numel(p),numel(unique(p)));
assert(nnz(fake.Sessions.subject_id == "SUBJ-ID-4242") == 1 && fake.Events(end).session_id == ev.session_id, ...
    'two schedules of one session folder are not one session in the database');
fprintf('  PASS Part D4: two schedules of one session never register one path twice; no notes journal\n');

% the input monitor streams too: nothing is sent until it stops
ctrl.startMonitor();
assert(labclient.Sync.suspended(),'sending is not held while the input monitor streams');
ctrl.stopMonitor();
assert(~labclient.Sync.suspended(),'sending is still held after the input monitor stopped');
fprintf('  PASS Part D5: the input monitor holds sending while it streams\n');
end

function p = rigPaths(fake,n0)
% The paths of the files the events of this part (after the first N0) registered.
mine = [fake.Events(n0+1:end).event_id];
p = fake.Artifacts.relative_path(ismember(fake.Artifacts.produced_by_event_id,mine));
end

function partE_sender()
% A sender that ran before is running again once an isolate is released.
if ~mabr.lab.available(), return; end
labclient.Sync.start();
t = timerfindall('Name','labclient.Sync');
if isempty(t)
    fprintf('  SKIPPED Part E: sending is held manual by an isolate outside this test\n');
    return
end
stop = onCleanup(@() labclient.Sync.stop());
g = mabr.lab.isolate();
clear g
t = timerfindall('Name','labclient.Sync');
assert(~isempty(t) && any(strcmp({t.Running},'on')),'a sender that ran before is not running after an isolate was released');
fprintf('  PASS Part E: a sender that ran before runs again after isolate is released\n');
end

function waitState(ctrl,state,timeout)
t0 = tic;
while ctrl.State ~= state && toc(t0) < timeout
    pause(0.05);
end
assert(ctrl.State == state,'expected %s within %g s, still %s',string(state),timeout,string(ctrl.State));
end
