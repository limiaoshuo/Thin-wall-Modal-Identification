function fileList = getFileList(obj)
% 辅助：返回 imgFolder 下所有 .bmp 文件名列表（升序）
    fileList = sort({dir(fullfile(obj.imgFolder, '*.bmp')).name});
end
