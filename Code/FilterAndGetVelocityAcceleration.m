function [CSaggitalFiltData,CVSaggitalFiltData,CASaggitalFiltData] = ...
    FilterAndGetVelocityAcceleration(ChanData,T2Vars,UsedChanNames,...
    FCutOff,No,Fs,NonEmptyStarts,NonEmptyEnds,FilterExtraMethod)


UsedChanData = ChanData(:,ismember(T2Vars,UsedChanNames));

%creating filter
hFilt = fdesign.lowpass('N,F3dB',No,FCutOff,Fs);
Butter_Filt = design(hFilt,'butter');

CSaggitalFiltData = cell(1,length(NonEmptyStarts));
CVSaggitalFiltData = cell(1,length(NonEmptyStarts));
CASaggitalFiltData = cell(1,length(NonEmptyStarts));
for iBlock = 1:length(NonEmptyStarts)

    range = NonEmptyStarts(iBlock):NonEmptyEnds(iBlock);
    L =length(range);
    Filtered_Data = zeros(length(UsedChanNames),L);
    VFiltered_Data = zeros(length(UsedChanNames),L);
    AFiltered_Data = zeros(length(UsedChanNames),L);
    
    for iChan=1:length(UsedChanNames)

        data = UsedChanData(range,iChan);
        L =  length(data);

        %adding extra point to prevent distortion on ends
        switch FilterExtraMethod
            case 'mirror'
                data3 = [data(L:-1:1);data;data(L:-1:1)];
            case 'endpoints'
                data3 = [repmat(data(1),L,1);data;repmat(data(L),L,1)];
            case 'shiftWithTrend'
                data3 = [data - data(L) + data(1) ;data;data - data(1) + data(L)];
        end
        %filtering forward
        DsigForwardFilt = filter(Butter_Filt,data3);

        %filtering backward
        Filtered_Data3(3*L:-1:1) = filter(Butter_Filt,DsigForwardFilt(3*L:-1:1));
        
        %removing extra points
        Filtered_Data(iChan,:) = Filtered_Data3(L+1:2*L);
        
        %velocity and acceleration
        VFiltered_Data(iChan,:) = DerivativeBP( Filtered_Data(iChan,:),Fs,L);
        AFiltered_Data(iChan,:) = DerivativeBP( VFiltered_Data(iChan,:),Fs,L);

        %fill out cell arrays
        CSaggitalFiltData{iBlock} = Filtered_Data;
        CVSaggitalFiltData{iBlock} = VFiltered_Data;
        CASaggitalFiltData{iBlock} = AFiltered_Data;
    end
end
