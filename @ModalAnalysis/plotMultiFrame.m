function plotMultiFrame(obj)
% 多帧比较图（2×3：上排内圆，下排外圆；列：半径/灰度/径向梯度）
    set(0, 'DefaultFigureWindowStyle', 'docked');
    n      = length(obj.mf_frameIndices);
    colors = lines(n);

    inner_data = {obj.mf_inner.radius, obj.mf_inner.gray, obj.mf_inner.gradRad};
    outer_data = {obj.mf_outer.radius, obj.mf_outer.gray, obj.mf_outer.gradRad};
    col_titles = {'Radius (px)', 'Grayscale', 'Radial Gradient'};
    row_labels = {'Inner', 'Outer'};

    figure('Name', sprintf('Multi-Frame Comparison (%d frames)', n), 'Color', 'w');

    for col = 1:3
        for row = 1:2
            subplot(2, 3, (row-1)*3 + col); hold on;
            if row == 1
                theta_c = obj.mf_inner.theta;
                data_c  = inner_data{col};
            else
                theta_c = obj.mf_outer.theta;
                data_c  = outer_data{col};
            end
            for i = 1:n
                plot(theta_c{i}, data_c{i}, '-', ...
                    'Color', [colors(i,:), 0.7], 'LineWidth', 0.8, ...
                    'DisplayName', sprintf('Frame %d', obj.mf_frameIndices(i)));
            end
            xlim([0 360]); grid on;
            xlabel('Phase Angle (°)', 'Color', 'k');
            title(sprintf('%s  %s', row_labels{row}, col_titles{col}), 'Color', 'k');
            set(gca, 'XColor', 'k', 'YColor', 'k', 'Color', 'w', ...
                'GridColor', [0.15 0.15 0.15]);
            if col == 3
                legend('FontSize', 7, 'Location', 'best', ...
                    'TextColor', 'k', 'Color', [1 1 1], 'EdgeColor', [0.5 0.5 0.5]);
            end
            hold off;
        end
    end
end
