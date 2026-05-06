function run(obj)
% 单帧完整流水线（第 1 帧建参考圆）
    obj.step1_detectReference();
    frame = obj.readFrame(obj.getFileList(), 1);
    obj.step2_extractEdges(frame);
    obj.step3_fitCircles();
end
