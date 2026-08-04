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


%% Add rewarding patch

% Patch = which pair of ports (1-2, 3-4, 5-6, 7-8) is rewarding, by
% SessionTrial block
rewarding_patch = zeros(height(trials), 1);
rewarding_patch(trials.SessionTrial >= 1   & trials.SessionTrial <= 80)  = 2; % ports 3,4
rewarding_patch(trials.SessionTrial >= 81  & trials.SessionTrial <= 160) = 1; % ports 1,2
rewarding_patch(trials.SessionTrial >= 161 & trials.SessionTrial <= 240) = 4; % ports 7,8
rewarding_patch(trials.SessionTrial >= 241 & trials.SessionTrial <= 320) = 3; % ports 5,6
rewarding_patch(trials.SessionTrial >= 321 & trials.SessionTrial <= 400) = 2; % ports 3,4
rewarding_patch(trials.SessionTrial >= 401)                              = 1; % ports 1,2

trials.RewardingPatch = rewarding_patch;


bin_size_ms = 100;


%% Accumulate spikes

trial_durations = metadata.SelectedTrialDurations;
session_length_sec = trials.TrialStartGlobalTime(end) + trial_durations(end);

n_bins = ceil(session_length_sec * 1000 / bin_size_ms);

units_filtered = units(ismember(units.group, {'good', 'mua'}), :);
n_units = height(units_filtered);

% Concatenate the spikes into a single big list
global_spike_time = cell(height(trials), 1);
global_spike_identity = cell(height(trials), 1);
for trial_id = 1:height(trials)
    global_spike_time{trial_id} = trials.SpikeTime{trial_id} + trials.TrialStartGlobalTime(trial_id);
    global_spike_identity{trial_id} = trials.SpikeIdentity{trial_id};
end
all_spike_time = vertcat(global_spike_time{:});
all_spike_identity = vertcat(global_spike_identity{:});

% identify which bin each spike belongs to
bin_idx = floor(all_spike_time * 1000 / bin_size_ms) + 1;
assert(all(bin_idx >= 1 & bin_idx <= n_bins), 'A spike fell outside the expected bin range');

% from units filtered out for quality (unit_idx == 0) are expected and
% simply excluded below, not an error.
[~, unit_idx] = ismember(all_spike_identity, units_filtered.cluster_id);
valid = unit_idx > 0;

binned_spikes = accumarray([unit_idx(valid), bin_idx(valid)], 1, [n_units, n_bins]);


%% Smooth spikes

% Gaussian kernel along the time axis, applied per unit (see README.md)
sigma_bins = 2;
kernel_radius = ceil(3 * sigma_bins);
kernel_x = -kernel_radius:kernel_radius;
gaussian_kernel = exp(-kernel_x.^2 / (2 * sigma_bins^2));
gaussian_kernel = gaussian_kernel / sum(gaussian_kernel);

smoothed_spikes = conv2(binned_spikes, gaussian_kernel, 'same');


%% Normalize spikes

% Z-score normalization per unit (see PREPROCESSING.md)
normalized_spikes = (smoothed_spikes - mean(smoothed_spikes, 2)) ./ std(smoothed_spikes, 0, 2);


%% Positions

% Map each video frame to global session time (same pattern as spikes)
[~, trial_row] = ismember(excel.trial_number, trials.SessionTrial);
excel_global_time = trials.TrialStartGlobalTime(trial_row) + excel.frame_time_in_trial;

% Bin center times, in seconds to match excel_global_time
bin_times_sec = ((1:n_bins) - 0.5) * bin_size_ms / 1000;

% Nearest video frame to each bin center
frame_idx = interp1(excel_global_time, 1:height(excel), bin_times_sec, 'nearest', 'extrap');

x_pos = excel.("X center")(frame_idx);
y_pos = excel.("Y center")(frame_idx);
positions = [x_pos, y_pos];


%% Port label per bin

% Label a bin with its nearest port if within threshold_distance of it,
% otherwise 0 (no port). Based directly on positions + port_positions,
% since the excel "In zone" columns were found to be unreliable.
threshold_distance = 3;

dx = positions(:, 1) - port_positions(:, 1)';
dy = positions(:, 2) - port_positions(:, 2)';
distances = sqrt(dx.^2 + dy.^2);

[min_dist, nearest_port] = min(distances, [], 2);
port_labels = nearest_port;
port_labels(min_dist >= threshold_distance) = 0;


%% Patch label per bin

% Which patch (1-4, i.e. pair of ports) is currently rewarding
[~, bin_trial_row] = ismember(excel.trial_number(frame_idx), trials.SessionTrial);
patch_labels = trials.RewardingPatch(bin_trial_row);


%% Outcome label per bin

% For bins in the final block (trials 401-458): 1 (correct) if that
% trial's visited port matches the currently-rewarding patch, 2
% (incorrect) if not. All other bins are 0.
bin_session_trial = trials.SessionTrial(bin_trial_row);
in_final_block = bin_session_trial >= 401 & bin_session_trial <= 458;

bin_visited_patch = ceil(trials.Port(bin_trial_row) / 2);
is_correct = bin_visited_patch == trials.RewardingPatch(bin_trial_row);

outcome_labels = zeros(n_bins, 1);
outcome_labels(in_final_block & is_correct) = 1;
outcome_labels(in_final_block & ~is_correct) = 2;


%% Export the data
writematrix(normalized_spikes, 'data/binned_spikes.csv');
writematrix(port_labels, 'data/port_labels.csv');
writematrix(patch_labels, 'data/patch_labels.csv');
writematrix(outcome_labels, 'data/outcome_labels.csv');
