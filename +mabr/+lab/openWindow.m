function openWindow(opts)
% mabr.lab.openWindow  The Database window (File > Lab Database...), or the reason there is none.
%
%   mabr.lab.openWindow(Parent=fig)   opens the labclient settings window,
%   at the place it was last left (mabr.ui.WindowPos, name 'Database'). When
%   the client is not available it says why instead. Never throws.
arguments
    opts.Parent = []
end
parent = opts.Parent;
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
    mabr.lab.start(Parent=parent);
    p = labclient.Panel.open(Parent=parent);
    f = p.Fig;
    if ~isappdata(f,'MABRPositioned')
        % (never smaller than the client opens it: a size remembered from an
        % older client would cut its buttons off)
        mabr.ui.WindowPos.restore(f,'Database',f.Position,f.Position(3:4));
        setappdata(f,'MABRPositioned',true);
        addlistener(f,'ObjectBeingDestroyed',@(s,~) mabr.ui.WindowPos.remember(s,'Database'));
    end
catch me
    mabr.log.vprintf(1,'The Database window could not be opened: %s',me.message);
end
end
