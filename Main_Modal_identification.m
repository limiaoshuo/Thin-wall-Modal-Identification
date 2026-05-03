% =========================================================================
% Main_Modal_identification.m
% Pipeline: Reference Detection -> Edge Extraction -> Deviation Analysis
% =========================================================================

imgFolder     = 'F:\Thin-wall modal analysis_20260430\4-26\images\6000-1\camera\2026-04-26 195020\'; % 图像文件夹路径
numInitFrames = 5;                                                                                    % 用于建立参考圆的初始帧数

fileList = sort({dir(fullfile(imgFolder, '*.bmp')).name}); % 按文件名排序读取所有帧

% =========================================================================
% STEP 1: Reference Circle Detection & ROI Definition
% =========================================================================
initCenters = zeros(numInitFrames, 2); % 存储各帧圆心坐标
initRadii   = zeros(numInitFrames, 1); % 存储各帧圆半径

for k = 1:numInitFrames
    frame = imread(fullfile(imgFolder, fileList{k}));          % 读取第k帧
    if size(frame, 3) == 3, frame = rgb2gray(frame); end       % 转灰度
    [h, w] = size(frame);
    [centers, radii] = imfindcircles(frame, ...
        [round(min(h,w)*0.35), round(min(h,w)*0.55)], ...      % 搜索半径范围：图像短边的35%~55%
        'ObjectPolarity', 'dark', 'Sensitivity', 0.98);        % 暗色圆，高灵敏度
    initCenters(k,:) = centers(1,:);                           % 取最显著的圆
    initRadii(k)     = radii(1);
end

referenceCenter = mean(initCenters, 1); % 参考圆心（5帧均值）
referenceRadius = mean(initRadii);      % 参考半径（5帧均值）
roiInnerRadius  = referenceRadius - 10; % ROI内边界（参考半径内缩10px）
roiOuterRadius  = referenceRadius + 10; % ROI外边界（参考半径外扩10px）

% =========================================================================
% STEP 2: Bounding Box, Zero-Padding & Cartesian Edge Detection
% =========================================================================
frame1 = imread(fullfile(imgFolder, fileList{1})); % 读取第1帧用于边缘检测
if size(frame1, 3) == 3, frame1 = rgb2gray(frame1); end
frame1 = double(frame1);                           % 转double以便梯度计算
[h, w] = size(frame1);

xMin = max(1, floor(referenceCenter(1) - roiOuterRadius)); % 裁剪框左边界
xMax = min(w, ceil(referenceCenter(1)  + roiOuterRadius)); % 裁剪框右边界
yMin = max(1, floor(referenceCenter(2) - roiOuterRadius)); % 裁剪框上边界
yMax = min(h, ceil(referenceCenter(2)  + roiOuterRadius)); % 裁剪框下边界

centerLocal = [referenceCenter(1) - xMin + 1, ...
               referenceCenter(2) - yMin + 1];             % 圆心在子图局部坐标中的位置（列，行）

[X_sub, Y_sub] = meshgrid(xMin:xMax, yMin:yMax);                                              % 裁剪框内笛卡尔网格（全局坐标）
R_sub = sqrt((X_sub - referenceCenter(1)).^2 + (Y_sub - referenceCenter(2)).^2);              % 各像素到圆心的径向距离

localRoiMask = (R_sub >= roiInnerRadius) & (R_sub <= roiOuterRadius); % 环形ROI掩膜

subImage = frame1(yMin:yMax, xMin:xMax); % 裁剪子图

[Gx, Gy]           = imgradientxy(subImage);           % 计算X/Y方向梯度分量
[gradMag, gradDir] = imgradient(subImage);             % 计算梯度幅值与方向

gradNormFactor = 1/8;          % Sobel核归一化因子（Prewitt=1/6，Roberts=1/2）
Gx      = Gx      * gradNormFactor;
Gy      = Gy      * gradNormFactor;
gradMag = gradMag * gradNormFactor;

rawEdges   = edge(subImage, 'Canny');                  % 在原图上做Canny边缘检测（无人工边界）
finalEdges = rawEdges & localRoiMask;                  % 保留ROI内的边缘

roiGray = zeros(size(subImage)); roiGray(localRoiMask) = subImage(localRoiMask); % ROI内灰度
roiGrad = zeros(size(subImage)); roiGrad(localRoiMask) = gradMag(localRoiMask); % ROI内梯度幅值

[colGrid, rowGrid] = meshgrid(1:size(subImage,2), 1:size(subImage,1));           % 子图局部坐标网格
thetaMap = atan2(rowGrid - centerLocal(2), colGrid - centerLocal(1));            % 各像素相位角（局部坐标）
roiGradRadial = zeros(size(subImage));
roiGradRadial(localRoiMask) = Gx(localRoiMask) .* cos(thetaMap(localRoiMask)) + ...
                               Gy(localRoiMask) .* sin(thetaMap(localRoiMask)); % 径向梯度分量

%% =========================================================================
% STEP 3: Circle Fitting on Edge Points & ROI_Edges Extraction
% =========================================================================

% 按 referenceRadius 将 finalEdges 分为内外两组，分别写入二值图供 imfindcircles 使用
[edgeRows, edgeCols] = find(finalEdges);
edgePtsR      = sqrt((edgeCols - centerLocal(1)).^2 + (edgeRows - centerLocal(2)).^2);
innerMask_pts = edgePtsR < referenceRadius;
innerPts = [edgeCols( innerMask_pts), edgeRows( innerMask_pts)]; % [col, row]，临时变量
outerPts = [edgeCols(~innerMask_pts), edgeRows(~innerMask_pts)];

