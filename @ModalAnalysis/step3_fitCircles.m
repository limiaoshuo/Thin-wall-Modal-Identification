function step3_fitCircles(obj)
% Step 3: 1D K-Means 内外圈分离，构建 inner / outer / dual 结构体
%   从 obj.ringGrad 读取 Gx/Gy（无需外部传参）
%   算法：bwareaopen 去噪 → 极径计算 → K=2 聚类 → 内外分离
    subImg = obj.box.Img;
    Gx = obj.ringGrad.Gx;   % 子图坐标系，环外为 0
    Gy = obj.ringGrad.Gy;

    xc = obj.ring.centerLocal(1);
    yc = obj.ring.centerLocal(2);
    subSz = size(subImg);

    % ── 1. 连通域去噪 ────────────────────────────────────────────────
    BW_clean = bwareaopen(obj.finalEdges, obj.min_pixels);
    obj.cleanEdges = BW_clean;

    % ── 2. 提取有效边缘像素 ──────────────────────────────────────────
    [y, x] = find(BW_clean);
    if isempty(x)
        error('ModalAnalysis:noEdge', ...
            'No valid edge pixels found. Reduce min_pixels.');
    end

    % ── 3. 极径计算，1D K-Means K=2 ─────────────────────────────────
    distances = sqrt((x - xc).^2 + (y - yc).^2);
    [cluster_idx, cluster_centers] = kmeans(distances, 2);

    % ── 4. 内外圈判定（距离小 → 内圈）──────────────────────────────
    [sorted_centers, sort_order] = sort(cluster_centers);
    inner_px = (cluster_idx == sort_order(1));
    outer_px = (cluster_idx == sort_order(2));

    % ── 5. 生成内外圈掩膜 ────────────────────────────────────────────
    BW_inner = false(subSz);
    BW_outer = false(subSz);
    BW_inner(sub2ind(subSz, y(inner_px), x(inner_px))) = true;
    BW_outer(sub2ind(subSz, y(outer_px), x(outer_px))) = true;

    % ── 6. 构建内/外圆结构体 ─────────────────────────────────────────
    obj.inner = buildEdgeStruct(BW_inner, sorted_centers(1), ...
                                xc, yc, subImg, subSz, obj.ringGrad);
    obj.outer = buildEdgeStruct(BW_outer, sorted_centers(2), ...
                                xc, yc, subImg, subSz, obj.ringGrad);

    % ── 7. 构建双圆并集结构体 ────────────────────────────────────────
    BW_dual = BW_inner | BW_outer;
    [duRows, duCols] = find(BW_dual);
    linDual = sub2ind(subSz, duRows, duCols);

    du.Mask    = BW_dual;
    du.Row     = duRows;
    du.Col     = duCols;
    du.Theta   = mod(atan2(duRows - yc, duCols - xc) * 180/pi, 360);
    du.Gray    = subImg(linDual);
    [~, du.SortIdx] = sort(du.Theta);
    du.Grad    = extractGrad(obj.ringGrad, linDual);
    obj.dual   = du;
end

% ── 局部函数：从掩膜构建边缘结构体 ──────────────────────────────────────
function s = buildEdgeStruct(BW, circleRadius, xc, yc, subImg, subSz, rg)
    [eRows, eCols] = find(BW);
    linIdx = sub2ind(subSz, eRows, eCols);

    s.circleCenter = [xc, yc];
    s.circleRadius = circleRadius;
    s.Mask    = BW;
    s.Row     = eRows;
    s.Col     = eCols;
    s.Theta   = mod(atan2(eRows - yc, eCols - xc) * 180/pi, 360);
    s.Radius  = sqrt((eCols - xc).^2 + (eRows - yc).^2);
    s.Dev     = s.Radius - circleRadius;
    s.Gray    = subImg(linIdx);
    [~, s.SortIdx] = sort(s.Theta);
    s.Grad    = extractGrad(rg, linIdx);
end

% ── 局部函数：按线性索引从 ringGrad 提取各梯度分量 ───────────────────────
function g = extractGrad(rg, linIdx)
    g.Gx      = rg.Gx(linIdx);
    g.Gy      = rg.Gy(linIdx);
    g.Gmag    = rg.Gmag(linIdx);
    g.Gdir    = rg.Gdir(linIdx);
    g.Gradial = rg.Gradial(linIdx);
end
