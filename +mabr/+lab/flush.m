function flush(seconds)
% mabr.lab.flush  Send what waits in the outbox now, for SECONDS at most (default 5).
%
%   For a script that has just finished (a batch with no window, so no timer):
%   it does nothing while sending is suspended, so a job running in an app is
%   never disturbed, and nothing when the database is off. Never throws.
if nargin < 1, seconds = 5; end
try
    if mabr.lab.available() && labclient.Sync.enabled() && ~labclient.Sync.suspended()
        labclient.Sync.flush(Budget=seconds);
    end
catch me
    mabr.log.vprintf(2,'Lab database: flush failed (%s).',me.message);
end
end
