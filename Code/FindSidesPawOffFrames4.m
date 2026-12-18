function [SidePOffStrict,SidePOff,CleanSidePOff,DPhaseInfo] = FindSidesPawOffFrames4(Limbs,Sides,...
    L,GRFTolerance,LimbsOnGroundFrames, Fs,mStanceDuration)
SidePOffStrict = zeros(length(Sides),L);
SidePOff = zeros(length(Sides),L);
CleanSidePOff = zeros(length(Sides),L);

DPhaseInfo = cell(2,5);

for iSide = 1:length(Sides)
    %find when both limb on one side on the ground
    %then assuming that when duration of this is too short
    %(<GRFTolerance*mStanceDuration) probably this side is off the ground
    %=> all weight on other side
    % NoneStanceFrames - when non of both leg form this side on the ground
    % NoneStanceFramesWithTolerance - when both lig on the ground but very
    % short time <GRFTolerance*mStanceDuration


    %LimbsOnGroundFrames = 0 if leg at swing
    LimbsOnGroundFramesSide =  LimbsOnGroundFrames(contains(Limbs,Sides(iSide)),:);
    LimbsOnGroundFramesSideSum = sum(LimbsOnGroundFramesSide,1);
    PhaseEndsID = find(diff(LimbsOnGroundFramesSideSum)~=0);
    LimbsIDs = unique(LimbsOnGroundFramesSide);
    LimbsIDs = LimbsIDs(LimbsIDs~=0);
    SwitchStanceFrames = [];
    for iPh =1:length(PhaseEndsID)
        if ismember(LimbsOnGroundFramesSideSum(PhaseEndsID(iPh)),LimbsIDs)&&...
                ismember(LimbsOnGroundFramesSideSum(PhaseEndsID(iPh)+1),LimbsIDs)
            disp(num2str(PhaseEndsID(iPh)))
            SwitchStanceFrames = [SwitchStanceFrames,PhaseEndsID(iPh)];
        end
    end
    NoneStanceFrames = find(~any(LimbsOnGroundFramesSide));
    if isempty(NoneStanceFrames)
        NoneStanceEnds = [];
        NoneStanceStarts = [];
        NoneStanceFramesWithTolerance = SwitchStanceFrames;
    else
        NoneStanceEndsID =  find(diff(NoneStanceFrames)>1);
        NoneStanceEnds = [NoneStanceFrames(NoneStanceEndsID),NoneStanceFrames(end)];
        NoneStanceStarts = NoneStanceFrames([1,NoneStanceEndsID+1]);

        NoneStanceFramesWithTolerance = [NoneStanceFrames,SwitchStanceFrames];
    end
    BothStanceFrames = find(all(LimbsOnGroundFramesSide));

    % v3 - added SwitchStanceFrames to BothStanceFrames
    BothStanceFrames = sort([BothStanceFrames,SwitchStanceFrames]);
    % v3 addition end

    BothStanceEndsID =  find(diff(BothStanceFrames)>1);
    BothStanceEnds = [BothStanceFrames(BothStanceEndsID),BothStanceFrames(end)];
    BothStanceStarts = BothStanceFrames([1,BothStanceEndsID+1]);

    BothStanceDurations = (BothStanceEnds - BothStanceStarts)/Fs;%sec

    SmallBothStancesID = [];
    for iSt =1:length(BothStanceDurations)
        if BothStanceDurations(iSt)<GRFTolerance*mStanceDuration
            NoneStanceFramesWithTolerance = [NoneStanceFramesWithTolerance,BothStanceStarts(iSt):BothStanceEnds(iSt)];
            SmallBothStancesID = [SmallBothStancesID,iSt];
        end
    end
    SidePOff(iSide,NoneStanceFramesWithTolerance) = 1;
    SidePOffStrict(iSide,NoneStanceFrames) = 1;

    SmallBothStanceDurations = BothStanceDurations(SmallBothStancesID);%/mStanceDuration;
    SmallBothStanceStarts = BothStanceStarts(SmallBothStancesID);
    SmallBothStanceEnds = BothStanceEnds(SmallBothStancesID);

    %opposite side double support; 3-i converts 1->2, 2->1
    DPhaseInfo{3-iSide,1} = NoneStanceStarts;
    DPhaseInfo{3-iSide,2} = NoneStanceEnds;
    DPhaseInfo{3-iSide,3} = SmallBothStanceStarts;
    DPhaseInfo{3-iSide,4} = SmallBothStanceEnds;
    DPhaseInfo{3-iSide,5} = SmallBothStanceDurations; %sec
