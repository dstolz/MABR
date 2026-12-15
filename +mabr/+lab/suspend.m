function busy = suspend()
% mabr.lab.suspend  Nothing is sent to the lab database until BUSY is cleared.
%
%   busy = mabr.lab.suspend   called when a schedule or an analysis job begins.
%   Keep BUSY in the object that owns the run, so it is cleared when the run
%   ends, an error included. [] (and nothing to clear) when the client is not
%   available. Never throws.
busy = [];
try
    if mabr.lab.available(), busy = labclient.Sync.suspend(); end
catch me
    mabr.log.vprintf(2,'Lab database: could not suspend sending (%s).',me.message);
end
end
