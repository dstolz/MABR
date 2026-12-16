function ok = start(opts)
% mabr.lab.start  Register MABR with the lab database client and start its sender.
%
%   ok = mabr.lab.start(Parent=fig)   once, when an app's window opens. The
%   sender (a timer) starts only when the database is turned on on this
%   computer. OK is false, and nothing happens, when the client is not
%   available. Never throws.
arguments
    opts.Parent = []
end
ok = false;
try
    if ~mabr.lab.available(), return; end
    labclient.Sync.registerTool("mabr");
    labclient.Sync.start(Parent=opts.Parent,IfEnabled=true);
    ok = true;
catch me
    mabr.log.vprintf(2,'Lab database: could not start (%s).',me.message);
end
end