end

%v4 check if fake double support (DS) intersect with real DS on other side
for iSide = 1:length(Sides)
    FakeDS_Starts = DPhaseInfo{iSide,3};
    FakeDS_Ends = DPhaseInfo{iSide,4};
    FakeDS_Durations = DPhaseInfo{iSide,5};

    OtherSideRealDS_Starts = DPhaseInfo{3-iSide,1};
    OtherSideRealDS_Ends = DPhaseInfo{3-iSide,2};

    for iFakeDS = length(FakeDS_Starts):-1:1
        RemoveFakeDS_id = [];
        for iRealDS_OtherSide = 1:length(OtherSideRealDS_Starts)

            D1 = abs(FakeDS_Starts(iFakeDS)-OtherSideRealDS_Starts(iRealDS_OtherSide))...
                /(Fs*mStanceDuration);
            D2 = abs(FakeDS_Starts(iFakeDS)-OtherSideRealDS_Ends(iRealDS_OtherSide))...
                /(Fs*mStanceDuration);
            D3 = abs(FakeDS_Ends(iFakeDS)-OtherSideRealDS_Starts(iRealDS_OtherSide))...
                /(Fs*mStanceDuration);
            D4 = abs(FakeDS_Ends(iFakeDS)-OtherSideRealDS_Ends(iRealDS_OtherSide))...
                /(Fs*mStanceDuration);


            if D1<GRFTolerance||D2<GRFTolerance||D3<GRFTolerance||D4<GRFTolerance ||...
                  OtherSideRealDS_Starts(iRealDS_OtherSide)<=FakeDS_Starts(iFakeDS)&&...
                    FakeDS_Starts(iFakeDS)<=OtherSideRealDS_Ends(iRealDS_OtherSide)||...
                    OtherSideRealDS_Starts(iRealDS_OtherSide)<=FakeDS_Ends(iFakeDS)&&...
                    FakeDS_Ends(iFakeDS)<=OtherSideRealDS_Ends(iRealDS_OtherSide)  
                RemoveFakeDS_id = iFakeDS;
            end

        end
        FakeDS_Starts(RemoveFakeDS_id) = [];
        FakeDS_Ends(RemoveFakeDS_id) = [];
        FakeDS_Durations(RemoveFakeDS_id) = [];

    end
    DPhaseInfo{iSide,6} = FakeDS_Starts;
    DPhaseInfo{iSide,7} = FakeDS_Ends;
    DPhaseInfo{iSide,8} = FakeDS_Durations;

    NoneStanceFramesWithToleranceClean = [];

    RealDS_Starts =  DPhaseInfo{iSide,1};
    RealDS_Ends =  DPhaseInfo{iSide,2};

    for iRealDS_OtherSide = 1:length(RealDS_Starts)
        NoneStanceFramesWithToleranceClean = [NoneStanceFramesWithToleranceClean,...
            RealDS_Starts(iRealDS_OtherSide):RealDS_Ends(iRealDS_OtherSide)];
    end
    for iFakeDS = 1:length(FakeDS_Starts)
        NoneStanceFramesWithToleranceClean = [NoneStanceFramesWithToleranceClean,...
            FakeDS_Starts(iFakeDS):FakeDS_Ends(iFakeDS)];
    end

    CleanSidePOff(3-iSide,NoneStanceFramesWithToleranceClean) = 1;
end
