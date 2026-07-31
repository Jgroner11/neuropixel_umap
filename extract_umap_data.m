%% Load data (run once)
if ~exist('data', 'var')
    data = load('data/np_data_jacob_2026_05_26.mat');
end

%% Explore
np_data_reduced = data.np_data_reduced;

excel = np_data_reduced.excel;
trials = np_data_reduced.trials;
units = np_data_reduced.units;
metadata = np_data_reduced.metadata;

%% Accumulate spikes
bin_size_ms = 100;

trial_durations = metadata.SelectedTrialDurations;
session_length_sec = trials.TrialStartGlobalTime(end) + trial_durations(end);

n_bins = ceil(session_length_sec * 1000 / bin_size_ms);
n_units = height(units);

binned_spikes = zeros([n_units, n_bins]);
for trial_id = 1:height(trials)
    for spike_id = 1:numel(trials.SpikeIdentity{trial_id})
        spike_time = trials.TrialStartGlobalTime(trial_id) + trials.SpikeTime{trial_id}(spike_id);
        bin = ceil(spike_time * 1000 / bin_size_ms);
        spike_unit = find(units.cluster_id == trials.SpikeIdentity{trial_id}(spike_id));
        
        binned_spikes(spike_unit, bin) = binned_spikes(spike_unit, bin) + 1;
    end
end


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




%% Export the data
writematrix(binned_spikes, 'data/binned_spikes.csv');
writematrix(zone_labels, 'data/zone_labels.csv');