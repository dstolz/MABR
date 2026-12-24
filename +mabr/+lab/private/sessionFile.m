function file = sessionFile(folder)
% The door's own file in an acquisition's session folder. Not .labdb.json, the
% list recordAnalysis keeps beside results files.
file = fullfile(char(string(folder)),'.labdb-session.json');
end
