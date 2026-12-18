function PlotFilteredData4b(T2,ChanData,CSaggitalFiltData,...
    UsedChanNames,SetupNames,NonEmptyStarts,NonEmptyEnds,...
    LineWidths,nBlock,xName,description,Fs,nVSD)
if ~isempty(nBlock)
    t = T2.Time;
    T2Vars = T2.Properties.VariableNames;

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
        
        %velocity and acceleration
        V_Data = nan(length(UsedChanNames),L);
       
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
             %velocity and acceleration           
            V_Data(iChan,:) = abs(DerivativeBP( data,Fs,L));

            Vm = mean(V_Data(iChan,:));
            Vsd = std(V_Data(iChan,:));

            if iscell(CSaggitalFiltData)
                Filtered_Data = CSaggitalFiltData{iBlock}(iChan,:);
            else
                Filtered_Data = UsedChanDataCorrected(range,iChan);
            end

            subplot((length(SetupNames)+length(UsedChanNames))/2,2,iChan)
            yyaxis left
            plot(x,data,'k','LineWidth',LineWidths(1))
            if ~isempty(LineWidths(2))
                hold on
                plot(x,Filtered_Data,'b','LineWidth',LineWidths(2))
                if ~isempty(LineWidths(3))
                    yyaxis right
                    plot(x,V_Data(iChan,:),'r','LineWidth',LineWidths(3))
                    yline(Vm+nVSD*Vsd,'Color','r')
                   
                end

                hold off
            end
            ylabel(UsedChanNames{iChan}(4:end))% removing first 'x28' and '_cm_' at the end
            xlim(xlimits)
        end
        for iChan=1:length(SetupNames)
            data = ChanData(range,ismember(T2Vars,SetupNames(iChan)));

            subplot((length(SetupNames)+length(UsedChanNames))/2,2,iChan+length(UsedChanNames))

            plot(x,data,'LineWidth',LineWidths(1))
            ylabel(SetupNames{iChan}(3:end))% removing first 'x3'
            xlim(xlimits)
        end
        sgtitle(strcat(description,'.trial number-',num2str(iBlock)))
    end
end