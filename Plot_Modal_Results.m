function Plot_Modal_Results(res)
% Plot_Modal_Results  Visualize results from Main_Modal_identification.m
%   Input: res - struct produced at the end of the main script
close all;
set(0, 'DefaultFigureWindowStyle', 'docked'); % 所有图停靠在MATLAB主窗口

% -------------------------------------------------------------------------
% Figure 1: ROI Initialization Validation
% -------------------------------------------------------------------------
figure('Name', 'ROI Initialization Validation', 'Color', 'w');
imagesc(res.frame); colormap(gca, 'gray'); axis image off; hold on; % 显示第5帧灰度图
viscircles(res.referenceCenter, res.referenceRadius, 'Color', 'b', 'LineStyle', '--'); % 参考圆（均值半径）
viscircles(res.referenceCenter, res.roiInnerRadius,  'Color', 'g');                    % ROI内边界
viscircles(res.referenceCenter, res.roiOuterRadius,  'Color', 'r');                    % ROI外边界
h1 = plot(NaN, NaN, 'b--', 'LineWidth', 2, 'DisplayName', 'Reference Radius');  % 图例哑元
h2 = plot(NaN, NaN, 'g-',  'LineWidth', 2, 'DisplayName', 'Inner Boundary');
h3 = plot(NaN, NaN, 'r-',  'LineWidth', 2, 'DisplayName', 'Outer Boundary');
legend([h1 h2 h3], 'Location', 'southeast', 'FontSize', 10);
title('Reference Circle and Annular ROI Boundaries');
hold off;

% -------------------------------------------------------------------------
% Figure 2: Bounding Box Inspection & Edge Detection
% -------------------------------------------------------------------------
figure('Name', 'Local Cartesian ROI Check & Edge Detection', ...
    'Position', [100, 100, 1400, 450], 'Color', 'w');

subplot(1, 3, 1);
surf(res.X_sub, res.Y_sub, res.roiGray, 'EdgeColor', 'none'); % 零填充灰度3D面图
title('ROI Grayscale (Zero-Padded)');
xlabel('X (px)'); ylabel('Y (px)'); zlabel('Intensity');
colormap(gca, 'parula'); colorbar; axis tight;
set(gca, 'Color', 'white');

subplot(1, 3, 2);
surf(res.X_sub, res.Y_sub, res.roiGrad, 'EdgeColor', 'none'); % 零填充梯度幅值3D面图
title('ROI Gradient Magnitude (Zero-Padded)');
xlabel('X (px)'); ylabel('Y (px)'); zlabel('Gradient');
colormap(gca, 'hot'); colorbar; axis tight;
set(gca, 'Color', 'white');

subplot(1, 3, 3);
imagesc([res.xMin res.xMax], [res.yMin res.yMax], uint8(res.subImage)); % 子图叠加边缘点
colormap(gca, 'gray'); axis xy on; hold on;
[edgeRow, edgeCol] = find(res.finalEdges);
plot(res.X_sub(1, edgeCol), res.Y_sub(edgeRow, 1), 'r.', 'MarkerSize', 5, ...
    'DisplayName', 'Detected Edge');
title('Detected Edges inside ROI (Cleaned)');
xlabel('X (px)'); ylabel('Y (px)');
legend('Location', 'best', 'FontSize', 10);
hold off;

% -------------------------------------------------------------------------
% Figure 3: Edge Deviation & Gap Continuity Analysis
% -------------------------------------------------------------------------
figure('Name', 'Edge Deviation and Continuity Analysis', ...
    'Position', [100, 100, 1400, 500], 'Color', 'w');

subplot(1, 3, 1); % 笛卡尔空间：实际边缘 vs 理想圆
imagesc([res.xMin res.xMax], [res.yMin res.yMax], uint8(res.subImage));
colormap(gca, 'gray'); axis xy on; hold on;
t = linspace(0, 2*pi, 360);
plot(res.referenceCenter(1) + res.referenceRadius*cos(t), ...
     res.referenceCenter(2) + res.referenceRadius*sin(t), ...
     'b--', 'LineWidth', 1.5, 'DisplayName', 'Ideal Circle');          % 理想参考圆
plot(res.edgeX, res.edgeY, 'r.', 'MarkerSize', 6, 'DisplayName', 'Detected Edge'); % 实际检测边缘
title('Ideal vs Actual Edge');
xlabel('X (px)'); ylabel('Y (px)');
legend('Location', 'best', 'FontSize', 10);
hold off;

subplot(1, 3, 2); % 极坐标空间：径向偏差曲线
highDevIdx = abs(res.deviation) > 1.0;                                 % 偏差>1px的点
plot(res.edgeThetaDeg_sorted, res.deviation, 'k.', 'MarkerSize', 4, ...
    'DisplayName', 'Deviation'); hold on;
yline(0, 'b--', 'LineWidth', 1.5, 'DisplayName', 'Zero (Ideal)');     % 零偏差基准线
plot(res.edgeThetaDeg_sorted(highDevIdx), res.deviation(highDevIdx), 'r.', ...
    'MarkerSize', 8, 'DisplayName', 'High Deviation (>1 px)');         % 高偏差点
title('Radial Deviation Analysis');
xlabel('Phase Angle (°)'); ylabel('Deviation (px)');
xlim([0 360]); grid on; set(gca, 'Color', 'white');
legend('Location', 'best', 'FontSize', 10);
hold off;

subplot(1, 3, 3); % 极坐标空间：边缘连续性与断点
plot(res.edgeThetaDeg_sorted, res.edgeR_sorted, 'k.', 'MarkerSize', 4, ...
    'DisplayName', 'Edge Points'); hold on;
yline(res.referenceRadius, 'b--', 'LineWidth', 1.5, 'DisplayName', 'Ideal Radius');
for i = 1:res.numGaps
    fill([res.gapInfo(i,1) res.gapInfo(i,2) res.gapInfo(i,2) res.gapInfo(i,1)], ...
         [res.roiInnerRadius res.roiInnerRadius res.roiOuterRadius res.roiOuterRadius], ...
         'r', 'FaceAlpha', 0.2, 'EdgeColor', 'none', 'HandleVisibility', 'off'); % 断点区域高亮
    text(mean(res.gapInfo(i,1:2)), res.referenceRadius, ...
         sprintf('%.1f° Gap', res.gapInfo(i,3)), ...
         'HorizontalAlignment', 'center', 'Color', 'r', 'FontWeight', 'bold');   % 标注断点大小
end
if res.numGaps == 0
    text(180, res.referenceRadius, 'Continuous Edge', ...
         'HorizontalAlignment', 'center', 'Color', 'g', 'FontWeight', 'bold', 'FontSize', 12); % 边缘完整提示
end
title(sprintf('Edge Continuity (%d Gaps > %.1f°)', res.numGaps, res.gapThresholdDeg));
xlabel('Phase Angle (°)'); ylabel('Radius (px)');
xlim([0 360]); ylim([res.roiInnerRadius res.roiOuterRadius]); grid on;
set(gca, 'Color', 'white');
legend('Location', 'best', 'FontSize', 10);
hold off;

end
