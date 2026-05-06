function plotOverview(obj)
% 可视化：全图总览（2 子图：Step1参考圆+边界框 / Step3拟合圆）
    set(0, 'DefaultFigureWindowStyle', 'docked');
    figure('Name', 'Overview: Full Frame', 'Color', 'w');

    t = linspace(0, 2*pi, 360);

    refX = obj.ring.referenceCenter(1) + obj.ring.referenceRadius * cos(t);
    refY = obj.ring.referenceCenter(2) + obj.ring.referenceRadius * sin(t);

    bx = [obj.box.xMin, obj.box.xMax, obj.box.xMax, obj.box.xMin, obj.box.xMin];
    by = [obj.box.yMin, obj.box.yMin, obj.box.yMax, obj.box.yMax, obj.box.yMin];

    % 子图坐标转全图坐标：加方框偏移
    offset     = [obj.box.xMin - 1, obj.box.yMin - 1];
    innerCen_g = obj.inner.circleCenter + offset;
    outerCen_g = obj.outer.circleCenter + offset;
    innerX = innerCen_g(1) + obj.inner.circleRadius * cos(t);
    innerY = innerCen_g(2) + obj.inner.circleRadius * sin(t);
    outerX = outerCen_g(1) + obj.outer.circleRadius * cos(t);
    outerY = outerCen_g(2) + obj.outer.circleRadius * sin(t);

    lgdStyle = {'FontSize', 9, 'TextColor', 'k', ...
                'Color', [1 1 1], 'EdgeColor', [0.5 0.5 0.5]};
    axStyle  = {'XColor', 'k', 'YColor', 'k', 'Color', 'w'};

    % ── 左图：全图 + Step1 参考圆 + 边界框 ──────────────────────────
    subplot(1, 2, 1);
    imagesc(obj.fullFrame); colormap(gca, 'gray'); axis image on; hold on;
    set(gca, axStyle{:});
    h_refCircle = plot(refX, refY, 'c-', 'LineWidth', 1.5, ...
        'DisplayName', sprintf('Ref Circle  r=%.2f px', obj.ring.referenceRadius));
    h_refCircle.UserData = 1;
    h_bbox = plot(bx, by, 'y-', 'LineWidth', 1.5, 'DisplayName', 'Bounding Box');
    h_bbox.UserData = 2;
    h_refCen = plot(obj.ring.referenceCenter(1), obj.ring.referenceCenter(2), 'c+', ...
        'MarkerSize', 10, 'LineWidth', 1.5, 'DisplayName', 'Reference Center');
    h_refCen.UserData = 3;
    lgd_left = legend(lgdStyle{:}, 'Location', 'best');
    title('Full Frame + Step 1 Reference', 'Color', 'k');
    xlabel('Col (px)', 'Color', 'k'); ylabel('Row (px)', 'Color', 'k');
    hold off;

    % ── 右图：全图 + Step3 内外拟合圆 ────────────────────────────────
    subplot(1, 2, 2);
    imagesc(obj.fullFrame); colormap(gca, 'gray'); axis image on; hold on;
    set(gca, axStyle{:});
    h_inner = plot(innerX, innerY, 'g-', 'LineWidth', 1.5, ...
        'DisplayName', sprintf('Inner  r=%.2f px', obj.inner.circleRadius));
    h_inner.UserData = 1;
    h_outer = plot(outerX, outerY, 'r-', 'LineWidth', 1.5, ...
        'DisplayName', sprintf('Outer  r=%.2f px', obj.outer.circleRadius));
    h_outer.UserData = 2;
    plot(innerCen_g(1), innerCen_g(2), 'g+', 'MarkerSize', 8, 'LineWidth', 1.5, ...
        'HandleVisibility', 'off');
    plot(outerCen_g(1), outerCen_g(2), 'r+', 'MarkerSize', 8, 'LineWidth', 1.5, ...
        'HandleVisibility', 'off');
    lgd_right = legend(lgdStyle{:}, 'Location', 'best');
    title('Full Frame + Fitted Circles (Global)', 'Color', 'k');
    xlabel('Col (px)', 'Color', 'k'); ylabel('Row (px)', 'Color', 'k');
    hold off;

    % ── legend 点击交互 ──────────────────────────────────────────────
    hLeft  = [h_refCircle; h_bbox; h_refCen];
    hRight = [h_inner; h_outer];
    lgd_left.ItemHitFcn  = @(~, ev) ModalAnalysis.toggleSeries(ev, hLeft);
    lgd_right.ItemHitFcn = @(~, ev) ModalAnalysis.toggleSeries(ev, hRight);
end
