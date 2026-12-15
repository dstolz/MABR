function g = isolate()
% mabr.lab.isolate  Test support: the client's settings, folder, password and sender are temporary.
%
%   g = mabr.lab.isolate   until G is cleared, the lab database client reads no
%   settings of this computer, uses an empty outbox folder and a password kept
%   in memory, and starts no sender: a test cannot reach the lab's server or
%   change what a person has set up. The database is off in them until a
%   test turns it on. [] when the client is not available.
g = [];
try
    if ~mabr.lab.available(), return; end
    h = {labclient.Prefs.useTemporary(),labclient.DB.useTemporary(), ...
         labclient.Secrets.useFake(),labclient.Sync.useManual()};
    g = onCleanup(@() release(h));
catch me
    mabr.log.vprintf(2,'Lab database: could not isolate (%s).',me.message);
end
end

function release(h)
for k = numel(h):-1:1
    if isvalid(h{k}), delete(h{k}); end
end
end
