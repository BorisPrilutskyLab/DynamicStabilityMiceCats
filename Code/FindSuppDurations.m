function [SuppStarts,SuppEnds,SuppDurations] = FindSuppDurations(AllLimbsOnGroundFrames10,Supp,Fs)
%find all support phases during trial, regardless of cycles

% all frames numbers during support
SuppFrames = find(AllLimbsOnGroundFrames10==Supp);

%find gaps in frames numbers during support
SuppEndsID =  find(diff(SuppFrames)>1);

% end of support happens when there is gap
SuppEnds = SuppFrames(SuppEndsID);

%next support starts after previous end of support except first
SuppStarts = SuppFrames([1,SuppEndsID+1]);

% may happen if end of trial still during support
if length(SuppEnds)<length(SuppStarts)
    SuppEnds = [SuppEnds,SuppFrames(end)];
end

% make sure output is columns not strings
if size(SuppStarts,1)<size(SuppStarts,2)
    SuppStarts = SuppStarts';
end
if size(SuppEnds,1)<size(SuppEnds,2)
    SuppEnds = SuppEnds';
end

SuppDurations = (SuppEnds - SuppStarts)/Fs;%sec
