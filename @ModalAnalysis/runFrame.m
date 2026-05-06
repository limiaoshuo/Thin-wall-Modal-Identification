function runFrame(obj, frameList)
% 指定帧处理：复用已有参考圆，更新所有当前帧属性
%   标量输入: runFrame(k)     — 处理第 k 帧，更新当前帧属性
%   向量输入: runFrame(1:10)  — 循环处理，存多帧结果并出图
    if isempty(obj.ring) || obj.ring.referenceRadius == 0
        obj.step1_detectReference();
    end
    fileList = obj.getFileList();

    if isscalar(frameList)
        % ── 单帧：只更新当前帧属性 ──────────────────────────────────
        frame = obj.readFrame(fileList, frameList);
        obj.step2_extractEdges(frame);
        obj.step3_fitCircles();
    else
        % ── 多帧：循环处理，收集比较数据，最后出图 ──────────────────
        n = length(frameList);
        i_theta   = cell(n,1);  i_radius  = cell(n,1);
        i_gray    = cell(n,1);  i_gradRad = cell(n,1);
        o_theta   = cell(n,1);  o_radius  = cell(n,1);
        o_gray    = cell(n,1);  o_gradRad = cell(n,1);

        for i = 1:n
            frame = obj.readFrame(fileList, frameList(i));
            obj.step2_extractEdges(frame);
            obj.step3_fitCircles();

            si = obj.inner.SortIdx;
            so = obj.outer.SortIdx;
            i_theta{i}   = obj.inner.Theta(si);
            i_radius{i}  = obj.inner.Radius(si);
            i_gray{i}    = obj.inner.Gray(si);
            i_gradRad{i} = obj.inner.Grad.Gradial(si);
            o_theta{i}   = obj.outer.Theta(so);
            o_radius{i}  = obj.outer.Radius(so);
            o_gray{i}    = obj.outer.Gray(so);
            o_gradRad{i} = obj.outer.Grad.Gradial(so);
        end

        obj.mf_frameIndices = frameList(:);
        obj.mf_inner = struct('theta', {i_theta}, 'radius', {i_radius}, ...
                              'gray',  {i_gray},  'gradRad', {i_gradRad});
        obj.mf_outer = struct('theta', {o_theta}, 'radius', {o_radius}, ...
                              'gray',  {o_gray},  'gradRad', {o_gradRad});

        obj.plotMultiFrame();
    end
end
