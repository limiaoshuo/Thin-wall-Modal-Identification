function frame = readFrame(obj, fileList, k)
% 辅助：读取第 k 帧并转为 double 灰度
    frame = imread(fullfile(obj.imgFolder, fileList{k}));
    if size(frame, 3) == 3, frame = rgb2gray(frame); end
    frame = double(frame);
end
