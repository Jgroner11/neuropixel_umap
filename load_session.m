function np_data_reduced = load_session(session_path)
%LOAD_SESSION Load a reduced session dataset, cached between calls.
%   Each .mat is 190-280 MB, so the loaded struct is kept in a persistent
%   variable and re-read only when a different session is asked for. This
%   replaces the `if ~exist('data', 'var')` guard the scripts each carried:
%   that cached per workspace, so every script paid the load once.
%
%   Run `clear load_session` to drop the cached session.

    persistent cached_path cached_data

    if isempty(cached_path) || ~strcmp(cached_path, session_path)
        fprintf('Loading %s\n', session_path);
        contents = load(session_path);

        assert(isfield(contents, 'np_data_reduced'), ...
            '%s holds no np_data_reduced variable (found: %s)', ...
            session_path, strjoin(fieldnames(contents)', ', '));

        cached_data = contents.np_data_reduced;
        cached_path = session_path;
    end

    np_data_reduced = cached_data;
end
