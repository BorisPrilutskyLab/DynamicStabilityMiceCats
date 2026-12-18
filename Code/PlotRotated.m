    if doPlotRotated %doSavePLotRotated
        % rotated CoM, xCom, CoP
        EstHeight = 2; %cm
        sFrame3 = find(CoP~=0,1);
        eFrame3 =find(CoP~=0,1,'last');
        range3 = sFrame3:eFrame3;
        L3 = length(range3);
        %
        iFrame3 = 300;

        figure(iBlock*100+6)
        hold on

        x = CoMX_TreadMill(range3);
        y = CoMY(range3);
        z = zeros(L3,1);
        plot3(x,y,z,'r-') % CoM - center of mass
        % projection of CoM
        x = [CoMX_TreadMill(sFrame3+iFrame3),CoMX_TreadMill(sFrame3+iFrame3)];
        y = [CoMY(sFrame3+iFrame3),CoMY(sFrame3+iFrame3)];
        z =[0,EstHeight];

        plot3(x,y,z,'ro-')

        x = xCoMX_TreadMill(range3);
        y = xCoMY(range3);
        z = zeros(L3,1);
        plot3(x,y,z,'k--') % CoM - center of mass
        % projection of CoM
        x = [xCoMX_TreadMill(sFrame3+iFrame3),xCoMX_TreadMill(sFrame3+iFrame3)];
        y = [xCoMY(sFrame3+iFrame3),xCoMY(sFrame3+iFrame3)];
        z =[0,EstHeight];

        plot3(x,y,z,'ko--')

        x = xCoMX_TreadMill(range3);
        y = CoP(range3);
        z = zeros(L3,1);
        plot3(x,y,z,'k-') % CoM - center of mass

        xlim([35,60])
        xticks(35:5:60)

        ylim([3.8,7])
        yticks(4:1:8)

        zlim([0,2])
        zticks(0:1:2)

        xlabel('x(t), cm')
        ylabel('y(t), cm')
        zlabel('z(t), cm')
        axis equal
        hold off
        title('Black - CoP, Red - CoM, Black dashed - xCoM')

        if doSavePLotRotated
            PDFileName = 'M1Int_b4_CoP3D_3';
            print(PDFileName,'-dpdf','-bestfit','-r0','-painters')
        end
    end %doPlotRotated
