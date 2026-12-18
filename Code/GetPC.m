function [Limb_X,PCstarts,PCends,valsMin,valsMax,PCstarts0,PCends0] = GetPC(MxP,MxD,MinPeakProm,MinSwingFrames)
Limb_X = MxP-MxD;

[valsMax, PCends] = findpeaks(Limb_X,'MinPeakProminence',MinPeakProm);
[valsMin, PCstarts] = findpeaks(-Limb_X,'MinPeakProminence',MinPeakProm);

PCstarts0 =PCstarts;% before correction
PCends0 = PCends;

if ~isempty(PCstarts)&&~isempty(PCends)
    if PCstarts(1)>PCends(1) % trial started during stance
        PCstarts = [1;PCstarts];
    end

    if length(PCstarts)>length(PCends) % stance lasted to the end of trial
        PCends = [PCends;length(Limb_X)];
    end

    % removing short swing, caused by noise
    SwingLengths = PCstarts(2:end)-PCends(1:end-1);
    for iSw = 1:length(SwingLengths)
        if SwingLengths(iSw) <MinSwingFrames
            PCstarts(iSw+1) = [];
            PCends(iSw) = [];
        end
    end
end
end