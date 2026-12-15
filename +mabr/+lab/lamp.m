function h = lamp(grid,column,parent)
% mabr.lab.lamp  The database status light, in cell (1,COLUMN) of the uigridlayout GRID.
%
%   h = mabr.lab.lamp(grid,column,parentFigure)   the labclient.Lamp, or [] when
%   the client is not available (then there is no light, and Database... says
%   why). Clicking it opens the Database window. Never throws.
h = [];
try
    if ~mabr.lab.start(parent), return; end
    h = labclient.Lamp(grid,Row=1,Column=column,Parent=parent);
catch me
    mabr.log.vprintf(2,'Lab database: no status light (%s).',me.message);
end
end
