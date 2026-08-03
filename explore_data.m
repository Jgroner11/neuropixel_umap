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

%% Port sequence

for trial_id = 1:height(trials)
    fprintf('Trial %d: Port %d\n', trials.SessionTrial(trial_id), trials.Port(trial_id));
end

%% Percentage of trials in the rewarding patch

visited_patch = ceil(trials.Port / 2);
percent_in_rewarding_patch = 100 * mean(visited_patch == trials.RewardingPatch);

fprintf('Trials in the rewarding patch: %.1f%%\n', percent_in_rewarding_patch);

%% Percentage of trials in the rewarding patch, per block

% Block = which patch (1-4) is currently rewarding
for patch = 1:4
    in_block = trials.RewardingPatch == patch;
    percent_in_block = 100 * mean(visited_patch(in_block) == trials.RewardingPatch(in_block));

    fprintf('Block (patch %d): %.1f%%\n', patch, percent_in_block);
end