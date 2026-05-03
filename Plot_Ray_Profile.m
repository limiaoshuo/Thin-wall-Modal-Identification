function Plot_Ray_Profile(res, phaseAngles_deg)
% Plot_Ray_Profile  沿指定相位角方向显示ROI一维剖面
%   res             : Main_Modal_identification 输出的结果struct
%   phaseAngles_deg : 相位角向量（度），图像坐标系（0°=右，顺时针增大）

phaseAngles_rad = phaseAngles_deg * pi / 180;
nRays  = length(phaseAngles_deg);
colors = lines(nRays);

rVec = ceil(res.roiInnerRadius) : floor(res.roiOuterRadius); % ROI内整数半径范围
nR   = length(rVec);

% =========================================================================
% 预采样：沿各射线提取像素值
% =========================================================================
grayProfiles    = zeros(nRays, nR);
gradProfiles    = zeros(nRays, nR);
gradRadProfiles = zeros(nRays, nR);

for i = 1:nRays
    phi = phaseAngles_rad(i);
    for j = 1:nR
        r   = rVec(j);
        col = round(res.centerLocal(1) + r * cos(phi));
        row = round(res.centerLocal(2) + r * sin(phi));
        grayProfiles(i,j)    = res.roiGray(row, col);
        gradProfiles(i,j)    = res.roiGrad(row, col);
        gradRadProfiles(i,j) = res.roiGradRadial(row, col);
    end
end

% =========================================================================
% 绘图
% =========================================================================
figure('Name', 'Ray Profile Analysis', 'Color', 'w');

% --- 左图：roiGray背景 + 射线 ---
subplot(3, 2, [1 3 5]);
imagesc(res.roiGray, [0 255]); colormap(gca, 'gray'); axis image; hold on;
set(gca, 'XColor', 'k', 'YColor', 'k', 'Color', 'w');
for i = 1:nRays
    phi   = phaseAngles_rad(i);
    x_end = res.centerLocal(1) + res.roiOuterRadius * cos(phi);
    y_end = res.centerLocal(2) + res.roiOuterRadius * sin(phi);
    plot([res.centerLocal(1), x_end], [res.centerLocal(2), y_end], ...
        '-', 'Color', colors(i,:), 'LineWidth', 1.5, ...
        'DisplayName', sprintf('%.0f°', phaseAngles_deg(i)));
end
lgd_img = legend('Location', 'best', 'FontSize', 9, 'TextColor', 'k', 'Color', [1 1 1], 'EdgeColor', [0.5 0.5 0.5]);
title('ROI Grayscale + Ray Directions', 'Color', 'k');
hold off;

% --- 右侧三个子图：先建轴、画线、收集句柄 ---
axRight(1) = subplot(3, 2, 2);
axRight(2) = subplot(3, 2, 4);
axRight(3) = subplot(3, 2, 6);

profiles = {grayProfiles, gradProfiles, gradRadProfiles};
yLabels  = {'Intensity', 'Gradient Magnitude', 'Radial Gradient'};
titles   = {'Grayscale along Ray', 'Gradient Magnitude along Ray', 'Radial Gradient along Ray'};

hLines = gobjects(nRays, 3); % 所有射线线条句柄，用于联动控制

for k = 1:3
    axes(axRight(k)); hold on;                                   %#ok<LAXES>
    for i = 1:nRays
        h = plot(rVec, profiles{k}(i,:), '-', ...
            'Color', colors(i,:), 'LineWidth', 1.5, ...
            'DisplayName', sprintf('%.0f°', phaseAngles_deg(i)));
        h.UserData  = i;                                         % 存射线编号，供回调识别
        hLines(i,k) = h;
    end
    if k == 3, xlabel('Radius (px)', 'Color', 'k'); end
    ylabel(yLabels{k}, 'Color', 'k');
    title(titles{k}, 'Color', 'k');
    set(gca, 'XColor', 'k', 'YColor', 'k', 'Color', 'w', ...
        'GridColor', [0.15 0.15 0.15]);
    grid on; hold off;
end

% --- 所有线条建立完毕后再绑定回调，确保 hLines 已完整 ---
for k = 1:3
    axes(axRight(k));                                            %#ok<LAXES>
    lgd = legend('Location', 'best', 'FontSize', 9, 'TextColor', 'k', 'Color', [1 1 1], 'EdgeColor', [0.5 0.5 0.5]);
    lgd.ItemHitFcn = @(~, event) toggleRay(event, hLines);      % 点击legend联动三图
end

% 左图legend也绑定，点击同步隐藏左图射线
lgd_img.ItemHitFcn = @(~, event) toggleRay(event, hLines);

end

% =========================================================================
% 本地回调：点击legend条目，联动隐藏/显示该射线在所有子图中的线条
% =========================================================================
function toggleRay(event, hLines)
    rayIdx = event.Peer.UserData;          % 从UserData读取射线编号
    for k = 1:size(hLines, 2)
        h = hLines(rayIdx, k);
        if strcmp(h.Visible, 'on')
            h.Visible = 'off';
        else
            h.Visible = 'on';
        end
    end
end
