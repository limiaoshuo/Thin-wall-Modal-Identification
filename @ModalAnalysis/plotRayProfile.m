function plotRayProfile(obj, phaseAngles_deg)
% 可视化：沿指定相位角的 ROI 一维剖面（灰度 / 梯度幅值 / 径向梯度）
    phaseAngles_rad = phaseAngles_deg * pi / 180;
    nRays  = length(phaseAngles_deg);
    colors = lines(nRays);

    rVec = ceil(obj.ring.innerRadius) : floor(obj.ring.outerRadius);
    nR   = length(rVec);

    grayProfiles    = zeros(nRays, nR);
    gradProfiles    = zeros(nRays, nR);
    gradRadProfiles = zeros(nRays, nR);

    for i = 1:nRays
        phi = phaseAngles_rad(i);
        for j = 1:nR
            r   = rVec(j);
            col = round(obj.ring.centerLocal(1) + r * cos(phi));
            row = round(obj.ring.centerLocal(2) + r * sin(phi));
            grayProfiles(i,j)    = obj.ring.Img(row, col);
            gradProfiles(i,j)    = obj.ringGrad.Gmag(row, col);
            gradRadProfiles(i,j) = obj.ringGrad.Gradial(row, col);
        end
    end

    figure('Name', 'Ray Profile Analysis', 'Color', 'w');

    subplot(3, 2, [1 3 5]);
    imagesc(obj.ring.Img, [0 255]); colormap(gca, 'gray'); axis image; hold on;
    set(gca, 'XColor', 'k', 'YColor', 'k', 'Color', 'w');
    for i = 1:nRays
        phi   = phaseAngles_rad(i);
        x_end = obj.ring.centerLocal(1) + obj.ring.outerRadius * cos(phi);
        y_end = obj.ring.centerLocal(2) + obj.ring.outerRadius * sin(phi);
        plot([obj.ring.centerLocal(1), x_end], [obj.ring.centerLocal(2), y_end], ...
            '-', 'Color', colors(i,:), 'LineWidth', 1.5, ...
            'DisplayName', sprintf('%.0f°', phaseAngles_deg(i)));
    end
    lgd_img = legend('Location', 'best', 'FontSize', 9, ...
        'TextColor', 'k', 'Color', [1 1 1], 'EdgeColor', [0.5 0.5 0.5]);
    title('Ring Image + Ray Directions', 'Color', 'k');
    hold off;

    axRight(1) = subplot(3, 2, 2);
    axRight(2) = subplot(3, 2, 4);
    axRight(3) = subplot(3, 2, 6);

    profiles = {grayProfiles, gradProfiles, gradRadProfiles};
    yLabels  = {'Intensity', 'Gradient Magnitude', 'Radial Gradient'};
    titles   = {'Grayscale along Ray', 'Gradient Magnitude along Ray', 'Radial Gradient along Ray'};
    hLines   = gobjects(nRays, 3);

    for k = 1:3
        axes(axRight(k)); hold on; %#ok<LAXES>
        for i = 1:nRays
            h = plot(rVec, profiles{k}(i,:), '-', ...
                'Color', colors(i,:), 'LineWidth', 1.5, ...
                'DisplayName', sprintf('%.0f°', phaseAngles_deg(i)));
            h.UserData  = i;
            hLines(i,k) = h;
        end
        if k == 3, xlabel('Radius (px)', 'Color', 'k'); end
        ylabel(yLabels{k}, 'Color', 'k');
        title(titles{k}, 'Color', 'k');
        set(gca, 'XColor', 'k', 'YColor', 'k', 'Color', 'w', ...
            'GridColor', [0.15 0.15 0.15]);
        grid on; hold off;
    end

    for k = 1:3
        axes(axRight(k)); %#ok<LAXES>
        lgd = legend('Location', 'best', 'FontSize', 9, ...
            'TextColor', 'k', 'Color', [1 1 1], 'EdgeColor', [0.5 0.5 0.5]);
        lgd.ItemHitFcn = @(~, ev) ModalAnalysis.toggleRay(ev, hLines);
    end
    lgd_img.ItemHitFcn = @(~, ev) ModalAnalysis.toggleRay(ev, hLines);
end