innerEdgeImg = false(size(subImage));
outerEdgeImg = false(size(subImage));
innerEdgeImg(sub2ind(size(subImage), innerPts(:,2), innerPts(:,1))) = true;
outerEdgeImg(sub2ind(size(subImage), outerPts(:,2), outerPts(:,1))) = true;

% 内外分组分别拟合圆（imfindcircles）
[iCenters, iRadii] = imfindcircles(innerEdgeImg, ...
    [floor(roiInnerRadius), ceil(referenceRadius)], ...
    'ObjectPolarity', 'dark', 'Sensitivity', 0.99, 'Method', 'TwoStage');
[oCenters, oRadii] = imfindcircles(outerEdgeImg, ...
    [floor(referenceRadius), ceil(roiOuterRadius)], ...
    'ObjectPolarity', 'dark', 'Sensitivity', 0.99, 'Method', 'TwoStage');

innerCircleCenter = iCenters(1,:);  % 局部坐标 [col, row]
innerCircleRadius = iRadii(1);
outerCircleCenter = oCenters(1,:);
outerCircleRadius = oRadii(1);

% 基于拟合圆生成非对称环带掩膜，与 finalEdges 交集得到最终边缘
innerEdgeLo = -3;   % 内圆环带下限（px，负=偏内）
innerEdgeHi =  1;   % 内圆环带上限（px，正=偏外）
outerEdgeLo = -1;   % 外圆环带下限
outerEdgeHi =  3.5; % 外圆环带上限

R_fromInner = sqrt((colGrid - innerCircleCenter(1)).^2 + (rowGrid - innerCircleCenter(2)).^2);
R_fromOuter = sqrt((colGrid - outerCircleCenter(1)).^2 + (rowGrid - outerCircleCenter(2)).^2);

innerCircleMask = (R_fromInner >= innerCircleRadius + innerEdgeLo) & (R_fromInner <= innerCircleRadius + innerEdgeHi);
outerCircleMask = (R_fromOuter >= outerCircleRadius + outerEdgeLo) & (R_fromOuter <= outerCircleRadius + outerEdgeHi);
CircleMask    = innerCircleMask | outerCircleMask;

innerEdgeMask = finalEdges & innerCircleMask;
outerEdgeMask = finalEdges & outerCircleMask;
roiEdgesMask  = innerEdgeMask | outerEdgeMask;

% 基于 innerEdgeMask / outerEdgeMask 计算各像素的偏差与径向梯度（向量，按像素逐点）
[iERows, iECols] = find(innerEdgeMask);
linInner         = sub2ind(size(subImage), iERows, iECols);
innerEdgeDev     = sqrt((iECols - innerCircleCenter(1)).^2 + (iERows - innerCircleCenter(2)).^2) - innerCircleRadius;
innerEdgeTheta   = mod(atan2(iERows - innerCircleCenter(2), iECols - innerCircleCenter(1)) * 180/pi, 360);
innerEdgeGradRad = Gx(linInner) .* cos(thetaMap(linInner)) + Gy(linInner) .* sin(thetaMap(linInner));
innerEdgeGray    = subImage(linInner);

[oERows, oECols] = find(outerEdgeMask);
linOuter         = sub2ind(size(subImage), oERows, oECols);
outerEdgeDev     = sqrt((oECols - outerCircleCenter(1)).^2 + (oERows - outerCircleCenter(2)).^2) - outerCircleRadius;
outerEdgeTheta   = mod(atan2(oERows - outerCircleCenter(2), oECols - outerCircleCenter(1)) * 180/pi, 360);
outerEdgeGradRad = Gx(linOuter) .* cos(thetaMap(linOuter)) + Gy(linOuter) .* sin(thetaMap(linOuter));
outerEdgeGray    = subImage(linOuter);

%% =========================================================================
% Visualization
% =========================================================================
res.subImage            = subImage;
res.xMin                = xMin;     res.xMax = xMax;
res.yMin                = yMin;     res.yMax = yMax;
res.referenceCenter     = referenceCenter;
res.centerLocal         = centerLocal;
res.referenceRadius     = referenceRadius;
res.roiInnerRadius      = roiInnerRadius;
res.roiOuterRadius      = roiOuterRadius;
res.roiGray             = roiGray;
res.roiGrad             = roiGrad;
res.roiGradRadial       = roiGradRadial;
res.finalEdges          = finalEdges;
res.innerCircleCenter   = innerCircleCenter;
res.innerCircleRadius   = innerCircleRadius;
res.outerCircleCenter   = outerCircleCenter;
res.outerCircleRadius   = outerCircleRadius;
res.innerEdgeMask       = innerEdgeMask;
res.outerEdgeMask       = outerEdgeMask;
res.CircleMask          = CircleMask;
res.roiEdgesMask        = roiEdgesMask;
res.innerEdgeDev        = innerEdgeDev;
res.innerEdgeTheta      = innerEdgeTheta;
res.innerEdgeGradRad    = innerEdgeGradRad;
res.innerEdgeGray       = innerEdgeGray;
res.outerEdgeDev        = outerEdgeDev;
res.outerEdgeTheta      = outerEdgeTheta;
res.outerEdgeGradRad    = outerEdgeGradRad;
res.outerEdgeGray       = outerEdgeGray;

phaseAngles_deg = (0:360/8:360/8*7)+30; % 要分析的相位角（可修改，单位：度，0°=右，顺时针增大）
Plot_Ray_Profile(res, phaseAngles_deg);
Plot_Edge_Analysis(res);

% Plot_Modal_Results(res);
