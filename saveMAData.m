function saveMAData(ma, savePath)
% saveMAData  将 ModalAnalysis 对象提取为普通结构体并保存 .mat
%
%   saveMAData(ma, savePath)
%
%   ma       : ModalAnalysis 对象（已完成 run() 和 runBatch()）
%   savePath : 保存路径，如 'F:\...\ma_data.mat'
%
%   保存内容：
%     · ma 全部属性（plain struct，不依赖 ModalAnalysis 类）
%     · frames10    — 前 10 帧原始全图（uint8，cell 数组）
%     · fileNames   — 全部文件名（按名称升序）
%     · fileDateNum — 全部文件的系统修改时间（MATLAB datenum）
%     · fileTimeSec — 相对第 1 帧的时间 [s]（由 datenum 差值换算）

s = struct();

% ── 配置参数 ──────────────────────────────────────────────────────────────
s.imgFolder     = ma.imgFolder;
s.numInitFrames = ma.numInitFrames;
s.min_pixels    = ma.min_pixels;
s.Fs            = ma.Fs;

% ── 方框与圆环结构体 ──────────────────────────────────────────────────────
s.box  = ma.box;    % struct: xMin xMax yMin yMax Img
s.ring = ma.ring;   % struct: referenceCenter referenceRadius
                    %         innerRadius outerRadius centerLocal Img

% ── 图像图层 ──────────────────────────────────────────────────────────────
s.fullFrame  = ma.fullFrame;
s.ringGrad   = ma.ringGrad;    % struct: Gx Gy Gmag Gdir Gradial
s.finalEdges = ma.finalEdges;
s.cleanEdges = ma.cleanEdges;

% ── 内/外/双圆边缘结构体 ──────────────────────────────────────────────────
s.inner = ma.inner;   % struct: circleCenter circleRadius Mask Row Col
                      %         Theta Radius Dev Gray SortIdx Grad
s.outer = ma.outer;   % struct: 同 inner
s.dual  = ma.dual;    % struct: Mask Row Col Theta Gray SortIdx Grad

% ── 批量时域结果 ──────────────────────────────────────────────────────────
s.batch_theta  = ma.batch_theta;
s.batch_radius = ma.batch_radius;
s.batch_in_out = ma.batch_in_out;
s.batch_grayTS = ma.batch_grayTS;

% ── 多帧比较结果 ──────────────────────────────────────────────────────────
s.mf_frameIndices = ma.mf_frameIndices;
s.mf_inner = ma.mf_inner;   % struct: theta radius gray gradRad（各为 cell(n,1)）
s.mf_outer = ma.mf_outer;   % struct: 同 mf_inner

% ── 文件列表与时间戳 ──────────────────────────────────────────────────────
d = dir(fullfile(ma.imgFolder, '*.bmp'));
d = d(~[d.isdir]);
[~, nameOrder] = sort({d.name});
d = d(nameOrder);

s.fileNames   = {d.name}';
s.fileDateNum = [d.datenum]';
s.fileTimeSec = (s.fileDateNum - s.fileDateNum(1)) * 86400;

% ── 前 10 帧原始全图（uint8）─────────────────────────────────────────────
nSave    = min(10, length(d));
frames10 = cell(nSave, 1);
for k = 1:nSave
    img = imread(fullfile(ma.imgFolder, d(k).name));
    if size(img, 3) == 3, img = rgb2gray(img); end
    frames10{k} = img;
end
s.frames10 = frames10;

% ── 保存 ─────────────────────────────────────────────────────────────────
save(savePath, '-struct', 's', '-v7.3');
fprintf('已保存：%s\n  字段数：%d　前 %d 帧全图　%d 帧时间戳\n', ...
    savePath, numel(fieldnames(s)), nSave, length(s.fileDateNum));
end
