function h = lamp(grid,opts)
% mabr.lab.lamp  The lab database's lamp, in cell (Row,Column) of the uigridlayout GRID.
%
%   h = mabr.lab.lamp(grid,Row=1,Column=2,Parent=fig)   the client's lamp
%   (labclient.Lamp): the database's state and what waits to be sent; a click
%   opens the Database window, and making it starts the sender when the
%   database is turned on here. When the client is not available the same
%   place holds a grey button, "Database: not available", whose tooltip and
%   click say why. H is [] only when no button could be made. Never throws.
%
%   See also mabr.lab.openWindow, mabr.lab.start.
arguments
    grid
    opts.Row (1,1) double = 1
    opts.Column (1,1) double = 1
    opts.Parent = []
end
h = [];
try
    [ok,why] = mabr.lab.available();
    if ok
        mabr.lab.start(Parent=opts.Parent);
        h = labclient.Lamp(grid,Row=opts.Row,Column=opts.Column,Parent=opts.Parent);
        return
    end
    if isempty(grid) || ~isgraphics(grid), return; end
    h = uibutton(grid,'Text','Database: not available','FontSize',11, ...
        'FontColor',[0.45 0.45 0.45],'Tag','LabClientLamp', ...
        'Tooltip',[char(why) ' MABR works the same without it.'], ...
        'ButtonPushedFcn',@(~,~) mabr.lab.openWindow(Parent=opts.Parent));
    h.Layout.Row = opts.Row;
    h.Layout.Column = opts.Column;
catch me
    mabr.log.vprintf(2,'Lab database: no lamp (%s).',me.message);
end
end
