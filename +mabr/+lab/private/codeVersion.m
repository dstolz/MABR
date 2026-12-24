function v = codeVersion(commit)
% The code version a record carries: COMMIT as the results file names it, with
% -dirty when MABR's working tree is at that commit now and its tracked files
% have uncommitted changes. In every other case (the tree is at another commit
% by now, git cannot say, COMMIT is "unknown") it is COMMIT exactly: nothing is
% said of a commit the tree is no longer at. Asked of git for each record, in
% one call: the tree can change while MATLAB is open. Never throws.
v = string(commit);
try
    c = char(v);
    if isempty(regexp(c,'^[0-9a-f]{4,40}$','once')), return; end
    % "# branch.oid <commit>", then one line per changed tracked file ("1", "2"
    % or "u" first); a warning git prints among them is neither
    [st,out] = system(sprintf( ...
        'git --no-optional-locks -C "%s" status --porcelain=v2 --branch --untracked-files=no',mabr.Config.root));
    if st ~= 0, return; end
    head = regexp(out,'^# branch\.oid ([0-9a-f]+)','tokens','once','lineanchors');
    if ~isempty(head) && strncmp(head{1},c,numel(c)) && ...
            ~isempty(regexp(out,'^[12u] ','once','lineanchors'))
        v = v + "-dirty";
    end
catch me
    mabr.log.vprintf(2,'Lab database: git could not say whether the code is changed (%s).',me.message);
end
end
