    if doCheckGRFEstimate
        % check GRF estimation
        figure(iBlock*100+5), plot(CleanSidePOff(:,range2)','LineWidth',1)
        hold on
        plot(GRF','LineWidth',5)

        for iLimb = 1:length(Limbs)

            sPC = CPC{iLimb,1}-range2(1);%CPC - Pow contact based on speed of 'x' for range1
            ePC = CPC{iLimb,2}-range2(1);%could be negative
            for iPC = 1:length(sPC)
                plot([sPC(iPC),ePC(iPC)],[iLimb*.1,iLimb*.1],'LineWidth',3)
            end
            text(-50,iLimb*.1,Limbs{iLimb})
        end
        if PlatformRange >.4
            plot(.5*PlatformN,'m-')
        end

        hold off
        ylim([0,1.1])
        xlim([1,xMaxGRFFrame])
        title(strcat('Block=',num2str(iBlock),' from-',num2str(range2(1)),' to-',num2str(range2(end))))
    end %doCheckGRFEstimate
