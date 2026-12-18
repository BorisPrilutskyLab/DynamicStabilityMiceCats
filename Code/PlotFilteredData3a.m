function PlotFilteredData3a(T2,T2Vars,ChanData,CSaggitalFiltData,...
    UsedChanNames,SetupNames,NonEmptyStarts,NonEmptyEnds,...
    RawLineWidth,FiltLineWidth,nBlock,xName,description)
if ~isempty(nBlock)
    t = T2.Time;
    UsedChanData = ChanData(:,ismember(T2Vars,UsedChanNames));
    if ~iscell(CSaggitalFiltData) % corrected data
        UsedChanDataCorrected = CSaggitalFiltData(:,ismember(T2Vars,UsedChanNames));
    end

    if nBlock==0
        xBLock = 1:length(NonEmptyStarts);
    else
        xBLock = nBlock:nBlock;
    end

    for iBlock = xBLock
        range = NonEmptyStarts(iBlock):NonEmptyEnds(iBlock);
        L = length(range);
        h = figure('Name', strcat(description(1:20),...
            ', trial-',num2str(iBlock)));
        set(h,'WindowStyle','docked')

        if strcmp(xName,'time')
            x = t(range);
            xlimits = [t(NonEmptyStarts(iBlock)), t(NonEmptyEnds(iBlock))];
        else
            x =1:L;
            xlimits = [1, L];
        end

        for iChan=1:length(UsedChanNames)

            data = UsedChanData(range,iChan);
            if iscell(CSaggitalFiltData)
                Filtered_Data = CSaggitalFiltData{iBlock}(iChan,:);
            else
                Filtered_Data = UsedChanDataCorrected(range,iChan);
            end

            subplot((length(SetupNames)+length(UsedChanNames))/2,2,iChan)

            plot(x,data,'LineWidth',RawLineWidth)
            if ~isempty(FiltLineWidth)
                hold on
                plot(x,Filtered_Data,'LineWidth',FiltLineWidth)
                hold off
            end
            ylabel(UsedChanNames{iChan}(4:end-4))% removing first 'x28' and '_cm_' at the end
            xlim(xlimits)
        end
        for iChan=1:length(SetupNames)
            data = ChanData(range,ismember(T2Vars,SetupNames(iChan)));

            subplot((length(SetupNames)+length(UsedChanNames))/2,2,iChan+length(UsedChanNames))

            plot(x,data,'LineWidth',RawLineWidth)
            ylabel(SetupNames{iChan}(3:end))% removing first 'x3'
            xlim(xlimits)
        end
        sgtitle(strcat(description,'.trial number-',num2str(iBlock)))
    end
end