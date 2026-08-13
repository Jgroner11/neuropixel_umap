function [port_positions, port_n, port_spread] = compute_port_positions(excel, trials, min_likelihood, rewarded_only)
%COMPUTE_PORT_POSITIONS Mean headstage position at reward, per port.
%   PORT_POSITIONS = COMPUTE_PORT_POSITIONS(EXCEL, TRIALS) returns an 8x2
%   matrix of [x, y] in DeepLabCut pixels, one row per port, averaged over
%   every trial that visited that port. A port with no usable trial is NaN.
%
%   Called with no output arguments it prints a per-port report instead,
%   including the spread that says whether each average is trustworthy.
%
%   MIN_LIKELIHOOD (default 0.9) drops frames where DeepLabCut was unsure of
%   the headstage; one badly tracked frame moves a mean far more than it
%   moves a median.
%
%   REWARDED_ONLY (default false) restricts to trials where a reward was
%   actually delivered. Off by default because a wrong choice still puts the
%   mouse at the port it visited, and in 2026_05_17 no port 8 trial was ever
%   rewarded, so restricting drops that port entirely.

    arguments
        excel table
        trials table
        min_likelihood (1, 1) double = 0.9
        rewarded_only (1, 1) logical = false
    end

    [excel, excel_global_time] = align_frames(excel, trials);

    % Nearest video frame to each trial's reward
    reward_time_global = trials.TrialStartGlobalTime + trials.RewardTimeInTrial;
    reward_frame = interp1(excel_global_time, 1:height(excel), reward_time_global, ...
        'nearest', 'extrap');

    head_x = excel.headstage_x(reward_frame);
    head_y = excel.headstage_y(reward_frame);

    usable = excel.headstage_likelihood(reward_frame) >= min_likelihood;
    if rewarded_only
        usable = usable & trials.ReceivedReward == 1;
    end

    port_positions = nan(8, 2);
    port_spread = nan(8, 2);
    port_n = zeros(8, 1);

    for port = 1:8
        at_port = usable & trials.Port == port;

        port_n(port) = sum(at_port);
        port_positions(port, :) = [mean(head_x(at_port)), mean(head_y(at_port))];
        port_spread(port, :) = [std(head_x(at_port)), std(head_y(at_port))];
    end

    if nargout > 0
        return
    end

    % The spread is the check that matters: a port whose trials really do
    % cluster at one spot gives a small std, while a large one means the
    % average is sitting between two places the mouse actually was.
    if rewarded_only
        filter_note = ', rewarded only';
    else
        filter_note = '';
    end

    fprintf('%d of %d trials usable (likelihood >= %.2f%s)\n\n', ...
        sum(usable), height(trials), min_likelihood, filter_note);

    fprintf('port    n        x        y     std x    std y\n');
    for port = 1:8
        fprintf('%4d %4d %8.1f %8.1f %8.1f %8.1f\n', port, port_n(port), ...
            port_positions(port, 1), port_positions(port, 2), ...
            port_spread(port, 1), port_spread(port, 2));
    end
end
