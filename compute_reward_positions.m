%% Load data (run once)
if ~exist('data', 'var')
    data = load('data/np_data_jacob_2026_05_26.mat');
end

%% Extract
np_data_reduced = data.np_data_reduced;

excel = np_data_reduced.excel;
trials = np_data_reduced.trials;
units = np_data_reduced.units;
metadata = np_data_reduced.metadata;

%% Position at reward, per port

% Map each video frame to global session time (same pattern as extract_umap_data.m)
[~, trial_row] = ismember(excel.trial_number, trials.SessionTrial);
excel_global_time = trials.TrialStartGlobalTime(trial_row) + excel.frame_time_in_trial;

for port = 1:8
    fprintf('--- Port %d ---\n', port);
    port_trials = trials(trials.Port == port, :);

    for i = 1:height(port_trials)
        reward_time_global = port_trials.TrialStartGlobalTime(i) + port_trials.RewardTimeInTrial(i);
        frame_idx = interp1(excel_global_time, 1:height(excel), reward_time_global, 'nearest', 'extrap');

        x_nose = excel.("X nose")(frame_idx);
        y_nose = excel.("Y nose")(frame_idx);

        x_center = excel.("X center")(frame_idx);
        y_center = excel.("Y center")(frame_idx);

        fprintf('Trial %d: nose (%.2f, %.2f), body (%.2f, %.2f)\n', ...
            port_trials.SessionTrial(i), x_nose, y_nose, x_center, y_center);
    end
end
