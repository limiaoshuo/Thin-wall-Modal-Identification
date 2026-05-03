function Plot_Edge_Analysis(res)
% Plot_Edge_Analysis  内外圆拟合结果与边缘偏差可视化
%   Input: res - struct from Main_Modal_identification.m
%
%   图1：三图对比（finalEdges / CircleMask / roiEdgesMask）
%   图2：左 = roiEdgesMask + 拟合圆
%        右上 = 外圆边缘偏差 vs 相位角（线图）
%        右中 = 内圆边缘偏差 vs 相位角（线图）
%        右下 = 内外圆边缘 GradRadial vs 相位角（两条线）

set(0, 'DefaultFigureWindowStyle', 'docked');

lgdStyle = {'FontSize', 9, 'TextColor', 'k', 'Color', [1 1 1], 'EdgeColor', [0.5 0.5 0.5]};
axStyle  = {'XColor', 'k', 'YColor', 'k', 'Color', 'w', 'GridColor', [0.15 0.15 0.15]};

t      = linspace(0, 2*pi, 360);
innerX = res.innerCircleCenter(1) + res.innerCircleRadius * cos(t);
innerY = res.innerCircleCenter(2) + res.innerCircleRadius * sin(t);
outerX = res.outerCircleCenter(1) + res.outerCircleRadius * cos(t);
outerY = res.outerCircleCenter(2) + res.outerCircleRadius * sin(t);

% =========================================================================
% 图1：三图对比（restored）
% =========================================================================
figure('Name', 'Edge Mask Comparison', 'Color', 'w');

masks  = {double(res.finalEdges), double(res.CircleMask), double(res.roiEdgesMask)};
titles = {'finalEdges (Canny in ROI)', 'CircleMask (±edgeWidth ring)', 'roiEdgesMask (finalEdges ∩ CircleMask)'};
axComp  = gobjects(1, 3);
lgdComp = gobjects(1, 3);
hInnerComp = gobjects(1, 3);
hOuterComp = gobjects(1, 3);

for k = 1:3
    axComp(k) = subplot(1, 3, k);
    imagesc(masks{k}); colormap(gca, 'gray'); axis image on; hold on;
    hInnerComp(k) = plot(innerX, innerY, 'g-', 'LineWidth', 1.5, ...
        'DisplayName', sprintf('Inner r=%.2f', res.innerCircleRadius));
    hInnerComp(k).UserData = 1;
    hOuterComp(k) = plot(outerX, outerY, 'r-', 'LineWidth', 1.5, ...
        'DisplayName', sprintf('Outer r=%.2f', res.outerCircleRadius));
    hOuterComp(k).UserData = 2;
    set(gca, 'XColor', 'k', 'YColor', 'k', 'Color', 'w');
    lgdComp(k) = legend(lgdStyle{:}, 'Location', 'best');
    title(titles{k}, 'Color', 'k');
    xlabel('Col (px)', 'Color', 'k'); ylabel('Row (px)', 'Color', 'k');
    hold off;
end

hFig1 = [hInnerComp; hOuterComp];  % 2×3，row1=inner row2=outer
for k = 1:3
    lgdComp(k).ItemHitFcn = @(~, event) toggleSeries(event, hFig1);
end

linkaxes(axComp, 'xy');

% =========================================================================
% 图2：圆拟合与偏差分析
% =========================================================================
figure('Name', 'Edge Circle Fitting & Deviation Analysis', 'Color', 'w');

% -------------------------------------------------------------------------
% 左图：roiEdgesMask + 拟合圆
% -------------------------------------------------------------------------
subplot(3, 2, [1 3 5]);
imagesc(double(res.roiEdgesMask)); colormap(gca, 'gray'); axis image on; hold on;
set(gca, axStyle{:});

h_innerLine = plot(innerX, innerY, 'g-', 'LineWidth', 1.5, ...
    'DisplayName', sprintf('Inner Circle  r=%.2f px', res.innerCircleRadius));
h_innerLine.UserData = 1;
h_outerLine = plot(outerX, outerY, 'r-', 'LineWidth', 1.5, ...
    'DisplayName', sprintf('Outer Circle  r=%.2f px', res.outerCircleRadius));
h_outerLine.UserData = 2;
plot(res.centerLocal(1), res.centerLocal(2), 'b+', 'MarkerSize', 10, ...
    'LineWidth', 1.5, 'DisplayName', 'Reference Center');

lgd1 = legend(lgdStyle{:}, 'Location', 'best');
title('roiEdgesMask + Fitted Circles', 'Color', 'k');
xlabel('Col (px)', 'Color', 'k'); ylabel('Row (px)', 'Color', 'k');
hold off;

% -------------------------------------------------------------------------
% 右上：外圆边缘偏差 vs 相位角
% -------------------------------------------------------------------------
subplot(3, 2, 2);
[outerTheta_s, so] = sort(res.outerEdgeTheta);
h_outerDev = plot(outerTheta_s, res.outerEdgeDev(so), 'r-', 'LineWidth', 1, ...
    'DisplayName', 'Outer Deviation');
