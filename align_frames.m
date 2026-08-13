function [excel, excel_global_time] = align_frames(excel, trials)
%ALIGN_FRAMES Put video frames on the session clock, dropping unselected trials.
%   [EXCEL, EXCEL_GLOBAL_TIME] = ALIGN_FRAMES(EXCEL, TRIALS) returns the frame
%   table restricted to trials that survived selection, alongside each frame's
%   time on the global session clock. Index EXCEL_GLOBAL_TIME with interp1 to
%   find the frame nearest any session time.
%
%   The video runs past the end of the selected set -- 2026_05_17 tracks 411
%   trials where only 410 survived -- so trailing frames have no trial to
%   attach to and are dropped. An unmatched trial from inside the selected
%   range would mean the two numberings disagree, which dropping frames would
%   paper over rather than fix, so that errors instead.
%
%   Calling this on an already-aligned table is a no-op.

    [is_matched, trial_row] = ismember(excel.trial_number, trials.SessionTrial);

    unmatched = unique(excel.trial_number(~is_matched));
    inside_range = unmatched(unmatched <= max(trials.SessionTrial));
    assert(isempty(inside_range), ...
        'Frames reference unselected trials inside the session: %s', mat2str(inside_range'));

    excel = excel(is_matched, :);
    trial_row = trial_row(is_matched);

    excel_global_time = trials.TrialStartGlobalTime(trial_row) + excel.frame_time_in_trial;
    assert(issorted(excel_global_time, 'strictascend'), ...
        'Frame times are not strictly increasing, so interp1 cannot index by time');
end
