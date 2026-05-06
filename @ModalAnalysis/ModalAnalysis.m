classdef ModalAnalysis < handle
% ModalAnalysis  薄壁件圆边缘检测与模态分析
%
%   单帧:
%       ma = ModalAnalysis('path/to/images');
%       ma.run();
%       ma.plotRayProfile((0:45:315)+30);
%       ma.plotEdgeAnalysis();
%
%   多帧检查（参考圆自动沿用）:
%       ma.runFrame(k);          % 更新所有当前帧属性，可接着用 plotEdgeAnalysis
%
%   批量时域灰度提取:
%       ma.runBatch();           % 必须先 run()；输出 batch_theta / batch_grayTS
%
%   调参后重跑:
%       ma.min_pixels = 200; ma.run();

    % =====================================================================
    % 可调参数
    % =====================================================================
    properties
        imgFolder     (1,:) char
        numInitFrames (1,1) double = 5
        min_pixels    (1,1) double = 400   % 连通域面积阈值，低于此值的噪点被剔除
        Fs                         = 6000  % 采样率 [Hz]
    end

    % =====================================================================
    % 分析结果（外部只读）
    % =====================================================================
    properties (SetAccess = private)
        
        fullFrame  (:,:) double         % 完整帧灰度图（全图，double）

        % ── Step 1: 方框子图结构体（所有帧共享，run/runFrame 只建一次）────────
        box     % 字段：
                %   .xMin .xMax  方框左/右列边界（全图坐标）
                %   .yMin .yMax  方框上/下行边界（全图坐标）
                %   .Img         方框子图灰度（边界框矩形裁剪，double）

        % ── Step 1: 圆环参数结构体（所有帧共享）─────────────────────────────
        ring    % 字段：
                %   .referenceCenter [col,row]  参考圆圆心，全图坐标，多帧均值
                %   .referenceRadius [px]        参考圆半径，多帧均值
                %   .innerRadius     [px]        ROI 内径 = referenceRadius - 10
                %   .outerRadius     [px]        ROI 外径 = referenceRadius + 10
                %   .centerLocal     [col,row]   圆心在方框子图中的坐标
                %   .Img             (:,:)       圆环子图（环带内灰度，环外为 0）

        % ── Step 2: 图像图层（子图坐标）─────────────────────────────────────
        ringGrad                        % 圆环梯度结构体（环外为 0，Gdir 单位：度）
                                        %   .Gx      x 方向梯度（Sobel，已 /8）
                                        %   .Gy      y 方向梯度（Sobel，已 /8）
                                        %   .Gmag    梯度幅值 = sqrt(Gx²+Gy²)/8
                                        %   .Gdir    梯度方向 [°]，atan2(Gy,Gx)
                                        %   .Gradial 径向梯度 = Gx·cosφ + Gy·sinφ
        finalEdges (:,:) logical        % Canny 边缘 ∩ ROI 环带掩膜
        cleanEdges (:,:) logical        % finalEdges 经 bwareaopen 去噪后的结果

        % ── Step 3: 内圆边缘结构体（子图坐标）──────────────────────────────
        inner   % 字段：
                %   .circleCenter [col,row]  拟合圆心（= ring.centerLocal）
                %   .circleRadius [px]       拟合半径（K-Means 聚类中心距离）
                %   .Mask         logical    内圆边缘像素掩膜
                %   .Row .Col     (:,1)      边缘像素行/列号，find 扫描序
                %   .Theta        (:,1)      相位角 [°, 0~360)，find 扫描序
                %   .Radius       (:,1)      到圆心距离 [px]，find 扫描序
                %   .Dev          (:,1)      径向偏差 = Radius − circleRadius [px]
                %   .Gray         (:,1)      灰度值，find 扫描序
                %   .SortIdx      (:,1)      argsort(Theta)，用于相位升序索引
                %   .Grad         struct     各边缘像素处的梯度（字段同 ringGrad）
                %       .Gx .Gy .Gmag .Gdir .Gradial

        % ── Step 3: 外圆边缘结构体，字段同 inner ────────────────────────────
        outer

        % ── Step 3: 双圆并集结构体（inner ∪ outer）──────────────────────────
        dual    % 字段：
                %   .Mask    logical  并集掩膜（= inner.Mask | outer.Mask）
                %   .Row .Col .Theta .Gray .SortIdx（排列方式同 inner）
                %   .Grad    struct   各字段同 ringGrad

        % ── 批量时域结果（runBatch 填充）─────────────────────────────────────
        batch_theta   (:,1) double      % dual 各像素相位角 [°]，相位升序排列
        batch_radius  (:,1) double      % 各像素到圆心距离 [px]，与 batch_theta 同序
        batch_in_out  (:,1) double      % 内圈像素 = -1，外圈像素 = +1，与 batch_theta 同序
        batch_grayTS  (:,:) double      % 灰度时序矩阵，nPts × nFrames

        % ── 多帧比较结果（runFrame 向量输入时填充）──────────────────────────
        mf_frameIndices (:,1) double    % 已处理的帧编号列表
        mf_inner                        % 内圆多帧数据（各字段均为 cell(n,1)）：
                                        %   .theta .radius .gray .gradRad
        mf_outer                        % 外圆多帧数据，字段同 mf_inner

    end

    % =====================================================================
    % 公开方法（函数体在同名 .m 文件中）
    % =====================================================================
    methods
        function obj = ModalAnalysis(imgFolder, numInitFrames)
            obj.imgFolder = imgFolder;
            if nargin >= 2, obj.numInitFrames = numInitFrames; end
        end

        run(obj)
        runFrame(obj, frameList)
        runBatch(obj)
        plotOverview(obj)
        plotRayProfile(obj, phaseAngles_deg)
        plotEdgeAnalysis(obj)
        plotRayTimeSeries(obj, phaseAngles_deg)
    end

    % =====================================================================
    % 私有方法（函数体在同名 .m 文件中）
    % =====================================================================
    methods (Access = private)
        plotMultiFrame(obj)
        step1_detectReference(obj)
        step2_extractEdges(obj, frame)
        step3_fitCircles(obj)
        fileList = getFileList(obj)
        frame = readFrame(obj, fileList, k)
    end

    % =====================================================================
    % 私有静态回调（legend 交互，函数体在同名 .m 文件中）
    % =====================================================================
    methods (Static, Access = private)
        toggleRay(event, hLines)
        toggleSeries(event, hSeries)
    end
end
