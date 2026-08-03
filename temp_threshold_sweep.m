%% Load data (run once)
if ~exist('data', 'var')
    data = load('data/np_data_jacob_2026_05_26.mat');
end

%% Extract
np_data_reduced = data.np_data_reduced;

excel = np_data_reduced.excel;
trials = np_data_reduced.trials;
metadata = np_data_reduced.metadata;

% Estimated port positions (body-center x, y)
port_positions = [
     39.9,   88.4;  % Port 1
    -14.2,   88.3;  % Port 2
   -136,     82.7;  % Port 3
    -87,     85.8;  % Port 4
   -134,    -60.5;  % Port 5
    -85.8,  -63.1;  % Port 6
     41,    -61.3;  % Port 7
    -13.3,  -63.1;  % Port 8
];

bin_size_ms = 100;

trial_durations = metadata.SelectedTrialDurations;
session_length_sec = trials.TrialStartGlobalTime(end) + trial_durations(end);
n_bins = ceil(session_length_sec * 1000 / bin_size_ms);


%% Positions

[~, trial_row] = ismember(excel.trial_number, trials.SessionTrial);
excel_global_time = trials.TrialStartGlobalTime(trial_row) + excel.frame_time_in_trial;

bin_times_sec = ((1:n_bins) - 0.5) * bin_size_ms / 1000;
frame_idx = interp1(excel_global_time, 1:height(excel), bin_times_sec, 'nearest', 'extrap');

x_pos = excel.("X center")(frame_idx);
y_pos = excel.("Y center")(frame_idx);
positions = [x_pos, y_pos];


%% Threshold sweep

threshold_values = [1, 5, 10];

dx = positions(:, 1) - port_positions(:, 1)';
dy = positions(:, 2) - port_positions(:, 2)';
distances = sqrt(dx.^2 + dy.^2);
[min_dist, nearest_port] = min(distances, [], 2);

for i = 1:numel(threshold_values)
    threshold_distance = threshold_values(i);

    port_labels = nearest_port;
    port_labels(min_dist >= threshold_distance) = 0;

    writematrix(port_labels, sprintf('data/port_labels_threshold_%d.csv', threshold_distance));
end
