function toggleSeries(event, hSeries)
% legend 点击回调：切换整行（同一系列的所有子图曲线）的可见性
    idx = event.Peer.UserData;
    for k = 1:size(hSeries, 2)
        h = hSeries(idx, k);
        if strcmp(h.Visible, 'on'), h.Visible = 'off';
        else,                       h.Visible = 'on';
        end
    end
end
