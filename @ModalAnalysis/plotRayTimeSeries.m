function plotRayTimeSeries(obj, phaseAngles_deg)
% 可视化：指定射线上各像素的时序信号与频谱（必须先 run()）
%   每条射线生成一张图（上：时域，下：频谱）
%   图例可点击：同步切换两个子图中同一像素的曲线
    set(0, 'DefaultFigureWindowStyle', 'docked');
    fileList = obj.getFileList();
    nFrames  = length(fileList);

    rVec   = ceil(obj.ring.innerRadius) : floor(obj.ring.outerRadius);
    nR     = length(rVec);
    nRays  = length(phaseAngles_deg);
    colors = jet(nR);

    lgdStyle = {'FontSize', 7, 'TextColor', 'k', 'Color', [1 1 1], ...
                'EdgeColor', [0.5 0.5 0.5], 'Location', 'eastoutside'};
    axStyle  = {'XColor', 'k', 'YColor', 'k', 'Color', 'w', ...
                'GridColor', [0.15 0.15 0.15]};

    subH = obj.box.yMax - obj.box.yMin + 1;
    subW = obj.box.xMax - obj.box.xMin + 1;
    Nhalf    = floor(nFrames / 2);
    freqAxis = (0 : Nhalf-1) / nFrames;

    for rayIdx = 1:nRays
        phi  = phaseAngles_deg(rayIdx) * pi / 180;
        cols = max(1, min(subW, round(obj.ring.centerLocal(1) + rVec * cos(phi))));
        rows = max(1, min(subH, round(obj.ring.centerLocal(2) + rVec * sin(phi))));

        % ── 读取全帧时序（子图坐标索引）────────────────────────────
        grayTS = zeros(nR, nFrames);
        for k = 1:nFrames
            frame    = obj.readFrame(fileList, k);
            subFrame = frame(obj.box.yMin:obj.box.yMax, obj.box.xMin:obj.box.xMax);
            for j = 1:nR
                grayTS(j, k) = subFrame(rows(j), cols(j));
            end
        end

        % ── 绘图 ────────────────────────────────────────────────────
        hAll = gobjects(nR, 2);
        figure('Name', sprintf('Ray %.0f° — Pixel Time Series & Spectrum', ...
            phaseAngles_deg(rayIdx)), 'Color', 'w');

        % 上图：时域
        subplot(2, 1, 1); hold on;
        for j = 1:nR
            h = plot(1:nFrames, grayTS(j,:), '-', 'Color', colors(j,:), ...
                'LineWidth', 0.8, 'DisplayName', sprintf('r=%d px', rVec(j)));
            h.UserData = j;
            hAll(j, 1) = h;
        end
        xlabel('Frame Index', 'Color', 'k');
        ylabel('Intensity', 'Color', 'k');
        title(sprintf('Time Series — Ray %.0f°', phaseAngles_deg(rayIdx)), 'Color', 'k');
        set(gca, axStyle{:}); grid on; hold off;
        lgd1 = legend(lgdStyle{:});

        % 下图：频谱
        subplot(2, 1, 2); hold on;
        for j = 1:nR
            sig = grayTS(j,:) - mean(grayTS(j,:));
            amp = abs(fft(sig));
            amp = amp(1:Nhalf) / nFrames;
            h = plot(freqAxis, amp, '-', 'Color', colors(j,:), ...
                'LineWidth', 0.8, 'DisplayName', sprintf('r=%d px', rVec(j)));
            h.UserData = j;
            hAll(j, 2) = h;
        end
        xlabel('Frequency (cycles/frame)', 'Color', 'k');
        ylabel('Amplitude', 'Color', 'k');
        title(sprintf('Spectrum — Ray %.0f°', phaseAngles_deg(rayIdx)), 'Color', 'k');
        set(gca, axStyle{:}); grid on; hold off;
        lgd2 = legend(lgdStyle{:});

        % legend 联动：点击任一图例，同步切换两图中对应像素的曲线
        lgd1.ItemHitFcn = @(~, ev) ModalAnalysis.toggleSeries(ev, hAll);
        lgd2.ItemHitFcn = @(~, ev) ModalAnalysis.toggleSeries(ev, hAll);
    end
end
