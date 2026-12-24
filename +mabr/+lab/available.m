function [ok,why] = available(opts)
% mabr.lab.available  Whether the lab database client can be used here.
%
%   [ok,why] = mabr.lab.available   OK is false, with WHY one sentence for a
%   person, when this MATLAB is older than R2024b, has no Database Toolbox,
%   or the submodule external/CarasLabDB-client is not checked out. It never
%   throws, and the answer is kept for the rest of the MATLAB session.
%
%   This is the one place the client is loaded: through useLabClient in the
%   submodule, never through the path MABR.m builds (which leaves the
%   submodule out), and MABR is registered with it here. The package mabr.lab is MABR's only door to the lab
%   database; nothing else in MABR names labclient.
%
%   Name=Value (tests): Folder=ROOT looks in another program root and keeps
%   nothing; with Remember=true the answer is kept as the answer for this
%   MATLAB (a missing submodule, as the apps then see it); Reset=true forgets
%   what was kept.
%
%   See also mabr.lab.start, mabr.lab.recordRecording, mabr.lab.recordAnalysis.
arguments
    opts.Folder (1,1) string = ""
    opts.Remember (1,1) logical = false
    opts.Reset (1,1) logical = false
end
persistent known reason
if opts.Reset, known = []; reason = ""; end
if opts.Folder == "" && ~isempty(known)
    ok = known;  why = reason;
    return
end
root = opts.Folder;
if root == ""
    root = string(fileparts(fileparts(fileparts(mfilename('fullpath')))));
end
ok = false;
try
    if verLessThan('matlab','24.2')
        why = "The lab database needs MATLAB R2024b or later; this is " + string(version('-release')) + ".";
    elseif ~license('test','Database_Toolbox')
        why = "The lab database needs the Database Toolbox, which this MATLAB does not have.";
    else
        folder = fullfile(root,'external','CarasLabDB-client');
        if isfile(fullfile(folder,'useLabClient.m'))
            addpath(folder);
            [ok,why] = useLabClient(23);
            if ok, register(); end          % so that flush alone sends what waits
        else
            why = "The lab database client is missing: run git submodule update --init.";
        end
    end
catch me
    ok = false;
    why = "The lab database client could not be loaded: " + string(me.message);
end
if opts.Folder == "" || opts.Remember
    known = ok;  reason = why;
end
end
