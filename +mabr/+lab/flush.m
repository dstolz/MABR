function flush(opts)
% mabr.lab.flush  Send what waits in the outbox now, for Budget seconds at most (default 5).
%
%   mabr.lab.flush(Budget=10)   for a script that has just finished (a batch
%   with no window, so no timer): it does nothing while sending is suspended,
%   so a job running in an app is never disturbed, and nothing when the
%   database is off. Never throws.
arguments
    opts.Budget (1,1) double {mustBeNonnegative} = 5
end
try
    if mabr.lab.available() && labclient.Sync.enabled() && ~labclient.Sync.suspended()
        labclient.Sync.flush(Budget=opts.Budget);
    end
catch me
    mabr.log.vprintf(2,'Lab database: flush failed (%s).',me.message);
end
end
