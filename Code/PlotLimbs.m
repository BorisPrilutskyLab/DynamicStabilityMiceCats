    if doPlotLimbPC

        LimbColors = cell(1,length(LimbsHP2));
        LimbColors{ismember(Limbs,'HL')} = 'g';
        LimbColors{ismember(Limbs,'FR')} = 'm';
        LimbColors{ismember(Limbs,'FL')} = 'c';
        LimbColors{ismember(Limbs,'HR')} = 'k';

        for iLimb = 1:length(Limbs)
            Limb = Limbs{iLimb};
            Fig_title = strcat(Mouse,'.',Condition,'.',Limb,'.Block-',num2str(iBlock),'.SuBlock-',num2str(iSuBlock));
            figure("Name",Fig_title)
            yyaxis right % plot pow x -coordinate in treadmill system
            plot(MxDU_TreadMill(:,contains(UnderNamesx,Limb)),LimbColors{ismember(Limbs,Limb)},'LineWidth',2)
            hold on
            if strcmp(Limb,'HR')
                if exist("MxD_TreadMill","var") ==1
                    plot(MxD_TreadMill,'b--','Marker','none') % Saggital RHx Filtered in treadmill system
                end
            end
            ylabel('xPow,cm')
            yyaxis left
            if strcmp(Limb,'HR')
                if exist("VMxD_TreadMill","var") ==1
                plot(VMxD_TreadMill,'b--','Marker','none')% velocity ofSaggital RHx Filtered at Treadmill system
                ylabel('velocity')
                plot(Limb_X+20,'r') %Limb_X = MxP-MxD;
                for iPC = 1:length(PCstarts) % pow on/off based on saggital data
                    line([PCstarts(iPC),PCends(iPC)],[20,20],'color','k','LineWidth',2,'Marker','none','LineStyle','-')%horizontal
                    line([PCstarts(iPC),PCstarts(iPC)],[12,50],'color','k','Marker','none','LineStyle','-')%vertical start of PC
                    line([PCends(iPC),PCends(iPC)],[12,50],'color','g','Marker','none','LineStyle','-')%vertical end of PC
                end
                end
            end


            plot(VMxDU_TreadMill(:,contains(UnderNamesx,Limb)),LimbColors{ismember(Limbs,Limb)},'LineStyle','-','Marker','none')%,'LineWidth',2
            if isempty(ExCycles{iLimb})
                indx = 1:length(CyclesStart{iLimb,1});
                indEx = [];
            else
                indx = find(~ismember(1:length(CyclesStart{iLimb,1}),ExCycles{iLimb})); % cycles with a paw contact
                indEx = ExCycles{iLimb};
            end
            eCycles = CyclesEnd{iLimb,1}(indx);
            sPC = CyclesPC{iLimb,1}(indx);

            for iPC = 1:nCycs(iLimb)
                line([sPC(iPC),eCycles(iPC)],[30,30],'color','k','LineWidth',2,'Marker','none','LineStyle','-')
            end
            if ~isempty(indEx)
                for iPC = 1:length(indEx)
                    line([CyclesStart{iLimb,1}(indEx(iPC)),CyclesEnd{iLimb,1}(indEx(iPC))],[42,42],'color','r','LineWidth',4)
                end
            end

            plot(dataPlatform,'m','Marker','none')
            hold off
            title(Fig_title)
            xlim([xMinFrame2Plot,xMaxFrame2Plot])
            if doSavePlot
                print(PDFileNames{iLimb},'-dpdf','-bestfit','-r0','-painters')
            end
        end

    end %doPlotLimbPC
