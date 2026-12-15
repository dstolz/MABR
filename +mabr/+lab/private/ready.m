function tf = ready()
% Whether a record can be kept now: the client is usable, this program is
% registered with it, and a person has turned the database on here. Never throws.
tf = false;
try
    if ~mabr.lab.available(), return; end
    labclient.Sync.registerTool("mabr");
    tf = labclient.Sync.enabled();
catch me
    mabr.log.vprintf(2,'Lab database: not ready (%s).',me.message);
end
end
