%% 基于边缘提取与 8 点几何验证的完整图像序列测振脚本
% 修改点：由 VideoReader 改为 imageDatastore 或 dir 循环读取

%% 1. 设置路径与读取第一张图像
imageDir = 'F:\Thin-wall modal analysis_20260430\4-27\images\7000-1\camera\2026-04-27 140209\'; % 替换为你的 BMP 文件夹路径
filePattern = fullfile(imageDir, '*.bmp');
bmpFiles = dir(filePattern);

if isempty(bmpFiles)
    error('在指定路径下未找到 BMP 文件。');
end

% 按文件名排序（防止 1, 10, 2 这种乱序，通常用 natsortfiles 但这里用默认排序）
% 如果文件名包含数字索引，建议确保排序正确
[~, idx] = sort({bmpFiles.name});
bmpFiles = bmpFiles(idx);

% 读取第一帧作为基准
firstFramePath = fullfile(imageDir, bmpFiles(1).name);
frame = imread(firstFramePath);

fps = 7000; % 采样率
Roi_width = 8;

if size(frame, 3) == 3
    grayFrame = rgb2gray(frame);
else
    grayFrame = frame;
end

%% 2. Hough 变换查找圆心与半径 (保持不变)
[h, w] = size(grayFrame);
minR = round(min(h, w) * 0.35); 
maxR = round(min(h, w) * 0.55);

[centers, radii] = imfindcircles(grayFrame, [minR maxR], ...
    'ObjectPolarity', 'dark', 'Sensitivity', 0.98);

if isempty(centers)
    error('未检测到圆，请调整半径范围或灵敏度。');
end
center = centers(1, :); 
radius = radii(1);

%% 3. 生成 ROI Mask 并批量提取信号 (修改读取逻辑)
[X, Y] = meshgrid(1:w, 1:h);
distMap = sqrt((X - center(1)).^2 + (Y - center(2)).^2);
mask = (distMap >= radius - Roi_width) & (distMap <= radius + Roi_width);

numPixels = sum(mask(:));
numFrames = length(bmpFiles);
% 预分配矩阵
signalMat = zeros(numPixels, numFrames, 'uint8');

fprintf('开始处理 %d 张图像...\n', numFrames);
for i = 1:numFrames
    currPath = fullfile(imageDir, bmpFiles(i).name);
    currFrame = imread(currPath);
    
    if size(currFrame, 3) == 3
        currFrame = rgb2gray(currFrame);
    end
    
    % 提取 Mask 区域内的像素值
    signalMat(:, i) = currFrame(mask);
    
    if mod(i, 500) == 0
        fprintf('已处理: %d/%d\n', i, numFrames);
    end
end

% 封装基础数据
[roi_y, roi_x] = find(mask);
DataStruct = struct('signalMatrix', signalMat, 'pixelCoords', [roi_x, roi_y], ...
                    'center', center, 'radius', radius, 'Fs', fps);

%% 4-6. 空间重采样与几何验证 (逻辑与原代码一致)
numAngles = 8;
targetAngles = deg2rad(0 + (0:numAngles-1) * (360/numAngles));
offsets = -Roi_width:Roi_width;
selectedIndices = zeros(numAngles, length(offsets));

for i = 1:numAngles
    for j = 1:length(offsets)
        ideal_x = center(1) + (radius + offsets(j)) * cos(targetAngles(i));
        ideal_y = center(2) + (radius + offsets(j)) * sin(targetAngles(i));
        dists = (DataStruct.pixelCoords(:,1) - ideal_x).^2 + (DataStruct.pixelCoords(:,2) - ideal_y).^2;
        [~, minIdx] = min(dists);
        selectedIndices(i, j) = minIdx;
    end
end

% 提取物理边缘 (Canny)
img_edge = edge(grayFrame, 'Canny', [0.05, 0.2]); 
roi_edge_mask = img_edge .* mask;
[edge_y, edge_x] = find(roi_edge_mask);

view_offset = -1;
offset_idx = find(offsets == view_offset);
v_idx = selectedIndices(:, offset_idx);
v_x = DataStruct.pixelCoords(v_idx, 1);
v_y = DataStruct.pixelCoords(v_idx, 2);

% 可视化验证
figure('Name', '图像序列边缘验证', 'Color', 'w', 'Position', [200, 200, 1000, 600]);
imshow(grayFrame); hold on;
if ~isempty(edge_x)
    plot(edge_x, edge_y, 'g.', 'MarkerSize', 2, 'DisplayName', '物理边缘线 (Canny)');
end
plot(v_x, v_y, 'ro', 'MarkerSize', 10, 'LineWidth', 2, 'DisplayName', '8个待验证测点');
viscircles(center, radius + view_offset, 'EdgeColor', 'y', 'LineStyle', ':', 'LineWidth', 1);
legend; title(['边缘验证 (BMP序列) - 偏移: ' num2str(view_offset)]);

%% 7. 频谱分析
current_signals = double(DataStruct.signalMatrix(v_idx, :));
L = size(current_signals, 2);
f = DataStruct.Fs * (0:(L/2)) / L;
colors = jet(8);

figure('Name', '8点振动信号频谱', 'Color', 'w');
hold on; grid on;
h_spec = gobjects(8, 1);
for i = 1:8
    Y = fft(detrend(current_signals(i, :)));
    P2 = abs(Y / L);
    P1 = P2(1 : floor(L/2)+1);
    P1(2:end-1) = 2 * P1(2:end-1);
    angle_deg = round(rad2deg(targetAngles(i)));
    h_spec(i) = plot(f, P1, 'Color', colors(i,:), ...
        'DisplayName', sprintf('Point %d (%d deg)', i, angle_deg));
    h_spec(i).UserData = i;
end
title(['测点频谱 (总帧数: ' num2str(numFrames) ')']);
xlabel('Frequency (Hz)'); ylabel('Magnitude');
xlim([0, 3000]);
lgd = legend('Location', 'best', 'FontSize', 9, ...
    'TextColor', 'k', 'Color', [1 1 1], 'EdgeColor', [0.5 0.5 0.5]);
lgd.ItemHitFcn = @specToggle;

function specToggle(~, ev)
    if strcmp(ev.Peer.Visible, 'on')
        ev.Peer.Visible = 'off';
    else
        ev.Peer.Visible = 'on';
    end
end