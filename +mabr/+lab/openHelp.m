function openHelp(topic,opts)
% mabr.lab.openHelp  Help about the lab database (the Help menu of both windows).
%
%   mabr.lab.openHelp(topic,Parent=fig)   TOPIC "page" (default) opens MABR's
%   page about the lab database in the web browser. "lamp" and
%   "database_window" open the client's own help about its lamp and its
%   Database window (labclient.Help); without the client, MABR's page. Never
%   throws.
%
%   See also mabr.lab.openWindow, mabr.lab.lamp.
arguments
    topic (1,1) string = "page"
    opts.Parent = []
end
% The repository's document, not mabr.ui.wikiURL: MABR's wiki has no page
% about the lab database.
page = 'https://github.com/dstolz/MABR/blob/master/docs/Lab-Database.md';
try
    if any(topic == ["lamp" "database_window"]) && mabr.lab.available()
        labclient.Help.open(topic,opts.Parent);      % says so itself when it cannot
        return
    end
    web(page,'-browser');
catch me
    mabr.log.vprintf(1,'Lab database: help could not be opened (%s). The page is %s',me.message,page);
end
end
