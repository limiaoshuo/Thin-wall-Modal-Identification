function toggleRay(event, hLines)
% legend 点击回调：切换整行（同一 ray 的所有子图曲线）的可见性
    idx = event.Peer.UserData;
    for k = 1:size(hLines, 2)
        h = hLines(idx, k);
        if strcmp(h.Visible, 'on'), h.Visible = 'off';
        else,                       h.Visible = 'on';
        end
    end
end
