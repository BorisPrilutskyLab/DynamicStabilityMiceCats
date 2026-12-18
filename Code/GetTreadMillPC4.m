function [PCstarts,PCends,PCstartsE,PCendsE] = GetTreadMillPC4(MxDU1,MinPeakProminence,MaxDeviation,~)
% the 4th input (the limb name) is not used; it is kept so the call stays the same
% calculates PC based on peaks of Treadmill Horizontal coordinate
% usage:
%[CPC{iVar,1},CPC{iVar,2}] = GetTreadMillPC(MxDU(:,iVar+1),MinPeakProminence);

% stance start
[~,MxPeaksLoc] = findpeaks(MxDU1,'MinPeakProminence',MinPeakProminence);


%stance end
[~,negMxPeaksLoc] = findpeaks(-MxDU1,'MinPeakProminence',MinPeakProminence);


% full stances (start and stop present)
PCstarts = MxPeaksLoc;% PCStarts
PCends = nan(size(PCstarts));
for iStance = 1:length(PCstarts)
    PCstart = PCstarts(iStance);
    PCend = negMxPeaksLoc(find(negMxPeaksLoc>PCstart,1,"first"));
    if ~isempty(PCend)
        PCends(iStance) = PCend;
    end
end
% check for stance without end
StanceNotEndID = find(isnan(PCends));
if ~isempty(StanceNotEndID)
    PCstarts(StanceNotEndID) = []; % remove partial stance from full stances list
    PCends(StanceNotEndID) = [];
end

%check for short stances
PCdurations = PCends - PCstarts;
mPCdurations = mean(PCdurations);
PCdurationsDev = (mPCdurations - PCdurations)/mPCdurations;

PCstarts(PCdurationsDev>MaxDeviation) = [];
PCends(PCdurationsDev>MaxDeviation) = [];


%extended stances (maybe only part of stance present)
PCstartsE = PCstarts;
PCendsE = PCends;

%check for stances without start
if negMxPeaksLoc(1)<MxPeaksLoc(1)
    StanceNotStartID = 1;
else 
    StanceNotStartID = [];
end

if ~isempty(StanceNotStartID)
    PCstartsE = [1;PCstartsE];
    PCendsE = [negMxPeaksLoc(1);PCendsE];
end

