function openWindow(parent)
% mabr.lab.openWindow  The Database window (File > Database...), or the reason there is none.
%
%   mabr.lab.openWindow(parentFigure)   opens the labclient settings window,
%   at the place it was last left (mabr.ui.WindowPos, name 'Database'). When
%   the client is not available it says why instead. Never throws.
try
    [ok,why] = mabr.lab.available();
    if ~ok
        if ~isempty(parent) && isgraphics(parent)
            uialert(parent,char(why),'Lab database','Icon','info');
        else
            mabr.log.vprintf(1,'%s',why);
        end
        return
    end
    mabr.lab.start(parent);
    p = labclient.Panel.open(Parent=parent);
    f = p.Fig;
    if ~isappdata(f,'MABRPositioned')
        mabr.ui.WindowPos.restore(f,'Database',f.Position);
        setappdata(f,'MABRPositioned',true);
        addlistener(f,'ObjectBeingDestroyed',@(s,~) mabr.ui.WindowPos.remember(s,'Database'));
    end
catch me
    mabr.log.vprintf(1,'The Database window could not be opened: %s',me.message);
end
end
