%% Session
% One of:
%   data/reduced_np_data_17_05_2026.mat
%   data/reduced_np_18_05_2025.mat        (blackout frame says 2026_05_18)
%   data/reduced_np_data_25_05_2026.mat
session_path = 'data/reduced_np_data_17_05_2026.mat';

np_data_reduced = load_session(session_path);

excel = np_data_reduced.excel;
trials = np_data_reduced.trials;
units = np_data_reduced.units;
metadata = np_data_reduced.metadata;

% Port positions (headstage x, y in pixels), averaged over this session's own
% trials rather than hardcoded: the tracking is in pixels of each session's
% video frame, so the positions differ from session to session.
port_positions = compute_port_positions(excel, trials);


%% Add block structure

% Both the block runs below and session_length_sec take the last row to be the
% last trial of the session.
assert(issorted(trials.SessionTrial, 'strictascend'), ...
    'Trials are not in session order, so contiguous blocks cannot be read off');

% Which patch (pair of ports) is rewarding, read from the data rather than
% hardcoded. CorrectBlock is a two-port signature, 10*lower + upper, so 56
% means ports 5 and 6 pay out, which is patch 3. Patch p covers ports 2p-1
% and 2p.
trials.RewardingPatch = ceil(floor(trials.CorrectBlock / 10) / 2);

% Blocks are contiguous runs of the same rewarding pair
trials.Block = cumsum([1; diff(trials.CorrectBlock) ~= 0]);


bin_size_ms = 100;


%% Accumulate spikes

trial_durations = metadata.SelectedTrialDurations;
session_length_sec = trials.TrialStartGlobalTime(end) + trial_durations(end);

n_bins = ceil(session_length_sec * 1000 / bin_size_ms);

% The export already restricted units to GOOD/MUA and dropped the spikes of
% everything else (metadata.UnitGroupFilter), so there is no filtering to do
% here beyond what arrived in the file.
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
assert(all(bin_idx >= 1 & bin_idx <= n_bins), 'A spike fell outside the expected bin range');

% Kept as a guard rather than a filter: the export should leave no spike
% without a matching unit (unit_idx == 0), but dropping any that appear is
% safer than indexing with a zero.
[~, unit_idx] = ismember(all_spike_identity, units.cluster_id);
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

% Map each video frame to global session time, dropping frames from trials
% that did not survive selection
[excel, excel_global_time] = align_frames(excel, trials);

% Bin center times, in seconds to match excel_global_time
bin_times_sec = ((1:n_bins) - 0.5) * bin_size_ms / 1000;

% Nearest video frame to each bin center
frame_idx = interp1(excel_global_time, 1:height(excel), bin_times_sec, 'nearest', 'extrap');

% Headstage position, in DeepLabCut pixels. Every frame is taken at face
% value here -- no confidence filtering -- unlike compute_port_positions,
% which drops low-likelihood frames before averaging.
x_pos = excel.headstage_x(frame_idx);
y_pos = excel.headstage_y(frame_idx);
positions = [x_pos, y_pos];


%% Labels per bin

% One row per bin, in the same bin order as the columns of normalized_spikes.
% Each block below adds one coloring as a column.
labels = table();


% Port label per bin.
% Label a bin with its nearest port if within threshold_distance of it,
% otherwise 0 (no port). Based directly on positions + port_positions,
% since the excel "In zone" columns were found to be unreliable.
% In pixels, matching the tracking units.
threshold_distance = 5;

dx = positions(:, 1) - port_positions(:, 1)';
dy = positions(:, 2) - port_positions(:, 2)';
distances = sqrt(dx.^2 + dy.^2);

[min_dist, nearest_port] = min(distances, [], 2);
labels.port = nearest_port;
labels.port(min_dist >= threshold_distance) = 0;


% Patch label per bin.
% Which patch (1-4, i.e. pair of ports) is currently rewarding
[~, bin_trial_row] = ismember(excel.trial_number(frame_idx), trials.SessionTrial);
labels.patch = trials.RewardingPatch(bin_trial_row);


% Outcome label per bin.
% For bins in the final block: 1 (correct) if that trial's choice was
% correct, 2 if not. All other bins are 0. Correctness comes from the
% export rather than being recomputed from the visited patch.
in_final_block = trials.Block(bin_trial_row) == max(trials.Block);
is_correct = trials.Correctness(bin_trial_row) == "correct";

labels.outcome = zeros(n_bins, 1);
labels.outcome(in_final_block & is_correct) = 1;
labels.outcome(in_final_block & ~is_correct) = 2;


% Time in session per bin.
% Seconds from the start of the session to the bin center.
labels.time_in_session = bin_times_sec(:);


% Time in trial per bin, relative to reward.
% Negative before the reward was consumed, positive after.
reward_global_time = trials.TrialStartGlobalTime(bin_trial_row) + ...
    trials.RewardTimeInTrial(bin_trial_row);
labels.time_to_reward = bin_times_sec(:) - reward_global_time;

% On trials where no reward was delivered, RewardTimeInTrial is still finite
% but marks nothing, so those bins have no reference point to measure from.
labels.time_to_reward(trials.ReceivedReward(bin_trial_row) == 0) = NaN;


% Time in block per bin.
% Seconds since the first trial of the block the bin falls in. Taking the
% earliest trial start per block does not assume the blocks are contiguous
% or that every trial number survived selection.
block_start_time = accumarray(trials.Block, trials.TrialStartGlobalTime, [], @min);
labels.time_in_block = bin_times_sec(:) - block_start_time(trials.Block(bin_trial_row));


%% Export the data
% Suffixed with the session so a second run cannot overwrite the first, and
% so make_umap_plot.py cannot pair one session's spikes with another's labels.
[~, session_name] = fileparts(session_path);

writematrix(normalized_spikes, sprintf('data/binned_spikes_%s.csv', session_name));
writetable(labels, sprintf('data/labels_%s.csv', session_name));
