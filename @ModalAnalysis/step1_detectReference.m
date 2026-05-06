function step1_detectReference(obj)
% Step 1: 多帧均值建参考圆；确定方框边界与局部圆心
%         box / ring 结构体仅依赖参考圆，所有帧共享，不重复建立
    fileList = obj.getFileList();

    frame0  = obj.readFrame(fileList, 1);
    [h, w]  = size(frame0);

    initCenters = zeros(obj.numInitFrames, 2);
    initRadii   = zeros(obj.numInitFrames, 1);

    for k = 1:obj.numInitFrames
        frame = obj.readFrame(fileList, k);
        [centers, radii] = imfindcircles(frame, ...
            [round(min(h,w)*0.35), round(min(h,w)*0.55)], ...
            'ObjectPolarity', 'dark', 'Sensitivity', 0.98);
        initCenters(k,:) = centers(1,:);
        initRadii(k)     = radii(1);
    end

    % ── ring 结构体（圆环参数）───────────────────────────────────────
    r = struct();
    r.referenceCenter = mean(initCenters, 1);
    r.referenceRadius = mean(initRadii);
    r.innerRadius     = r.referenceRadius - 10;
    r.outerRadius     = r.referenceRadius + 10;
    r.centerLocal     = [];   % 依赖 box，下方填入
    r.Img             = [];   % 由 step2 填入
    obj.ring = r;

    % ── box 结构体（方框边界，由参考圆一次性确定）────────────────────
    b = struct();
    b.xMin = max(1, floor(obj.ring.referenceCenter(1) - obj.ring.outerRadius));
    b.xMax = min(w, ceil( obj.ring.referenceCenter(1) + obj.ring.outerRadius));
    b.yMin = max(1, floor(obj.ring.referenceCenter(2) - obj.ring.outerRadius));
    b.yMax = min(h, ceil( obj.ring.referenceCenter(2) + obj.ring.outerRadius));
    b.Img  = [];   % 由 step2 填入
    obj.box = b;

    % ── ring.centerLocal（依赖 box 边界）─────────────────────────────
    obj.ring.centerLocal = [obj.ring.referenceCenter(1) - obj.box.xMin + 1, ...
                            obj.ring.referenceCenter(2) - obj.box.yMin + 1];
end
