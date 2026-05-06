function runBatch(obj)
% 批量时域灰度提取（必须先 run()）
%   固定 dual.Mask 位置，对全部帧提取灰度时序
%   结果按像素相位升序排列：
%     batch_theta   (nPts,1)       — 各像素相位 [°]
%     batch_radius  (nPts,1)       — 各像素到圆心距离 [px]
%     batch_in_out  (nPts,1)       — 内圈 = -1，外圈 = +1
%     batch_grayTS  (nPts,nFrames) — 灰度时序矩阵
    fileList = obj.getFileList();
    nFrames  = length(fileList);

    % 从 dual 结构体取相位升序的像素坐标（均为子图坐标）
    si          = obj.dual.SortIdx;
    rows        = obj.dual.Row(si);    % 子图行号，相位升序
    cols        = obj.dual.Col(si);    % 子图列号，相位升序
    nPts        = length(rows);
    sortedTheta = obj.dual.Theta(si);

    subSz  = [obj.box.yMax - obj.box.yMin + 1, obj.box.xMax - obj.box.xMin + 1];
    linIdx = sub2ind(subSz, rows, cols);   % 子图线性索引

    % ── 半径 ─────────────────────────────────────────────────────────
    xc = obj.ring.centerLocal(1);
    yc = obj.ring.centerLocal(2);
    sortedRadius = sqrt((cols - xc).^2 + (rows - yc).^2);

    % ── 内/外圈标记（内圈 -1，外圈 +1）──────────────────────────────
    isInner    = obj.inner.Mask(linIdx);   % logical，利用已有掩膜直接判断
    sortedInOut = ones(nPts, 1);
    sortedInOut(isInner) = -1;

    % ── 逐帧提取灰度时序 ─────────────────────────────────────────────
    grayTS = zeros(nPts, nFrames);
    for k = 1:nFrames
        frame    = obj.readFrame(fileList, k);
        subFrame = frame(obj.box.yMin:obj.box.yMax, obj.box.xMin:obj.box.xMax);
        grayTS(:, k) = subFrame(linIdx);
    end

    obj.batch_theta  = sortedTheta;
    obj.batch_radius = sortedRadius;
    obj.batch_in_out = sortedInOut;
    obj.batch_grayTS = grayTS;

    fprintf('时序矩阵大小：%d 像素 × %d 帧\n', nPts, nFrames);
end
