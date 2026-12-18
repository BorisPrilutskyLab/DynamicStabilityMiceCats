function LimbsOnGroundFrames = GetLimbsOnGroundFrames(CPC, L)
% GetLimbsOnGroundFrames (Paper1, 12/18/2026) - which limbs are on the ground in each frame of a
% trial. The same loop was in GaitEvensTM_Mice7 and readCatData18.
%   CPC  {limb, 1} paw contact frames and {limb, 2} lift-off frames of each limb in the trial
%   L    number of frames of the trial
%   LimbsOnGroundFrames  [number of limbs x L]: row of a limb = its number during its stance
%        (from a paw contact to the next lift-off, or to the end of the trial), 0 in swing
LimbsOnGroundFrames = zeros(size(CPC,1),L);

for iLimb = 1:size(CPC,1)
    % paw contact and lift-off frames of the limb
    LimbPC = CPC{iLimb,1};
    LimbPO = CPC{iLimb,2};
    for iPC = 1:length(LimbPC)
        % each stance: from the paw contact to the first lift-off after it;
        % if there is none, the stance lasts to the end of the trial
        PC = LimbPC(iPC);
        PO = LimbPO(find(LimbPO>PC,1));
        if isempty(PO)
            PO = L;
        end
        StanceRange = PC:PO;
        LimbsOnGroundFrames(iLimb,StanceRange) = iLimb;
    end
end
end
