%% Session
% One of:
%   data/reduced_np_data_17_05_2026.mat
%   data/reduced_np_18_05_2025.mat        (blackout frame says 2026_05_18)
%   data/reduced_np_data_25_05_2026.mat
session_path = 'data/reduced_np_data_17_05_2026.mat';


%% Load data (run once per session)
if ~exist('loaded_path', 'var') || ~strcmp(loaded_path, session_path)
    data = load(session_path);
    loaded_path = session_path;
end

%% Extract
np_data_reduced = data.np_data_reduced;

excel = np_data_reduced.excel;
trials = np_data_reduced.trials;
units = np_data_reduced.units;
metadata = np_data_reduced.metadata;

%% Reward sanity check
% Every displayed trial in 2026_05_17 read as unrewarded with the same
% duration, so check whether reward extraction worked for the loaded session.
sum(trials.ReceivedReward), unique(trials.RewardDuration)
