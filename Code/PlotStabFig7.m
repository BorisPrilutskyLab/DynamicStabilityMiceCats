function yDataRange = PlotStabFig7(In)
% PlotStabFig7 (Paper1, 12/18/2026) - the stability plot (Fig7) of one range of a trial,
% the same for mice (GaitEvensTM_Mice7) and cats (readCatData18).
% Upper panel: CoP (black), CoM (red), xCoM (blue), lateral position of hind (black
% dashed) and fore (blue dashed) paws, horizontal lines of mean CoM (red), mean CoP
% minimum and maximum (green) and mean right and left fore paw position at touchdown
% (blue), marks on CoP at quad supports, the velocity. All lateral positions are
% in cm and are shifted by the lowest value of CoP, CoM and xCoM inside the time limits.
% Lower panel: stance of the four limbs. Legend to the right of the upper panel.
%
% In - structure:
%   t          time of each frame of the range, s (0 at the start of the plotted part)
%   tLimits    [start end] of the time axis, s
%   CoP, CoM, xCoM                 lateral position, cm, one value per frame
%   PawHL, PawFL, PawHR, PawFR     lateral position of each paw, cm, one value per frame
%   MeanCoM, MeanCoPmin, MeanCoPmax, MeanRFtd, MeanLFtd   horizontal lines, cm
%   QuadSupport [n x 2] first and last frame of each quad support (may be empty; in the
%              scripts these are the double supports of type 'fake')
%   StanceStart, StanceEnd   {1 x 4} times of stance start and end, s, limbs from the
%                            bottom row to the top row of the lower panel
%   LimbLabels {1 x 4} names of these limbs
%   Velocity   m/s
%   Title      text above the plot;  FigName - name of the figure window
%   yLimits    [min max] of the upper panel, cm;  yTickStep - cm;  xTickStep - s
%   FileName   full name of the PDF file ('' - do not save); the EPS file gets the same name
% yDataRange - [min max] of everything drawn in the upper panel inside tLimits, cm
%              (after the shift); a message is shown if it is outside yLimits.

% frames inside the time limits; vertical shift = the lowest value of CoP, CoM and xCoM there
t = In.t(:);
iIn = find(t > In.tLimits(1),1,'first'):find(t < In.tLimits(2),1,'last');
CoP = In.CoP(:); CoM = In.CoM(:); xCoM = In.xCoM(:);
Vert_offset = min([CoP(iIn);CoM(iIn);xCoM(iIn)]);
Paws = [In.PawHL(:),In.PawFL(:),In.PawHR(:),In.PawFR(:)];

% ---- upper panel: curves, mean lines, quad supports and paws
figure('Name',In.FigName)
ax7 = subplot(5,1,1:4);
hold on
hCoP = plot(t,CoP-Vert_offset,'k-','LineWidth',1);  % center of pressure
hCoM = plot(t,CoM-Vert_offset,'r-','LineWidth',1);  % center of mass
hxCoM = plot(t,xCoM-Vert_offset,'b-','LineWidth',1);% extrapolated center of mass
% horizontal lines: mean CoM, mean CoP minimum and maximum, mean position of the right and of the
% left fore paw at touchdown
hMeanCoM = yline(In.MeanCoM-Vert_offset,'r-','LineWidth',1);
hMeanCoP = yline(In.MeanCoPmin-Vert_offset,'g-','LineWidth',1);
yline(In.MeanCoPmax-Vert_offset,'g-','LineWidth',1)
hMeanPawTD = yline(In.MeanRFtd-Vert_offset,'b-','LineWidth',1);
yline(In.MeanLFtd-Vert_offset,'b-','LineWidth',1)
% quad supports: triangles on the CoP curve
hQuad = [];
for iDS = 1:size(In.QuadSupport,1)
    iFr = In.QuadSupport(iDS,1):In.QuadSupport(iDS,2);
    hQuad = plot(t(iFr),CoP(iFr)-Vert_offset,'Marker','v','MarkerFaceColor','r');
end
% lateral position of the paws: hind left, fore left, hind right, fore right
hHind = plot(t,Paws(:,1)-Vert_offset,'k--');
hFore = plot(t,Paws(:,2)-Vert_offset,'b--');
plot(t,Paws(:,3)-Vert_offset,'k--')
plot(t,Paws(:,4)-Vert_offset,'b--')
hold off
xlim(In.tLimits)
xticks(0:In.xTickStep:In.tLimits(2))
ylim(In.yLimits)
yticks(In.yLimits(1):In.yTickStep:In.yLimits(2))
ylabel('CoM, xCoM, CoP, cm')
% velocity label in the top left corner
text(0.02,0.97,['Velocity = ',num2str(In.Velocity,2),' m/s'],'Units','normalized','VerticalAlignment','top')
% legend: only what is drawn (the quad support entry only if there are quad supports)
hLeg = [hCoP,hCoM,hxCoM,hMeanCoM,hMeanCoP,hMeanPawTD,hHind,hFore];
sLeg = {'CoP','CoM','xCoM','mean CoM','mean CoP min, max','mean RF, LF y at touchdown','hind paws y','fore paws y'};
if ~isempty(hQuad)
    hLeg = [hLeg,hQuad]; sLeg = [sLeg,{'quad support'}];
end
legend(hLeg,sLeg,'Location','eastoutside','AutoUpdate','off','FontSize',8)
ax7.FontSize = 10;
ax7.Position = [0.13 0.2738 0.60 0.6512]; % fixed place, the legend is to the right of it


% ---- lower panel: a thick line for each stance of each limb
ax8 = subplot(5,1,5);
hold on
for iLimb = 1:numel(In.LimbLabels)
    sPC = In.StanceStart{iLimb}; ePC = In.StanceEnd{iLimb};
    for iPC = 1:length(sPC)
        plot([sPC(iPC),ePC(iPC)],[iLimb,iLimb],'k-','LineWidth',3)
    end
end
hold off
xlim(In.tLimits)
xticks(0:In.xTickStep:In.tLimits(2))
ylim([0,numel(In.LimbLabels)+1])
yticks(1:numel(In.LimbLabels))
yticklabels(In.LimbLabels)
ylabel('Stance')
xlabel('Time, s')
ax8.FontSize = 10;
ax8.Position = [0.13 0.11 0.60 0.1243];   % same left edge and width as the upper panel
% title above both panels
sgtitle(In.Title,'FontSize',12)


% ---- check that everything drawn is inside the y limits
Drawn = [CoP(iIn),CoM(iIn),xCoM(iIn),Paws(iIn,:)] - Vert_offset;
yDataRange = [min(Drawn(:)),max(Drawn(:))];
if yDataRange(1) < In.yLimits(1) || yDataRange(2) > In.yLimits(2)
    disp(['PlotStabFig7: ',In.Title,' - curves from ',num2str(yDataRange(1),3),' to ',num2str(yDataRange(2),3)...
        ,' cm are outside the y limits ',num2str(In.yLimits(1)),' to ',num2str(In.yLimits(2))])
end
% ---- save as PDF and EPS
if ~isempty(In.FileName)
    print(In.FileName,'-dpdf','-bestfit','-r0','-painters')
    print(strcat(In.FileName(1:end-3),'eps'),'-depsc')
end
end
