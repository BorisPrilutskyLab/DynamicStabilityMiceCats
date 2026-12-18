function [mStanceDuration, CyclesStart, CyclesEnd, CyclesPC, ExCycles, nCycs] = GetLimbCycles(CPC, L, Fs, LimbNames, Label)
% GetLimbCycles (Paper1, 12/18/2026) - cycles of each limb in a trial and the mean stance
% duration. It replaces the part of GaitEvensTM_Mice7 and readCatData18 that both had after
% the paw contacts were found; the result is the same.
% A cycle of a limb is from one lift-off to the next; the stance of the cycle is from the paw
% contact inside the cycle to the lift-off that ends it.
%   CPC        {limb, 1} paw contact frames and {limb, 2} lift-off frames in the trial
%              (a contact at frame 1 or a lift-off at frame L marks a stance that is cut by
%              the start or the end of the trial; they are not used)
%   L          number of frames of the trial;  Fs - sampling frequency, Hz
%   LimbNames  names of the limbs and Label - text that names the trial, for the messages
%   mStanceDuration  mean over the limbs of the mean stance duration of a limb, s
%   CyclesStart, CyclesEnd  {limb} first and last frame of each cycle (lift-off frames)
%   CyclesPC   {limb} paw contact frame of each cycle; NaN if the cycle has no paw contact.
%              If a cycle has more than one, the first is taken. A message is shown in both cases.
%   ExCycles   {limb} numbers of the cycles without a paw contact
%   nCycs      number of cycles with a paw contact, for each limb
% Cycles without a paw contact are left out of the stance duration. (Before, the mouse
% script removed them from the cycle ends but not from the paw contacts, so the two lists
% had different lengths and the subtraction failed; the cat script kept them and got NaN.
% Neither happens with the data of this paper.)

% ---- output lists: one cell (or one value) for each limb
nLimbs = size(CPC,1);
CyclesStart = cell(nLimbs,1); CyclesEnd = cell(nLimbs,1); CyclesPC = cell(nLimbs,1);
ExCycles = cell(nLimbs,1); nCycs = zeros(nLimbs,1);
mStanceLimb = nan(nLimbs,1);

for iLimb = 1:nLimbs
    % lift-offs and paw contacts of the limb, without a lift-off at the last frame and a paw contact
    % at the first frame (they only mark a stance cut by the end or the start of the trial)
    StanceEnds = CPC{iLimb,2}; StanceEnds = StanceEnds(StanceEnds~=L);         % lift-offs
    StanceStarts = CPC{iLimb,1}; StanceStarts = StanceStarts(StanceStarts~=1); % paw contacts
    % cycles: from each lift-off to the next one
    CyclesStart{iLimb} = StanceEnds(1:end-1);
    CyclesEnd{iLimb} = StanceEnds(2:end);
    NCycles = length(CyclesStart{iLimb});
    pcCycles = nan(NCycles,1);
    for iCycle = 1:NCycles
        % all paw contacts inside the cycle
        pcCycle = StanceStarts(CyclesStart{iLimb}(iCycle)<StanceStarts & CyclesEnd{iLimb}(iCycle)>StanceStarts);
        if length(pcCycle)>1
            disp(['More than one paw contact at ',Label,', Limb - ',LimbNames{iLimb},', Cycle - ',num2str(iCycle),'; the first is taken'])
            pcCycle = pcCycle(1);
        end
        if ~isempty(pcCycle)
            pcCycles(iCycle) = pcCycle;
        else
            disp(['No paw contact at ',Label,', Limb - ',LimbNames{iLimb},', Cycle - ',num2str(iCycle)])
        end
    end
    % cycles without a paw contact are listed and left out; stance duration of the others:
    % from the paw contact to the lift-off that ends the cycle
    CyclesPC{iLimb} = pcCycles;
    ExCycles{iLimb} = find(isnan(pcCycles));
    WithPC = ~isnan(pcCycles);
    nCycs(iLimb) = sum(WithPC);
    StancesDuration = (CyclesEnd{iLimb}(WithPC)-pcCycles(WithPC))/Fs; % s
    mStanceLimb(iLimb) = mean(StancesDuration);
end
% mean over the limbs of the mean stance duration of a limb
mStanceDuration = mean(mStanceLimb); % s
end
