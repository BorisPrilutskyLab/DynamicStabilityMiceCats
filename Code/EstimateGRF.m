function   GRF = EstimateGRF(L2,Sides,SidePOff,range2,CatWeight)
GRF = zeros(2,L2);%R,L
for iSide = 1:length(Sides)
    Side = Sides(iSide);

    sLimbPOff = find(diff(SidePOff(iSide,range2))>0);
    eLimbPOff = find(diff(SidePOff(iSide,range2))<0);

    if ~isempty(sLimbPOff)&&~isempty(eLimbPOff)
        % end(1) without start(1)
        if sLimbPOff(1)>eLimbPOff(1)
            sLimbPOff = [1,sLimbPOff];
        end

        %start(end) without end
        if length(sLimbPOff) >length(eLimbPOff)
            eLimbPOff = [eLimbPOff,L2];
        end

        %opposite side
        sLimbPOff2 = find(diff(SidePOff(~ismember(Sides,Side),range2))>0);
        eLimbPOff2 = find(diff(SidePOff(~ismember(Sides,Side),range2))<0);

        if ~isempty(sLimbPOff2)&&~isempty(eLimbPOff2)
            % end(1) without start(1)
            if sLimbPOff2(1)>eLimbPOff2(1)
                sLimbPOff2=[1,sLimbPOff2];
            end
            %start(end) without end
            if length(sLimbPOff2) >length(eLimbPOff2)
                eLimbPOff2 = [eLimbPOff2,L2];
            end

            for iPC =1:length(sLimbPOff2)
                for iFrame = sLimbPOff2(iPC):eLimbPOff2(iPC)
                    GRF(iSide,iFrame) = CatWeight;
                end
            end
            for iPC =1:length(eLimbPOff)
                bFrame = eLimbPOff(iPC);
                eFrame = sLimbPOff2(find(sLimbPOff2>bFrame,1));
                if ~isempty(eFrame)
                    k = CatWeight/(eFrame-bFrame);
                    for iFrame = bFrame:eFrame
                        GRF(iSide,iFrame) = k*(iFrame-bFrame);
                    end
                end
            end
            for iPC =1:length(eLimbPOff2)
                bFrame = eLimbPOff2(iPC);
                eFrame = sLimbPOff(find(sLimbPOff>bFrame,1));
                if ~isempty(eFrame)
                    k = -CatWeight/(eFrame-bFrame);
                    for iFrame = bFrame:eFrame
                        GRF(iSide,iFrame) =  CatWeight+k*(iFrame-bFrame);
                    end
                end
            end
        end
    end
end
