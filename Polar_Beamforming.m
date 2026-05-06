s = load("ma_data.mat");



%% Step 1: It (nPixels x nFrames)  +  时域/频域检查（3×2 subplot）
% Row 1: batch_grayTS 原始灰度
% Row 2: dI = batch_grayTS - 参考帧
% Row 3: It = detrend(dI)
% ── 检查参数（按需修改）──────────────────────────────────────────────────
check_degs = 0:30:180;    % 单像素检查角度，一个或一组 [°]，如 [0 90 180 270]


dI = s.batch_grayTS - s.batch_grayTS(:, 1);
It = detrend(dI', 'linear')';

nFrames   = size(It, 2);
t_axis    = (0 : nFrames-1) / s.Fs;
freq_full = (0 : nFrames-1) * s.Fs / nFrames;
nFreq     = floor(nFrames/2) + 1;
freq      = freq_full(1:nFreq);

% 找每个检查角度最近的像素
nCheck    = numel(check_degs);
check_idx = arrayfun(@(d) ...
    find(abs(s.batch_theta - d) == min(abs(s.batch_theta - d)), 1), check_degs);
colors_c  = lines(max(nCheck, 1));

axStyle  = {'Color','w','XColor','k','YColor','k','GridColor',[0.15 0.15 0.15]};
lgdStyle = {'Location','best','FontSize',7,'TextColor','k', ...
            'Color',[1 1 1],'EdgeColor',[0.5 0.5 0.5]};

set(0, 'DefaultFigureWindowStyle', 'docked');
figure('Name', 'Step 1: batch_grayTS / dI / It', 'Color', 'w');

row_data  = {s.batch_grayTS, dI, It};
row_ylbls = {'Gray (raw)', '\DeltaI (−ref)', 'I_t (detrended)'};
ax1       = gobjects(3, 2);
hAll1     = gobjects(nCheck, 6);   % rows=像素, cols=6个子图

for ri = 1:3
    ax1(ri,1) = subplot(3, 2, (ri-1)*2 + 1); hold on;
    ax1(ri,2) = subplot(3, 2, (ri-1)*2 + 2); hold on;

    for ci = 1:nCheck
        px  = check_idx(ci);
        sig = row_data{ri}(px, :);
        lbl = sprintf('%.1f°', s.batch_theta(px));

        axes(ax1(ri,1)); %#ok<LAXES>
        h = plot(t_axis, sig, '-', 'Color', colors_c(ci,:), ...
            'LineWidth', 0.8, 'DisplayName', lbl);
        h.UserData = ci;
        hAll1(ci, (ri-1)*2 + 1) = h;

        S    = fft(sig) / nFrames;
        S_ss = S(1:nFreq);  S_ss(2:end-1) = 2 * S_ss(2:end-1);
        axes(ax1(ri,2)); %#ok<LAXES>
        h = plot(freq, abs(S_ss), '-', 'Color', colors_c(ci,:), ...
            'LineWidth', 0.8, 'DisplayName', lbl);
        h.UserData = ci;
        hAll1(ci, (ri-1)*2 + 2) = h;
    end

    axes(ax1(ri,1)); hold off;
    ylabel(row_ylbls{ri}, 'Color','k');
    if ri == 1, title('Time Domain', 'Color','k'); end
    if ri == 3, xlabel('Time (s)', 'Color','k'); end
    set(ax1(ri,1), axStyle{:}); grid on;

    axes(ax1(ri,2)); hold off;
    if ri == 1, title('Frequency Domain', 'Color','k'); end
    if ri == 3, xlabel('Frequency (Hz)', 'Color','k'); end
    xlim([100, s.Fs/2]);
    set(ax1(ri,2), axStyle{:}); grid on;
end

% 添加图例并绑定联动（点击任一子图图例，同一像素在全部 6 图中切换）
for ri = 1:3
    for ci_sp = 1:2
        axes(ax1(ri, ci_sp)); %#ok<LAXES>
        lgd = legend(lgdStyle{:});
        lgd.ItemHitFcn = @(~,ev) toggleSeries(ev, hAll1);
    end
end

%% Step 2: G_rad (nPixels x 1)
% dual.Grad.Gradial 按 find 扫描序存储；dual.SortIdx 为相位升序索引
% → G_rad 与 batch_theta / batch_grayTS 完全同序，无需重新排序
G_rad = s.dual.Grad.Gradial(s.dual.SortIdx);   % (nPixels x 1)

% 计算 1/G_rad，离群值（不有限或超过 5 倍均值）替换为均值
inv_G      = 1 ./ G_rad;
inv_G_mean = mean(abs(inv_G(isfinite(inv_G))));
outlier    = ~isfinite(inv_G) | abs(inv_G) > 5 * abs(inv_G_mean);
inv_G(outlier) = inv_G_mean;

figure('Name', 'Step 2: G_rad & 1/G_rad vs θ', 'Color', 'w');

subplot(2, 1, 1);
plot(s.batch_theta, G_rad, 'b.', 'MarkerSize', 3);
xlabel('Phase Angle θ (°)', 'Color','k');
ylabel('G_{rad}', 'Color','k');
title('Radial Gradient G_{rad} vs θ', 'Color','k');
xlim([0 360]); grid on;
set(gca, axStyle{:});

subplot(2, 1, 2);
plot(s.batch_theta, inv_G, 'r.', 'MarkerSize', 3);
xlabel('Phase Angle θ (°)', 'Color','k');
ylabel('1/G_{rad}', 'Color','k');
title('1/G_{rad} vs θ（离群值已替换为均值）', 'Color','k');
xlim([0 360]); grid on;
set(gca, axStyle{:});

%% Step 3: u_rad (nPixels x nFrames) [px]  +  单像素时域/频域检查
% 光流约束：I_t + G_rad · u_rad = 0  →  u_rad = -I_t / G_rad
u_rad = -It .* inv_G;

figure('Name', 'Step 3: u_{rad} pixel check', 'Color', 'w');

ax3_t = subplot(2, 1, 1); hold on;
ax3_f = subplot(2, 1, 2); hold on;
hAll3 = gobjects(nCheck, 2);   % rows=像素, cols=时域/频域

for ci = 1:nCheck
    px  = check_idx(ci);
    sig = u_rad(px, :);
    lbl = sprintf('%.1f°', s.batch_theta(px));

    axes(ax3_t); %#ok<LAXES>
    h = plot(t_axis, sig, '-', 'Color', colors_c(ci,:), ...
        'LineWidth', 0.8, 'DisplayName', lbl);
    h.UserData = ci;
    hAll3(ci, 1) = h;

    S    = fft(sig) / nFrames;
    S_ss = S(1:nFreq);  S_ss(2:end-1) = 2 * S_ss(2:end-1);
    axes(ax3_f); %#ok<LAXES>
    h = plot(freq, abs(S_ss), '-', 'Color', colors_c(ci,:), ...
        'LineWidth', 0.8, 'DisplayName', lbl);
    h.UserData = ci;
    hAll3(ci, 2) = h;
end

axes(ax3_t); hold off;
xlabel('Time (s)', 'Color','k');
ylabel('u_{rad} (px)', 'Color','k');
title('Radial Displacement u_{rad} time signal', 'Color','k');
set(ax3_t, axStyle{:}); grid on;
lgd3_t = legend(lgdStyle{:});
lgd3_t.ItemHitFcn = @(~,ev) toggleSeries(ev, hAll3);

axes(ax3_f); hold off;
xlabel('Frequency (Hz)', 'Color','k');
ylabel('Amplitude (px)', 'Color','k');
title('Radial Displacement u_{rad} spectrum', 'Color','k');
xlim([100, s.Fs/2]);
set(ax3_f, axStyle{:}); grid on;
lgd3_f = legend(lgdStyle{:});
lgd3_f.ItemHitFcn = @(~,ev) toggleSeries(ev, hAll3);

%% Step 4.1: 手动 theta0 预览 — 滤波器形状（极坐标）+ 频谱
% ── 用户参数（按需修改）──────────────────────────────────────────────────────
K_list         = [0, 1, 2, 3, 4, 5];
theta0_preview = 0;      % 手动初始相位角 [rad]，统一作用于全部阶数
R2             = 50;     % 极坐标可视化基准半径（仅用于显示，单位与图像像素一致）
A0             = 20;     % 极坐标可视化振型幅值（仅用于显示）
% ─────────────────────────────────────────────────────────────────────────────

theta_rad  = s.batch_theta * pi / 180;
nK         = numel(K_list);
theta_plot = linspace(0, 2*pi, 500);   % 极坐标绘图用连续角度
colors41   = lines(nK);

figure('Name', 'Step 4.1: Filter Preview', 'Color', 'w');

for ki = 1:nK
    K = K_list(ki);

    % 滤波器（归一化）
    w_modal  = cos(K * theta_rad - theta0_preview);
    w_normal = w_modal / norm(w_modal);

    % 模态信号与单边幅值谱
    z    = w_normal' * u_rad;
    Z    = fft(z) / nFrames;
    Z_ss = Z(1:nFreq);
    Z_ss(2:end-1) = 2 * Z_ss(2:end-1);

    % ── 左列：极坐标滤波器形状 ─────────────────────────────────────────────
    r2 = R2 + A0 * cos(K * theta_plot - theta0_preview);

    subplot(nK, 2, (ki-1)*2 + 1);
    polarplot(theta_plot, r2, '-', 'Color', colors41(ki,:), 'LineWidth', 1.2);
    ax_p = gca;
    ax_p.Color = 'w';  ax_p.GridColor = [0.15 0.15 0.15];
    ax_p.ThetaColor = 'k';  ax_p.RColor = 'k';
    title(sprintf('K=%d  (\\theta_0=%.2f rad)', K, theta0_preview), 'Color','k');

    % ── 右列：频谱 ──────────────────────────────────────────────────────────
    subplot(nK, 2, (ki-1)*2 + 2);
    plot(freq, abs(Z_ss), '-', 'Color', colors41(ki,:), 'LineWidth', 0.8);
    xlabel('Frequency (Hz)', 'Color','k');
    ylabel('Amplitude (px)', 'Color','k');
    title(sprintf('K=%d  |Z_{ss}(f)|', K), 'Color','k');
    xlim([100, s.Fs/2]);
    set(gca, axStyle{:}); grid on;
end

%% Step 4.2: 自适应相位角寻优 — 各阶最优 theta0 与模态信号
% ── 用户参数（观察 Step 4.1 频谱后填写各阶峰值频段）────────────────────────
% 各阶模态共振峰频率范围 [f_lo, f_hi]，每行对应 K_list 中一个阶数。
% 首次运行时全设为 [100, Fs/2]，目视 Step 4.1 频谱后缩小为峰附近窄频段。
peak_bands = [100, s.Fs/2;   % K=0
              100, s.Fs/2;   % K=1
              100, s.Fs/2;   % K=2
              100, s.Fs/2;   % K=3
              100, s.Fs/2;   % K=4
              100, s.Fs/2];  % K=5

nSearch   = 180;   % 相位角遍历步数（网格分辨率）
% ─────────────────────────────────────────────────────────────────────────────

z_all      = zeros(nK, nFrames);
Z_all      = zeros(nK, nFreq);
opt_theta0 = zeros(nK, 1);

for ki = 1:nK
    K = K_list(ki);

    if K == 0
        theta0_search = 0;
    else
        theta0_search = linspace(0, pi/K, nSearch);
    end

    freq_mask  = freq >= peak_bands(ki, 1) & freq <= peak_bands(ki, 2);
    max_peak   = -1;
    best_Z_ss  = zeros(1, nFreq);
    best_z     = zeros(1, nFrames);
    best_theta0 = 0;

    for ti = 1:length(theta0_search)
        current_theta0 = theta0_search(ti);

        w_modal  = cos(K * theta_rad - current_theta0);
        w_normal = w_modal / norm(w_modal);
        z        = w_normal' * u_rad;

        Z    = fft(z) / nFrames;
        Z_ss = Z(1:nFreq);
        Z_ss(2:end-1) = 2 * Z_ss(2:end-1);
        abs_Z_ss = abs(Z_ss);

        current_peak = max(abs_Z_ss(freq_mask));

        if current_peak > max_peak
            max_peak    = current_peak;
            best_Z_ss   = abs_Z_ss;
            best_z      = z;
            best_theta0 = current_theta0;
        end
    end

    opt_theta0(ki) = best_theta0;
    z_all(ki, :)   = best_z;
    Z_all(ki, :)   = best_Z_ss;
end

%% Step 5: modal projection plot
colors = lines(nK);
labels = arrayfun(@(k) sprintf('K=%d', k), K_list, 'UniformOutput', false);

figure('Name', 'Polar Beamforming', 'Color', 'w');

ax5_1 = subplot(2, 1, 1); hold on;
h_t   = gobjects(nK, 1);
for ki = 1:nK
    h_t(ki) = plot(t_axis, z_all(ki,:), '-', 'Color', colors(ki,:), ...
        'LineWidth', 0.8, 'DisplayName', labels{ki});
    h_t(ki).UserData = ki;
end
hold off;
xlabel('Time (s)', 'Color','k');
ylabel('u_{rad} projection (px)', 'Color','k');
title('Modal time signals z(K,t)', 'Color','k');
set(ax5_1, axStyle{:}); grid on;
lgd5_1 = legend('Location','best','FontSize',9, ...
    'TextColor','k','Color',[1 1 1],'EdgeColor',[0.5 0.5 0.5]);

ax5_2 = subplot(2, 1, 2); hold on;
h_f   = gobjects(nK, 1);
for ki = 1:nK
    h_f(ki) = plot(freq, Z_all(ki,:), '-', 'Color', colors(ki,:), ...
        'LineWidth', 0.8, 'DisplayName', labels{ki});
    h_f(ki).UserData = ki;
end
hold off;
xlabel('Frequency (Hz)', 'Color','k');
ylabel('Amplitude (px)', 'Color','k');
title('Modal spectra |Z(K,f)|', 'Color','k');
xlim([100, s.Fs/2]);
set(ax5_2, axStyle{:}); grid on;
lgd5_2 = legend('Location','best','FontSize',9, ...
    'TextColor','k','Color',[1 1 1],'EdgeColor',[0.5 0.5 0.5]);

h_all5 = [h_t, h_f];
lgd5_1.ItemHitFcn = @(~,ev) toggleSeries(ev, h_all5);
lgd5_2.ItemHitFcn = @(~,ev) toggleSeries(ev, h_all5);

%% ── 局部函数 ──────────────────────────────────────────────────────────────
function toggleSeries(ev, hMat)
    idx = ev.Peer.UserData;
    for c = 1:size(hMat, 2)
        h = hMat(idx, c);
        if strcmp(h.Visible, 'on'), h.Visible = 'off';
        else,                       h.Visible = 'on';
        end
    end
end
