function step2_extractEdges(obj, frame)
% Step 2: 子图裁剪、Canny 边缘检测、圆环图层与梯度结构体
%   输入 : frame    — 全尺寸 double 灰度图
%   输出 : 无返回值；结果写入 obj 属性：
%           box.Img  ring.Img  ringGrad(Gx/Gy/Gmag/Gdir/Gradial)  finalEdges
    obj.fullFrame = frame;

    % ── 方框子图（边界框矩形裁剪）────────────────────────────────────
    subImg     = frame(obj.box.yMin:obj.box.yMax, obj.box.xMin:obj.box.xMax);
    obj.box.Img = subImg;

    % ── ROI 环带掩膜（子图坐标，依赖全图坐标的 meshgrid）────────────
    [X_sub, Y_sub] = meshgrid(obj.box.xMin:obj.box.xMax, obj.box.yMin:obj.box.yMax);
    R_sub    = sqrt((X_sub - obj.ring.referenceCenter(1)).^2 + ...
                    (Y_sub - obj.ring.referenceCenter(2)).^2);
    ringMask = (R_sub >= obj.ring.innerRadius) & (R_sub <= obj.ring.outerRadius);

    % ── 梯度计算（Sobel，/8 归一化）──────────────────────────────────
    [Gx, Gy]           = imgradientxy(subImg);
    [gradMag, gradDir] = imgradient(subImg);   % gradDir 单位：度
    Gx      = Gx      / 8;
    Gy      = Gy      / 8;
    gradMag = gradMag / 8;

    % ── 径向梯度（子图局部坐标系）───────────────────────────────────
    [colGrid, rowGrid] = meshgrid(1:size(subImg,2), 1:size(subImg,1));
    thetaMap  = atan2(rowGrid - obj.ring.centerLocal(2), ...
                      colGrid - obj.ring.centerLocal(1));
    gradRadial = Gx .* cos(thetaMap) + Gy .* sin(thetaMap);

    % ── 圆环子图（环外置 0）──────────────────────────────────────────
    ringImg = zeros(size(subImg));
    ringImg(ringMask) = subImg(ringMask);
    obj.ring.Img = ringImg;

    % ── 圆环梯度结构体（环外置 0）────────────────────────────────────
    rg = struct();
    rg.Gx      = zeros(size(subImg)); rg.Gx(ringMask)      = Gx(ringMask);
    rg.Gy      = zeros(size(subImg)); rg.Gy(ringMask)      = Gy(ringMask);
    rg.Gmag    = zeros(size(subImg)); rg.Gmag(ringMask)    = gradMag(ringMask);
    rg.Gdir    = zeros(size(subImg)); rg.Gdir(ringMask)    = gradDir(ringMask);
    rg.Gradial = zeros(size(subImg)); rg.Gradial(ringMask) = gradRadial(ringMask);
    obj.ringGrad = rg;

    % ── Canny 边缘 ∩ 圆环掩膜 ────────────────────────────────────────
    obj.finalEdges = edge(subImg, 'Canny') & ringMask;
end
