%% 1. 边缘检测720点环境准备与参数设置
% --- 需手动修改的部分 ---
% imageDir = 'F:\4.27\5500-2\2026-04-27 125352'; 
imageDir = ' F:\Thin-wall modal analysis_20260430\4-27\images\5500-2\camera\2026-04-27 125352\';
fps = 6000;                
Roi_width = 10;            % 搜索范围，覆盖黑白交界即可
numSectors = 720;          % 提高到720个采样方向（0.5度一个点），确保覆盖所有像素
% -----------------------

fileList = dir(fullfile(imageDir, '*.bmp'));
filenames = {fileList.name};
[~, re_idx] = sort(cellfun(@(x) str2double(regexp(x, '\d+', 'match', 'once')), filenames));
filenames = filenames(re_idx);

firstFrame = imread(fullfile(imageDir, filenames{1})); 
if size(firstFrame, 3) == 3, grayFrame = rgb2gray(firstFrame); else, grayFrame = firstFrame; end

%% 2. 亚像素边缘精准定位 (基于梯度)
[h, w] = size(grayFrame);
[centers, radii] = imfindcircles(grayFrame, [round(min(h,w)*0.35) round(min(h,w)*0.55)], ...
    'ObjectPolarity', 'dark', 'Sensitivity', 0.98);
center = centers(1, :);
baseRadius = radii(1);

% 预生成极坐标采样网格
angles = linspace(0, 2*pi, numSectors + 1); angles(end) = [];
r_offsets = -Roi_width:0.5:Roi_width; % 以0.5像素为步长在边缘附近搜索

% 寻找每一度方向上的“最陡峭”边缘点
fprintf('正在精确定位黑白边界...');
edgeIndices = zeros(numSectors, 1);
for i = 1:numSectors
    % 采样射线上的亮度
    curr_r = baseRadius + r_offsets;
    qx = center(1) + curr_r .* cos(angles(i));
    qy = center(2) + curr_r .* sin(angles(i));
    
    % 插值提取亮度剖面
    profile = interp2(double(grayFrame), qx, qy, 'linear');
    
    % 计算梯度（一阶导数）最大值的位置，即为黑白条纹最精确的交界点
    [~, maxGradIdx] = max(abs(diff(profile)));
    
    % 记录该边缘点的坐标索引
    target_r = baseRadius + r_offsets(maxGradIdx);
    edge_x = round(center(1) + target_r * cos(angles(i)));
    edge_y = round(center(2) + target_r * sin(angles(i)));
    
    % 限制在图像范围内
    edge_x = max(1, min(w, edge_x));
    edge_y = max(1, min(h, edge_y));
    edgeIndices(i) = sub2ind([h, w], edge_y, edge_x);
end
fprintf('定位完成。\n');

%% 3. 批量提取边缘像素信号
numFrames = length(filenames);
edgeSignals = zeros(numSectors, numFrames, 'uint8');

fprintf('正在提取边缘像素振动信号...');
for fIdx = 1:numFrames
    currFrame = imread(fullfile(imageDir, filenames{fIdx}));
    if size(currFrame, 3) == 3, currFrame = rgb2gray(currFrame); end
    
    % 直接提取定位好的边缘像素点
    edgeSignals(:, fIdx) = currFrame(edgeIndices);
    
    if mod(fIdx, 1000) == 0, fprintf('进度: %d/%d\n', fIdx, numFrames); end
end

%% 4. 统计分析：对所有边缘像素取平均
% 计算所有边缘点的平均信号（这能极大地消除随机噪声，突出共性的固有频率）
globalAverageSignal = mean(double(edgeSignals), 1);
globalAverageSignal = detrend(globalAverageSignal); % 去除直流分量和趋势

% FFT分析
L = numFrames;
f = fps * (0:(floor(L/2))) / L;
Y = fft(globalAverageSignal);
P2 = abs(Y / L);
P1 = P2(1:floor(L/2)+1);
P1(2:end-1) = 2 * P1(2:end-1);

%% 5. 可视化
figure('Color', 'w', 'Position', [100, 100, 1000, 700]);

% --- 子图1：边缘定位验证 ---
subplot(2,2,1);
imshow(grayFrame); hold on;
[ey, ex] = ind2sub([h, w], edgeIndices);
plot(ex, ey, 'r.', 'MarkerSize', 2);
title('提取的黑白条纹边缘像素点');

% --- 子图2：时域平均信号 ---
subplot(2,2,2);
t = (0:numFrames-1)/fps;
plot(t, globalAverageSignal, 'Color', [0 0.447 0.741]);
title('全边缘像素平均振动信号 (时域)');
xlabel('Time (s)'); ylabel('Normalized Intensity');
grid on;

% --- 子图3：全场频谱图 (寻找固有频率) ---
subplot(2,1,2);
plot(f, P1, 'LineWidth', 1.5, 'Color', 'r');
title('全边缘像素平均频谱 (频域)');
xlabel('Frequency (Hz)'); ylabel('Magnitude');
grid on;
% 自动标注最高峰
[maxAmp, maxIdx] = max(P1(f > 5)); % 避开低频噪声
hold on;
plot(f(f > 5 & P1 == maxAmp), maxAmp, 'bo');
text(f(f > 5 & P1 == maxAmp), maxAmp, ['  ' num2str(f(f > 5 & P1 == maxAmp), '%.2f') ' Hz']);

% 如果你想看高阶频率，可以手动设置 xlim
% xlim([0, 1000]);