h_outerDev.UserData = 2;
hold on;
yline(0, 'k--', 'LineWidth', 1, 'HandleVisibility', 'off');
set(gca, axStyle{:}); grid on;
title(sprintf('Outer Edge Deviation  (r=%.2f px)', res.outerCircleRadius), 'Color', 'k');
xlabel('Phase Angle (°)', 'Color', 'k'); ylabel('Deviation (px)', 'Color', 'k');
xlim([0 360]);
lgd2 = legend(lgdStyle{:}, 'Location', 'best');
hold off;

% -------------------------------------------------------------------------
% 右中：内圆边缘偏差 vs 相位角
% -------------------------------------------------------------------------
subplot(3, 2, 4);
[innerTheta_s, si] = sort(res.innerEdgeTheta);
h_innerDev = plot(innerTheta_s, res.innerEdgeDev(si), 'g-', 'LineWidth', 1, ...
    'DisplayName', 'Inner Deviation');
h_innerDev.UserData = 1;
hold on;
yline(0, 'k--', 'LineWidth', 1, 'HandleVisibility', 'off');
set(gca, axStyle{:}); grid on;
title(sprintf('Inner Edge Deviation  (r=%.2f px)', res.innerCircleRadius), 'Color', 'k');
xlabel('Phase Angle (°)', 'Color', 'k'); ylabel('Deviation (px)', 'Color', 'k');
xlim([0 360]);
lgd4 = legend(lgdStyle{:}, 'Location', 'best');
hold off;

% -------------------------------------------------------------------------
% 右下：内外圆边缘 GradRadial（左轴）+ 灰度（右轴）vs 相位角
% -------------------------------------------------------------------------
ax6 = subplot(3, 2, 6);
[innerTheta_g, sgi] = sort(res.innerEdgeTheta);
[outerTheta_g, sgo] = sort(res.outerEdgeTheta);

yyaxis(ax6, 'left');
h_innerGrad = plot(innerTheta_g, res.innerEdgeGradRad(sgi), 'g-', 'LineWidth', 1, ...
    'DisplayName', 'Inner GradRad');
h_innerGrad.UserData = 1;
hold on;
h_outerGrad = plot(outerTheta_g, res.outerEdgeGradRad(sgo), 'r-', 'LineWidth', 1, ...
    'DisplayName', 'Outer GradRad');
h_outerGrad.UserData = 2;
yline(0, 'k--', 'LineWidth', 1, 'HandleVisibility', 'off');
ylabel('Radial Gradient (normalized)', 'Color', 'k');
ax6.YAxis(1).Color = 'k';

yyaxis(ax6, 'right');
h_innerGray = plot(innerTheta_g, res.innerEdgeGray(sgi), 'g--', 'LineWidth', 1, ...
    'DisplayName', 'Inner Gray');
h_innerGray.UserData = 1;
h_outerGray = plot(outerTheta_g, res.outerEdgeGray(sgo), 'r--', 'LineWidth', 1, ...
    'DisplayName', 'Outer Gray');
h_outerGray.UserData = 2;
yyaxis(ax6, 'left');  leftLim = ylim(ax6);
yyaxis(ax6, 'right');
ylim(ax6, leftLim + 128);  % 右轴128对齐左轴0，单位刻度一致
ylabel('Grayscale Intensity', 'Color', 'k');
ax6.YAxis(2).Color = 'k';

set(ax6, 'XColor', 'k', 'Color', 'w', 'GridColor', [0.15 0.15 0.15]); grid on;
title('Edge Radial Gradient & Grayscale vs Phase Angle', 'Color', 'k');
xlabel('Phase Angle (°)', 'Color', 'k');
xlim([0 360]);
lgd6 = legend(lgdStyle{:}, 'Location', 'best');
hold off;

% -------------------------------------------------------------------------
% 绑定 legend 交互：点击任一 legend 的 inner/outer 条目，四个子图联动切换
% -------------------------------------------------------------------------
hFig2 = [h_innerLine, h_innerDev, h_innerGrad, h_innerGray; ...  % row 1 = inner
          h_outerLine, h_outerDev, h_outerGrad, h_outerGray];     % row 2 = outer

lgd1.ItemHitFcn = @(~, event) toggleSeries(event, hFig2);
lgd2.ItemHitFcn = @(~, event) toggleSeries(event, hFig2);
lgd4.ItemHitFcn = @(~, event) toggleSeries(event, hFig2);
lgd6.ItemHitFcn = @(~, event) toggleSeries(event, hFig2);

end

% =========================================================================
% 本地回调：点击 legend 条目，联动隐藏/显示对应组在所有子图中的线条
% =========================================================================
function toggleSeries(event, hSeries)
    idx = event.Peer.UserData;  % 1=inner, 2=outer
    for k = 1:size(hSeries, 2)
        h = hSeries(idx, k);
        if strcmp(h.Visible, 'on')
            h.Visible = 'off';
        else
            h.Visible = 'on';
        end
    end
end
