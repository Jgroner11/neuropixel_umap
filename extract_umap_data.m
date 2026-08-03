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
n_units = height(units);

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

% units have id's which do not map to their index position because of
% missing cluster_ids, so need to convert from the id to an index
[~, unit_idx] = ismember(all_spike_identity, units.cluster_id);

valid = bin_idx >= 1 & bin_idx <= n_bins & unit_idx > 0;
assert(all(valid), 'A spike fell outside the expected bin range or had no matching unit');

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

% Soft normalization per unit (see README.md)
soft_norm_constant = 5;

unit_range = max(smoothed_spikes, [], 2) - min(smoothed_spikes, [], 2);
normalized_spikes = smoothed_spikes ./ (unit_range + soft_norm_constant);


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


%% Zone label per bin

zone_cols = contains(excel.Properties.VariableNames, 'Zone') & ~contains(excel.Properties.VariableNames, 'Choice');
zone_data_at_bins = excel{frame_idx, zone_cols};
[is_in_zone, zone_labels] = max(zone_data_at_bins, [], 2);
zone_labels(is_in_zone == 0) = 0;


%% Block label per bin

% Block = which patch (1-4) is currently rewarding
[~, bin_trial_row] = ismember(excel.trial_number(frame_idx), trials.SessionTrial);
block_labels = trials.RewardingPatch(bin_trial_row);



%% Export the data
writematrix(normalized_spikes, 'data/binned_spikes.csv');
writematrix(zone_labels, 'data/zone_labels.csv');
writematrix(block_labels, 'data/block_labels.csv');
