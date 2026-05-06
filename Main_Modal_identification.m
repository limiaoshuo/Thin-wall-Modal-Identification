% =========================================================================
% Main_Modal_identification.m
% =========================================================================


Filepath = 'F:\Thin-wall modal analysis_20260430\4-26\images\6000-1\camera\2026-04-26 195020\';
ma = ModalAnalysis(Filepath);

% ── 初始化：建参考圆，处理第 1 帧 ────────────────────────────────────
ma.run();

% ── 单帧可视化 ────────────────────────────────────────────────────────
close all;
phaseAngles_deg = 30;
ma.plotRayProfile(phaseAngles_deg);

ma.plotOverview();

% ── 多帧差异分析（前 10 帧）──────────────────────────────────────────
ma.min_pixels = 400;
ma.runFrame(1:1:10);
ma.plotEdgeAnalysis();

% ── 单像素时序与频谱检查 ──────────────────────────────────────────────
% 每条射线一张图（上：时域，下：频谱），图例可点击切换同一像素的曲线
phaseAngles_deg = 30;
ma.plotRayTimeSeries(phaseAngles_deg);

% ── 全帧时域提取（以第 1 帧 mask 为位置参考）─────────────────────────
ma.runFrame(1);   % 恢复第 1 帧属性（参考圆不重建）
ma.runBatch();

%% ── 保存数据（不依赖 ModalAnalysis 类）─────────────────────────────────
saveMAData(ma, 'F:\Thin-wall modal analysis_20260430\ma_data.mat');

%%
