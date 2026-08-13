%% Session
% One of, each .mat paired with the blackout frame from the same session:
%   data/reduced_np_data_17_05_2026.mat   data/NPC4_2026_05_17_17_10_50_blackout.png
%   data/reduced_np_18_05_2025.mat        data/NPC4_2026_05_18_18_11_03_blackout.png
%   data/reduced_np_data_25_05_2026.mat   data/NPC4_2026_05_25_15_42_57_blackout.png
session_path = 'data/reduced_np_data_17_05_2026.mat';
image_path = 'data/NPC4_2026_05_17_17_10_50_blackout.png';

% DeepLabCut confidence below this is dropped, as in compute_port_positions.m
min_likelihood = 0.9;

% Off by default here: a trial the mouse got wrong still puts it at the port
% it visited, so the position is usable even though the choice was not. In
% 2026_05_17 no port 8 trial was rewarded, so restricting to rewarded trials
% leaves that port off the plot entirely.
rewarded_only = false;

np_data_reduced = load_session(session_path);

excel = np_data_reduced.excel;
trials = np_data_reduced.trials;


%% Head position at reward, per trial

[excel, excel_global_time] = align_frames(excel, trials);

reward_time_global = trials.TrialStartGlobalTime + trials.RewardTimeInTrial;
reward_frame = interp1(excel_global_time, 1:height(excel), reward_time_global, ...
    'nearest', 'extrap');

head_x = excel.headstage_x(reward_frame);
head_y = excel.headstage_y(reward_frame);

usable = excel.headstage_likelihood(reward_frame) >= min_likelihood;
if rewarded_only
    usable = usable & trials.ReceivedReward == 1;
end


%% Overlay on the blackout frame
% The tracking is DeepLabCut output in pixels of this frame, so the positions
% go straight on with no scaling -- unlike the 2026_05_26 session, whose
% EthoVision export is in cm about an origin inside the maze. `image` puts row
% 1 at the top, which already matches y increasing downward.

maze_image = imread(image_path);
fprintf('%s: %d x %d (width x height, pixels)\n', ...
    image_path, size(maze_image, 2), size(maze_image, 1));

figure;
if ismatrix(maze_image)
    imagesc(maze_image);
    colormap(gca, gray);
else
    image(maze_image);
end
axis image off;
hold on;

port_colors = lines(8);
for port = 1:8
    at_port = usable & trials.Port == port;
    if ~any(at_port)
        fprintf('Port %d: no usable trials, not plotted\n', port);
        continue
    end

    % Every trial behind the average, so a port whose mean sits between two
    % clusters is visible as such rather than looking like a clean estimate
    plot(head_x(at_port), head_y(at_port), '.', ...
        'Color', port_colors(port, :), 'MarkerSize', 8);

    mean_x = mean(head_x(at_port));
    mean_y = mean(head_y(at_port));
    plot(mean_x, mean_y, 'o', 'MarkerFaceColor', port_colors(port, :), ...
        'MarkerEdgeColor', 'w', 'MarkerSize', 9, 'LineWidth', 1.5);
    text(mean_x + 18, mean_y, sprintf('%d', port), ...
        'Color', 'w', 'FontWeight', 'bold', 'FontSize', 11);
end

title(sprintf('%s  (%d of %d trials)', session_path, sum(usable), height(trials)), ...
    'Interpreter', 'none');


%% Save
% Current batch of plots; see scripts/README.md for clearing/archiving it
output_dir = 'figures/working';
if ~exist(output_dir, 'dir')
    mkdir(output_dir);
end

timestamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
exportgraphics(gcf, fullfile(output_dir, ['port_positions_' timestamp '.png']), ...
    'Resolution', 200);
