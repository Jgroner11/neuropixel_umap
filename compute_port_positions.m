%% Session
% One of:
%   data/reduced_np_data_17_05_2026.mat
%   data/reduced_np_18_05_2025.mat        (blackout frame says 2026_05_18)
%   data/reduced_np_data_25_05_2026.mat
session_path = 'data/reduced_np_data_17_05_2026.mat';

% DeepLabCut drops confidence when the headstage is occluded, and one badly
% tracked frame shifts a mean far more than it shifts a median, so low
% confidence frames are left out of the average entirely.
min_likelihood = 0.9;

% Only trials where a reward was actually delivered. On unrewarded trials
% RewardTimeInTrial is still finite, but it no longer marks the moment the
% mouse was at the port collecting, which is the thing being averaged.
rewarded_only = true;


%% Load data (run once per session)
if ~exist('loaded_path', 'var') || ~strcmp(loaded_path, session_path)
    data = load(session_path);
    loaded_path = session_path;
end

np_data_reduced = data.np_data_reduced;

excel = np_data_reduced.excel;
trials = np_data_reduced.trials;


%% Frame at reward, per trial

% Map each video frame to global session time (same pattern as extract_umap_data.m)
[is_matched, trial_row] = ismember(excel.trial_number, trials.SessionTrial);
assert(all(is_matched), '%d video frames reference a trial not present in `trials`', ...
    sum(~is_matched));

excel_global_time = trials.TrialStartGlobalTime(trial_row) + excel.frame_time_in_trial;
assert(issorted(excel_global_time, 'strictascend'), ...
    'Frame times are not strictly increasing, so interp1 cannot index by time');

% Nearest video frame to each trial's reward
reward_time_global = trials.TrialStartGlobalTime + trials.RewardTimeInTrial;
reward_frame = interp1(excel_global_time, 1:height(excel), reward_time_global, ...
    'nearest', 'extrap');

head_x = excel.headstage_x(reward_frame);
head_y = excel.headstage_y(reward_frame);
head_likelihood = excel.headstage_likelihood(reward_frame);


%% Average head position per port

usable = head_likelihood >= min_likelihood;
if rewarded_only
    usable = usable & trials.ReceivedReward == 1;
end

fprintf('%d of %d trials usable (%d below likelihood %.2f)\n\n', ...
    sum(usable), height(trials), sum(head_likelihood < min_likelihood), min_likelihood);

port_positions = nan(8, 2);
port_spread = nan(8, 2);
port_n = zeros(8, 1);

for port = 1:8
    at_port = usable & trials.Port == port;

    port_n(port) = sum(at_port);
    port_positions(port, :) = [mean(head_x(at_port)), mean(head_y(at_port))];
    port_spread(port, :) = [std(head_x(at_port)), std(head_y(at_port))];
end


%% Report
% The spread is the check that matters: a port whose trials really do cluster
% at one spot gives a small std, while a large one means the average is
% sitting between two places the mouse actually was.
fprintf('port    n        x        y     std x    std y\n');
for port = 1:8
    fprintf('%4d %4d %8.1f %8.1f %8.1f %8.1f\n', port, port_n(port), ...
        port_positions(port, 1), port_positions(port, 2), ...
        port_spread(port, 1), port_spread(port, 2));
end

% Same layout as port_positions in extract_umap_data.m, ready to paste
fprintf('\nport_positions = [\n');
for port = 1:8
    fprintf('    %8.1f, %8.1f;  %%%% Port %d\n', ...
        port_positions(port, 1), port_positions(port, 2), port);
end
fprintf('];\n');
