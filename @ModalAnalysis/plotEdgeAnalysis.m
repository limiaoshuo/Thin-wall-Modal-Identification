function plotEdgeAnalysis(obj)
% 可视化：内外圆拟合结果与边缘偏差
    set(0, 'DefaultFigureWindowStyle', 'docked');

    lgdStyle = {'FontSize', 9, 'TextColor', 'k', ...
                'Color', [1 1 1], 'EdgeColor', [0.5 0.5 0.5]};
    axStyle  = {'XColor', 'k', 'YColor', 'k', ...
                'Color', 'w', 'GridColor', [0.15 0.15 0.15]};

    t      = linspace(0, 2*pi, 360);
    innerX = obj.inner.circleCenter(1) + obj.inner.circleRadius * cos(t);
    innerY = obj.inner.circleCenter(2) + obj.inner.circleRadius * sin(t);
    outerX = obj.outer.circleCenter(1) + obj.outer.circleRadius * cos(t);
    outerY = obj.outer.circleCenter(2) + obj.outer.circleRadius * sin(t);

    si = obj.inner.SortIdx;
    so = obj.outer.SortIdx;

    % ── 图1：三图对比（finalEdges / cleanEdges / dual.Mask）────────────
    figure('Name', 'Edge Mask Comparison', 'Color', 'w');
    masks  = {double(obj.finalEdges), double(obj.cleanEdges), double(obj.dual.Mask)};
    titles = {'finalEdges (Canny ∩ ring)', 'cleanEdges (bwareaopen)', ...
              'dual.Mask (inner ∪ outer)'};
    axComp     = gobjects(1, 3);
    hInnerComp = gobjects(1, 3);
    hOuterComp = gobjects(1, 3);
    lgdComp    = gobjects(1, 3);

    for k = 1:3
        axComp(k) = subplot(1, 3, k);
        imagesc(masks{k}); colormap(gca, 'gray'); axis image on; hold on;
        hInnerComp(k) = plot(innerX, innerY, 'g-', 'LineWidth', 1.5, ...
            'DisplayName', sprintf('Inner r=%.2f', obj.inner.circleRadius));
        hInnerComp(k).UserData = 1;
        hOuterComp(k) = plot(outerX, outerY, 'r-', 'LineWidth', 1.5, ...
            'DisplayName', sprintf('Outer r=%.2f', obj.outer.circleRadius));
        hOuterComp(k).UserData = 2;
        set(gca, 'XColor', 'k', 'YColor', 'k', 'Color', 'w');
        lgdComp(k) = legend(lgdStyle{:}, 'Location', 'best');
        title(titles{k}, 'Color', 'k');
        xlabel('Col (px)', 'Color', 'k'); ylabel('Row (px)', 'Color', 'k');
        hold off;
    end
    hFig1 = [hInnerComp; hOuterComp];
    for k = 1:3
        lgdComp(k).ItemHitFcn = @(~, ev) ModalAnalysis.toggleSeries(ev, hFig1);
    end
    linkaxes(axComp, 'xy');

    % ── 图2：圆拟合与偏差分析 ──────────────────────────────────────────
    figure('Name', 'Edge Circle Fitting & Deviation Analysis', 'Color', 'w');

    subplot(3, 2, [1 3 5]);
    set(gca, axStyle{:}, 'YDir', 'reverse'); axis image; hold on;

    cx = obj.inner.circleCenter(1);
    cy = obj.inner.circleCenter(2);
    tArc    = linspace(0, 2*pi, 361);
    gridClr = [0.80 0.80 0.80];

    % ── 极坐标网格 ───────────────────────────────────────────────────
    r_step  = max(5, 5 * round((obj.outer.circleRadius - obj.inner.circleRadius) / 20));
    r_lo    = floor((obj.inner.circleRadius - r_step) / r_step) * r_step;
    r_hi    = ceil( (obj.outer.circleRadius + r_step) / r_step) * r_step;
    r_ticks = r_lo : r_step : r_hi;
    for r = r_ticks
        plot(cx + r*cos(tArc), cy + r*sin(tArc), '-', 'Color', gridClr, ...
            'LineWidth', 0.5, 'HandleVisibility', 'off');
        text(cx + r + 1, cy, sprintf('%dpx', round(r)), ...
            'FontSize', 6, 'Color', [0.55 0.55 0.55], ...
            'VerticalAlignment', 'bottom', 'HandleVisibility', 'off');
    end
    for phi_deg = 0:45:315
        phi = phi_deg * pi / 180;
        plot([cx, cx + r_hi*cos(phi)], [cy, cy + r_hi*sin(phi)], '-', ...
            'Color', gridClr, 'LineWidth', 0.5, 'HandleVisibility', 'off');
        text(cx + (r_hi+9)*cos(phi), cy + (r_hi+9)*sin(phi), ...
            sprintf('%d°', phi_deg), 'FontSize', 7, 'Color', [0.35 0.35 0.35], ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
            'HandleVisibility', 'off');
    end

    % ── 边缘像素点与拟合圆 ───────────────────────────────────────────
    [iRows, iCols] = find(obj.inner.Mask);
    [oRows, oCols] = find(obj.outer.Mask);
    plot(iCols, iRows, 'k.', 'MarkerSize', 2, 'HandleVisibility', 'off');
    plot(oCols, oRows, 'k.', 'MarkerSize', 2, 'HandleVisibility', 'off');

    h_innerLine = plot(innerX, innerY, 'g-', 'LineWidth', 1.5, ...
        'DisplayName', sprintf('Inner Circle  r=%.2f px', obj.inner.circleRadius));
    h_innerLine.UserData = 1;
    h_outerLine = plot(outerX, outerY, 'r-', 'LineWidth', 1.5, ...
        'DisplayName', sprintf('Outer Circle  r=%.2f px', obj.outer.circleRadius));
    h_outerLine.UserData = 2;
    plot(cx, cy, 'b+', 'MarkerSize', 10, 'LineWidth', 1.5, ...
        'DisplayName', 'Reference Center');

    lgd1 = legend(lgdStyle{:}, 'Location', 'best');
    title('Edge Mask + Polar Grid', 'Color', 'k');
    xlabel('Col (px)', 'Color', 'k'); ylabel('Row (px)', 'Color', 'k');
    xlim(cx + [-1 1] * (r_hi + 18));
    ylim(cy + [-1 1] * (r_hi + 18));
    hold off;

    % ── 外圆偏差 ────────────────────────────────────────────────────
    subplot(3, 2, 2);
    h_outerDev = plot(obj.outer.Theta(so), obj.outer.Dev(so), ...
        'r-', 'LineWidth', 1, 'DisplayName', 'Outer Deviation');
    h_outerDev.UserData = 2;
    hold on;
    yline(0, 'k--', 'LineWidth', 1, 'HandleVisibility', 'off');
    set(gca, axStyle{:}); grid on;
    title(sprintf('Outer Edge Deviation  (r=%.2f px)', obj.outer.circleRadius), 'Color', 'k');
    xlabel('Phase Angle (°)', 'Color', 'k'); ylabel('Deviation (px)', 'Color', 'k');
    xlim([0 360]);
    lgd2 = legend(lgdStyle{:}, 'Location', 'best');
    hold off;

    % ── 内圆偏差 ────────────────────────────────────────────────────
    subplot(3, 2, 4);
    h_innerDev = plot(obj.inner.Theta(si), obj.inner.Dev(si), ...
        'g-', 'LineWidth', 1, 'DisplayName', 'Inner Deviation');
    h_innerDev.UserData = 1;
    hold on;
    yline(0, 'k--', 'LineWidth', 1, 'HandleVisibility', 'off');
    set(gca, axStyle{:}); grid on;
    title(sprintf('Inner Edge Deviation  (r=%.2f px)', obj.inner.circleRadius), 'Color', 'k');
    xlabel('Phase Angle (°)', 'Color', 'k'); ylabel('Deviation (px)', 'Color', 'k');
    xlim([0 360]);
    lgd4 = legend(lgdStyle{:}, 'Location', 'best');
    hold off;

    % ── 径向梯度与灰度 ──────────────────────────────────────────────
    ax6 = subplot(3, 2, 6);
    yyaxis(ax6, 'left');
    h_innerGrad = plot(obj.inner.Theta(si), obj.inner.Grad.Gradial(si), ...
        'g-', 'LineWidth', 1, 'DisplayName', 'Inner GradRad');
    h_innerGrad.UserData = 1;
    hold on;
    h_outerGrad = plot(obj.outer.Theta(so), obj.outer.Grad.Gradial(so), ...
        'r-', 'LineWidth', 1, 'DisplayName', 'Outer GradRad');
    h_outerGrad.UserData = 2;
    yline(0, 'k--', 'LineWidth', 1, 'HandleVisibility', 'off');
    ylabel('Radial Gradient (normalized)', 'Color', 'k');
    ax6.YAxis(1).Color = 'k';

    yyaxis(ax6, 'right');
    h_innerGray = plot(obj.inner.Theta(si), obj.inner.Gray(si), ...
        'g--', 'LineWidth', 1, 'DisplayName', 'Inner Gray');
    h_innerGray.UserData = 1;
    h_outerGray = plot(obj.outer.Theta(so), obj.outer.Gray(so), ...
        'r--', 'LineWidth', 1, 'DisplayName', 'Outer Gray');
    h_outerGray.UserData = 2;
    yyaxis(ax6, 'left');  leftLim = ylim(ax6);
    yyaxis(ax6, 'right');
    ylim(ax6, leftLim + 128);
    ylabel('Grayscale Intensity', 'Color', 'k');
    ax6.YAxis(2).Color = 'k';

    set(ax6, 'XColor', 'k', 'Color', 'w', 'GridColor', [0.15 0.15 0.15]);
    grid on;
    title('Edge Radial Gradient & Grayscale vs Phase Angle', 'Color', 'k');
    xlabel('Phase Angle (°)', 'Color', 'k');
    xlim([0 360]);
    lgd6 = legend(lgdStyle{:}, 'Location', 'best');
    hold off;

    hFig2 = [h_innerLine, h_innerDev, h_innerGrad, h_innerGray; ...
             h_outerLine, h_outerDev, h_outerGrad, h_outerGray];
    lgd1.ItemHitFcn = @(~, ev) ModalAnalysis.toggleSeries(ev, hFig2);
    lgd2.ItemHitFcn = @(~, ev) ModalAnalysis.toggleSeries(ev, hFig2);
    lgd4.ItemHitFcn = @(~, ev) ModalAnalysis.toggleSeries(ev, hFig2);
    lgd6.ItemHitFcn = @(~, ev) ModalAnalysis.toggleSeries(ev, hFig2);
end
