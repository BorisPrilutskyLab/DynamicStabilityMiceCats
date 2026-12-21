%% GaitEvensTM_Mice7 - dynamic stability of wild-type mice walking on a treadmill at 0.1 m/s
% Step 1 of 3:  GaitEvensTM_Mice7 -> readCatData18 -> UniteToward2Sides3wCats
%
% INPUT, in ..\Data\Input\Mice\ (reduced files made by MakeReducedMouseInput from the full recordings):
%   CommonData.mat          sCommon: list of mice, dates, body mass (g), segment names and lengths (cm)
%   Data<Mouse>D<Date>.mat  sMouseDate: the used trials of one mouse, 500 frames/s, positions in cm:
%                           side view ('Saggital') - crest, hip, knee, ankle, MTP and toe of the right
%                                                    hindlimb; x - fore-aft, y - vertical
%                           view from below ('Under') - CoM marker and the four paws;
%                                                    x - fore-aft, y - lateral
% OUTPUT, in ..\Data\Output\ :
%   TDynStab_WT-TM_v1_0.1.txt  stability table: one row for each cycle of the right forelimb (RF),
%                              only the cycles with non-negative margin of stability
%   T_RH_WT-TM_v1_0.1.txt      right hindlimb (RH) table: one row for each RH cycle (cycle and stance
%                              time, leg length and angle, joint angles)
%   WT-TM_v1_0.1.mat           the same two tables (T3, T_RHJ) and the stick-figure table TRHVert
%   and in ..\Figures\Mice\ :  Fig7_*.pdf and .eps - CoP, CoM and xCoM with the stances of the four
%                              limbs, one plot for each range
%
% WHAT IT DOES, for each mouse, each used trial ('Block') and each range of the trial ('SubBlock'):
%   1. paw contacts and lift-offs of each limb, from the fore-aft paw position seen from below
%   2. frames where one side has no limb on the ground -> estimated force under the right and left side
%   3. lateral CoP from these forces and the paw positions; CoM from the marker;
%      extrapolated CoM: xCoM = CoM + vCoM/sqrt(g/l), l - mean right-hindlimb length in stance
%   4. for each RH cycle - joint angles and stick figures (function GetRHCycleRows)
%   5. for each RF cycle - ranges of CoP, CoM and xCoM, step length and width, double supports, margin
%      of stability, force and impulse to fall: one row of the stability table (function GetRFCycleRows)
%   6. the Fig7 plot of the range (function PlotStabFig7)
% After the loops the normalized columns are added (function FinishStabTable) and the tables are saved.
%
% Names: P - proximal (hip), D - distal (MTP); HR, HL, FR, FL - hind/fore right/left limb in the data,
% written RH, LH, RF, LF in the tables and plots; PC - paw contact; DU - data seen from below ('Under').

clear variables
close all

%% Settings
% version number in the names of the output files
OutFileVersion = 1;
% sides of the body, and the side-view markers of the right hindlimb from proximal to distal
Sides = {'R','L'};
SaggitalVars = {'Cr','Hip','Kn','Ank','MTP','Toe'};%,'FLt' -not used
MaxKneeAngle_deg =   165;% Max possible theoretical angle
% joints whose angles go to the hindlimb table: hip, knee, ankle, MTP, and 'Kn.Orig' - the knee
% angle as first calculated (the original value saved by GetJointAngles2)
JointNames = SaggitalVars(2:end-1);
JointNames = [JointNames,{'Kn.Orig'}];
% Paper1 (12/18/2026): this copy is only for WT mice on the treadmill at 0.1 m/s, platform
% not moving ('WT-TM'). Removed: the other data sets (Egr3-KO, FirstDataSet, pre-post EMG,
% walkway), the other speeds and platform conditions, GetCTrialsCondSpeed.
DataSet = 'WT-TM';

Speed = 0.1; % m/s, treadmill speed (the only one in this script)
% what to run: numbers of mice, trials and ranges; empty = all of them
uMouse = []; % 5;%    %all if empty []
uTrial = []; %16;% 9;%      %all if empty []
uSuBlock = [];%[];%  %all if empty []
PlotBlockID = uTrial;%[];%xBlock; %trial to plot input data; [] -dont plot, 0 - plot all
% which input data are plotted when PlotBlockID is set (raw, filtered and corrected signals of a trial):
%   'Saggital' - markers of the right hindlimb, side view (crest, hip, knee, ankle, MTP, toe)
%   'Under'    - CoM and the four paws, view from below
PlotDataType = 'Saggital';%'Under';%

% what to save
doSavePlot = true;%false;%
doSaveTable = true;%false;% 
doSaveExtraInData = false;%true;% save modified data like range,Cycles

% constants
nVSD = 2; % how many SD used to find outliers based on velocity
g = 9.81;
L_sp =101; %number of frame for one cicle of normalized time
Fs =500;
dt = 1./Fs;
TreadMillVCorrection = 0.03;
xMaxGRFFrame = 800; % plot for cheching GRF, find range2

% For finding paw off of both legs on one side, procentage of stance duration
GRFTolerance = .11;
TreshDoubleSupportRelativeDuration = .011; % for F to overturn, relative to mStance

% gait events
MinSwingFrames = 3; % removing short swing, caused by noise


% which figures to draw
doPlotLimbPC = false;%true;% plot 4 figures with paw x, vx, PCs; in 'PlotLimbs'
doCheckGRFEstimate = false;% true;%  plot GRF estimate based on Stance phases in 'CheckGRFEstimate2'
doPlotFigs78 =  true;%false;% main figures (Fig7), drawn by the function 'PlotStabFig7'

doPlotRotated = false; %true;%3d plot of CoM/xCom with projection on ground; one time need for figure similar to cat
doSavePLotRotated = false;
% paw contacts of each limb from the view from below (function GetTreadMillPC4): minimal prominence
% of the peaks of the paw x position, and the largest allowed deviation
MinPeakProm4TreadMillPC = .3;
MaxDeviation = .65;%.75;% was .5


% paw contacts of the right hindlimb from the side view (function GetPC): minimal prominence of the
% peaks of (hip x - MTP x)
MinPeakProm = .5;

%% Folders
% Paper1 (12/18/2026): all folders are found from the place of this script (...\Paper1\Code\),
% so no drive letter or Dropbox path is used: the Paper1 folder can be moved or copied anywhere
codeFolder = fileparts(mfilename('fullpath'));
if isempty(codeFolder) % e.g. when a part of the script is run from the editor
    codeFolder = fileparts(which('GaitEvensTM_Mice7'));
end
if isempty(codeFolder), error('GaitEvensTM_Mice7: the folder of the script is not found; add Paper1\Code to the MATLAB path'), end
paper1Folder = strcat(fileparts(codeFolder),filesep); % ...\Paper1\
% Paper1 (12/18/2026): input data are read from Paper1\Data\Input\, tables and
% are written to Paper1\Data\Output\, plots to Paper1\Figures\Mice\
workFolder = strcat(paper1Folder,'Data\Input\');
outFolder = strcat(paper1Folder,'Data\Output\');
if ~exist(workFolder,'dir')
    error(['Input folder not found: ',workFolder])
end
% Paper1 (12/18/2026): the column names of the three tables come from the shared function StabTableColumns

%% Empty output tables
[TVars,TRHJVars,TRHVars] = StabTableColumns({'Condition','Mouse','Date','Block','SubBlock'});
T = cell2table(cell(0,length(TVars)),'VariableNames',TVars);          % stability table, RF cycles
T_RHJ = cell2table(cell(0,length(TRHJVars)),'VariableNames',TRHJVars);  % right hindlimb, joint angles
TRHVert = cell2table(cell(0,length(TRHVars)),'VariableNames',TRHVars);  % right hindlimb, stick figures


%% Trials and ranges used
Condition = 'Wild';
path =  strcat(workFolder,'Mice\'); % reduced files, made by MakeReducedMouseInput
% Paper1: Fig7 plots are saved to Paper1\Figures\Mice\ (the plots of 'PlotLimbs', if on, to its subfolder Limbs_<speed>)
pathFigures = strcat(paper1Folder,'Figures\Mice\');

% trials used for each mouse M1-M5: treadmill 0.1 m/s, platform not moving
% (trial 1 of M3 is bad: it has no range in WTTreadMouseSelect3 and gives the message 'no data')
UsedBlocksMouse = {[1,2],1,[1,2],[1,2],1};
% ranges of frames of each of these trials used for the analysis (parts with steady walking
% and alternating double supports, selected by hand): TrialRanges{mouse}{trial} = {range1,range2,...}
% (were in the files WTTreadMouseSelect1 - WTTreadMouseSelect5)
TrialRanges = cell(1,5);
TrialRanges{1} = {{250:2600,2750:3600}, {200:1800,1900:3750}}; % M1, trials 1 and 2
TrialRanges{2} = {{250:3650}};                                 % M2, trial 1
TrialRanges{3} = {[], {600:1300,1400:2000}};                   % M3, trial 2 (trial 1 is bad: no range)
TrialRanges{4} = {{350:2750}, {250:2350}};                     % M4, trials 1 and 2
TrialRanges{5} = {{1270:1660,1660:2700,2800:3350}};            % M5, trial 1

% Paper1: folders for tables and plots
if ~exist(outFolder,'dir'), mkdir(outFolder); end
if doSavePlot % Fig7 plots go directly to pathFigures, the plots of 'PlotLimbs' to its subfolder Limbs_<speed>
    if ~exist(pathFigures,'dir'), mkdir(pathFigures); end
    if doPlotLimbPC && ~exist(strcat(pathFigures,'Limbs_',num2str(Speed)),'dir')
        mkdir(strcat(pathFigures,'Limbs_',num2str(Speed)));
    end
end

%% Data common to all mice
load(strcat(path,'CommonData'))

Mouses = sCommon.Mouses;
Segments = sCommon.SegmentsNames;


if isempty(uMouse)
    xMouse = 1:length(Mouses);
else
    xMouse = uMouse;
end


%% Loop over mice
for MouseID = xMouse%1:length(sCommon.Mouses)
    % ---- body mass, weight and leg length of the mouse (leg length = thigh + shank + paw + toe)
    Mouse = Mouses{MouseID};
    Mass_kg = sCommon.(Mouse).Mass_g*0.001;% convert mass g->kg
    SubjWeight =  Mass_kg*g;
    SegmentsLengths = sCommon.(Mouse).SegmentsLengths;%cm

    SegmentsNames = sCommon.SegmentsNames;
    Segments4LegLength = {'Thigh','Shank','Paw','Toe'};
    LegLength_mm = 10*sum(SegmentsLengths(ismember(SegmentsNames,Segments4LegLength))); % cm-> mm

    % ---- data of the mouse: its used trials are in one file
    iDate = 1; % there is one date for each mouse
    Date = sCommon.Dates{MouseID,iDate};

    filenameMouseDate = strcat(path,'Data',Mouse,'D',Date);
    load(filenameMouseDate)
    % time of each frame, names of the raw channels, names of the channels seen from below (all, x only,
    % y only) and from the side
    t = sMouseDate.T2.Time;
    T2Vars = sMouseDate.T2.Properties.VariableNames;
    UnderNames = sMouseDate.UnderNames;
    UnderNamesx = UnderNames(contains(UnderNames,'x'));
    UnderNamesy = UnderNames(contains(UnderNames,'y'));
    SaggitalNames = sMouseDate.SaggitalNames;

    % input data to plot (if PlotBlockID is set): channel names, filtered data, corrected and filtered data
    switch PlotDataType
        case 'Saggital'
            UsedChanNames  = SaggitalNames;
            CFiltData1 = sMouseDate.CSaggitalFiltData;
            CFiltData2 = sMouseDate.CSaggitalFiltDataC;
        case 'Under'
            UsedChanNames  = UnderNames;
            CFiltData1 = sMouseDate.CUnderFiltData;
            CFiltData2 = sMouseDate.CUnderFiltDataC;
        otherwise
            error(['PlotDataType must be ''Saggital'' or ''Under'', not ''',PlotDataType,''''])
    end

    % line widths and x axis of these plots
    RawLineWidth = 3;
    FiltLineWidth = 2;

    LineWidths = [3,2,1];

    xName = 'frame';%'time';

    % ---- plots of the input data of the trial PlotBlockID; nothing is drawn when PlotBlockID is empty
    % filtered data of the trial
    description = strcat('newPLot.Mice = ',Mouse,'.Date = ',Date);
    PlotFilteredData4b(sMouseDate.T2,sMouseDate.RawData,CFiltData1,UsedChanNames,...
        sMouseDate.SetupNames,sMouseDate.NonEmptyStarts,sMouseDate.NonEmptyEnds,LineWidths,...
        PlotBlockID,xName,description,Fs,nVSD);
    % raw data against the filtered, the corrected, and the corrected and filtered data
    description = strcat('filtered uncorrected with raw data.Mice = ',Mouse,'.Date = ',Date);
    PlotFilteredData3a(sMouseDate.T2,T2Vars,sMouseDate.RawData,CFiltData1,UsedChanNames,...
        sMouseDate.SetupNames,sMouseDate.NonEmptyStarts,sMouseDate.NonEmptyEnds,RawLineWidth,...
        FiltLineWidth,PlotBlockID,xName,description);

    description = strcat('corrected but not filtered with raw data.Mice = ',Mouse,'.Date = ',Date);
    PlotFilteredData3a(sMouseDate.T2,T2Vars,sMouseDate.RawData,sMouseDate.RawDataCorrectedRErr,UsedChanNames,sMouseDate.SetupNames,...
        sMouseDate.NonEmptyStarts,sMouseDate.NonEmptyEnds,RawLineWidth,FiltLineWidth,...
        PlotBlockID,xName,description);

    description = strcat('corrected and filtered with raw data.Mice = ',Mouse,'.Date = ',Date);
    PlotFilteredData3a(sMouseDate.T2,T2Vars,sMouseDate.RawData,CFiltData2,UsedChanNames,sMouseDate.SetupNames,...
        sMouseDate.NonEmptyStarts,sMouseDate.NonEmptyEnds,RawLineWidth,FiltLineWidth,PlotBlockID,xName,description);

    % ---- names of the limbs (HR, HL, FR, FL), cut out of the names of the paw x channels, in the order
    % of the data columns
    Limbs = UnderNamesx(2:end);
    for iL = 1:length(Limbs)
        Limbs{iL} = Limbs{iL}(4:end-6);
    end

    % order of the limbs in the stance panel of Fig7, from the bottom up, and their labels there (RF, RH,
    % LF, LH); map1(iLimb) = row of limb iLimb in that panel
    LimbsHP = {'FR','HR','FL','HL'};
    LimbsHP2 = reverse(LimbsHP);%{'RF','RH','LF','LH'};

    map1 = zeros(1,4);

    for iLimb = 1:length(Limbs)
        map1(iLimb) = find(ismember(LimbsHP,Limbs(iLimb)));
    end

    % ---- trials of this mouse
    if isempty(uTrial)
            UsedBlocks = UsedBlocksMouse{MouseID};
    else
        UsedBlocks = uTrial;
    end

    %% Loop over trials ('Block')
    for iBlock = UsedBlocks
        % frames of the trial in the raw data, and their number
        range1 = sMouseDate.NonEmptyStarts(iBlock):sMouseDate.NonEmptyEnds(iBlock);
        L = length(range1);
        % set 'ranges2' for subBLocks, and 'platforms' - strings for subblock figures
        % (the ranges are in TrialRanges, set at the top with UsedBlocksMouse)
        ranges2 = []; platforms = [];
        if iDate==1 && iBlock <= numel(TrialRanges{MouseID}) && ~isempty(TrialRanges{MouseID}{iBlock})
            ranges2 = TrialRanges{MouseID}{iBlock};
            platforms = repmat({'Platform not moving'},1,length(ranges2));
        end

        if isempty(ranges2)
            disp(strcat(' no data for Date - ', Date,'Block - ',num2str(iBlock)))
        else

            % ---- side view of the trial: rows - frames, columns - SaggitalNames, cm
            % hip (P - proximal) and MTP (D - distal): x - fore-aft, y - vertical
            TrialSaggitalData = sMouseDate.CSaggitalFiltDataC{iBlock}';

            MxP_Sag = TrialSaggitalData(:,contains(sMouseDate.SaggitalNames,'Hipx'));
            MxD_Sag = TrialSaggitalData(:,contains(sMouseDate.SaggitalNames,'MTPx'));

            MyP_Sag = TrialSaggitalData(:,contains(sMouseDate.SaggitalNames,'Hipy'));
            MyD_Sag = TrialSaggitalData(:,contains(sMouseDate.SaggitalNames,'MTPy'));

            % joint angles of the right hindlimb for all frames of the trial, deg
            RHJointAngles = GetJointAngles2(TrialSaggitalData,... % Paper1: the same function as for cats (was GetJointAngles)
                sMouseDate.SaggitalNames,SaggitalVars,Segments,...
                SegmentsLengths,MaxKneeAngle_deg,'deg');

            % table of the x and z (vertical) position of each side-view marker for all frames of the trial,
            % used for the stick figures
            TVert = table();
            for iVert = 1:length(SaggitalVars)
                SaggitalVar = SaggitalVars{iVert};
                VarNameX = strcat(SaggitalVar,'_X');
                VarX = TrialSaggitalData(:,contains(sMouseDate.SaggitalNames,SaggitalVar)...
                    &contains(sMouseDate.SaggitalNames,'x'));
                TVert = addvars(TVert,VarX,'NewVariableNames',VarNameX);
                VarNameZ = strcat(SaggitalVar,'_Z');
                VarZ = TrialSaggitalData(:,contains(sMouseDate.SaggitalNames,SaggitalVar)...
                    &contains(sMouseDate.SaggitalNames,'y'));
                TVert = addvars(TVert,VarZ,'NewVariableNames',VarNameZ);
            end

            % paw contacts and lift-offs of the right hindlimb from the side view; here they only show
            % whether the trial has a full cycle (and are drawn by 'PlotLimbs')
            [Limb_X,PCstarts,PCends] = ...
                GetPC(MxP_Sag,MxD_Sag,MinPeakProm,MinSwingFrames);

            if isempty(PCstarts)||isempty(PCends)
                disp('very short trial, couldn"t select RH one full cycle' )
            else

                % ---- view from below of the trial: rows - frames, columns - UnderNames
                % position, cm
                TrialUnderData = sMouseDate.CUnderFiltDataC{iBlock}';

                % velocity, cm/s
                TrialUnderDataVel = sMouseDate.CVUnderFiltDataC{iBlock}';

                % split data for x and y coordinates
                % names of 'x' UnderNamesx = {'CoMx','HRx','HLx','FRx','FLx'};
                MxDU =  TrialUnderData(:,contains(sMouseDate.UnderNames,UnderNamesx));
                VMxDU =  TrialUnderDataVel(:,contains(sMouseDate.UnderNames,UnderNamesx));

                % name of 'y' UnderNamesy = {'CoMy','HRy','HLy','FRy','FLy'};
                MyDU =  TrialUnderData(:,contains(sMouseDate.UnderNames,UnderNamesy));
                VMyDU =  TrialUnderDataVel(:,contains(sMouseDate.UnderNames,UnderNamesy));

                % ---- speed of the treadmill belt, m/s
                % Velocity - mean of the recorded belt speed in the trial (goes to the table)
                TreadmillV = sMouseDate.RawData(range1,contains(T2Vars,'Trdml'));% local

                mTreadmillV = mean(TreadmillV);%0.25;% local
                sdTreadmillV = std(TreadmillV);% local

                Velocity = mTreadmillV;% m/sec, going to table
                NVelocitySD = 0; % local

                % ActualTreadMillV - speed of the belt measured from the paws: the mean backward speed of each paw
                % in the frames where it moves back faster than Velocity (the paw is carried by the belt), averaged
                % over the four paws (goes to the table and is used below)
                VelocityTreshold = Velocity + NVelocitySD*sdTreadmillV;%NVelocitySD =0 % local

                mTreadmillVLimbs = nan(1,length(Limbs));%local
                for iVar = 1:length(UnderNamesx)-1 %exclude -'CoMx'
                    % find pow's velocity when it less then recorded mean velocity + NVelocitySD*SD
                    % VMxDU convert from cm/sec to m/sec
                    ActualTreadMillVLimb = VMxDU(VMxDU(:,iVar+1)/100<- VelocityTreshold,iVar+1)/100;
                    mTreadmillVLimbs(iVar) = mean(ActualTreadMillVLimb);
                end
                ActualTreadMillV = - mean(mTreadmillVLimbs);% m/sec, going to table

                % distance travelled by the belt at each frame, cm
                usedVTreadMill = ActualTreadMillV;
                dx = linspace(0,L-1,L)'*usedVTreadMill*100*dt;% m/s -> cm/s

                % Convert all 'x' to treadmill system of coordinates
                % so paw coordinates looks like original walkway
                % data (step-like), used for some stat variables.
                MxDU_TreadMill = MxDU;% position, pre-allocate for speed
                VMxDU_TreadMill = MxDU;% velocity, pre-allocate for speed
                for iVar = 1:length(UnderNamesx)
                    MxDU_TreadMill(:,iVar) = MxDU(:,iVar) + dx;
                    VMxDU_TreadMill(:,iVar) = DerivativeBP( MxDU_TreadMill(:,iVar),Fs,L);
                end

                % ---- gait events of the trial
                % CPC{limb,1} - paw contact frames, CPC{limb,2} - lift-off frames of each limb, including the stances
                % cut by the start or the end of the trial
                CPC = cell(length(UnderNamesx)-1,2);% extended with not full stances
                for iVar = 1:length(UnderNamesx)-1 %exclude -'CoMx'
                    [~,~,CPC{iVar,1},CPC{iVar,2}] = ...
                        GetTreadMillPC4(MxDU(:,iVar+1),MinPeakProm4TreadMillPC,MaxDeviation,UnderNamesx(iVar+1));
                end

                % cycles of each limb (lift-off to lift-off), the paw contact of each cycle and the mean stance
                % duration of the trial: shared function GetLimbCycles. The cycle lists are used only by 'PlotLimbs'
                [mStanceDuration,CyclesStart,CyclesEnd,CyclesPC,ExCycles,nCycs] = GetLimbCycles(CPC,L,Fs,Limbs,['Mouse-',Mouse,', Date-',Date]);

                % LimbsOnGroundFrames(limb,frame) = number of the limb while it is in stance, 0 in swing
                LimbsOnGroundFrames = GetLimbsOnGroundFrames(CPC,L); % Paper1: shared function (row of a limb = its number in stance, 0 in swing)



                % frames where both limbs of one side are off the ground (function FindSidesPawOffFrames4):
                %   SidePOffStrict - exactly these frames
                %   SidePOff - also allows a paw contact on that side that lasts no more than
                %              GRFTolerance*mStanceDuration
                %   CleanSidePOff - the version used here for the force estimate
                %   DPhaseInfo - the double support phases of each side
                [~,~,CleanSidePOff,DPhaseInfo] = FindSidesPawOffFrames4(Limbs,...
                    Sides,L,GRFTolerance,LimbsOnGroundFrames, Fs,mStanceDuration);

                % recorded position of the platform (it does not move in the trials of this script)
                dataPlatform = sMouseDate.RawData(range1,contains(T2Vars,'Platform'));

                % ---- ranges of the trial ('SubBlock'); the RH contacts and lift-offs of each range are kept
                NSubLocks = length(ranges2);
                ePC2_RHs = cell(1,NSubLocks);
                sPC2_RHs = cell(1,NSubLocks);

                if isempty(uSuBlock)
                    xSuBlock = 1:NSubLocks;
                else
                    xSuBlock = uSuBlock;
                end

                %% Loop over ranges of the trial ('SubBlock')
                for iSuBlock = xSuBlock%:xSuBlock%NSubLocks

                    % a range is a part of the trial with steady walking and alternating double supports,
                    % selected by hand (TrialRanges)

                    % frames of the range in the trial, their number and times; 'platform' - text for the file names
                    range2 = ranges2{iSuBlock};
                    platform = platforms{iSuBlock};

                    L2 = length(range2);
                    t2 = t(sMouseDate.NonEmptyStarts(iBlock)+range2);

                    % platform position in the range

                    if isempty(dataPlatform)
                        Platform = [];
                        PlatformRange = [];
                    else
                        Platform = dataPlatform(range2);
                        PlatformN = Platform/max(Platform);
                        PlatformRange = max(Platform)- min(Platform);
                    end
                    % estimated vertical force under the right (row 1) and the left (row 2) side in the range, N:
                    % the whole body weight on a side while the other side is off the ground (function EstimateGRF)
                    GRF = EstimateGRF(L2,Sides,CleanSidePOff,range2,SubjWeight);


                    % scripts run by name; they use the variables of this script
                    plotNames % using 'pathFigures'
                    PlotLimbs % plot step-like x-paw, with selected full stances, if doPlotLimbPC = true
                    CheckGRFEstimate2% plot estimated GRF and double support phases


                    % ---- right hindlimb (RH) cycles of the range, for the joint angles and stick figures
                    % frames are counted from the start of the range
                    % lift-offs (end of stance)
                    ePC2_RH = CPC{ismember(Limbs,'HR'),2}-range2(1)+1;
                    ePC2_RH = ePC2_RH(ePC2_RH>=0 & ePC2_RH<=length(range2));
                    ePC2_RHs{iSuBlock} = ePC2_RH;

                    % paw contacts (start of stance) between the first and the last lift-off
                    sPC2_RH = CPC{ismember(Limbs,'HR'),1}-range2(1)+1;
                    sPC2_RH= sPC2_RH(sPC2_RH>ePC2_RH(1) & sPC2_RH<ePC2_RH(end));
                    sPC2_RHs{iSuBlock} = sPC2_RH;

                    % the rows of the two hindlimb tables, one for each RH cycle (lift-off to lift-off): shared
                    % function GetRHCycleRows
                    InRH = struct();
                    InRH.ePC2 = ePC2_RH; InRH.sPC2 = sPC2_RH; InRH.RangeStart = range2(1);
                    InRH.TrialEnds = CPC{ismember(Limbs,'HR'),2};
                    InRH.Fs = Fs; InRH.L_sp = L_sp;
                    InRH.TVert = TVert; InRH.VertToMm = 10; InRH.LegJoints = {'Hip','MTP'}; % TVert is in cm
                    InRH.JointAngles = RHJointAngles; InRH.JointRowOffset = range2(1)-1; InRH.JointNames = JointNames; % angles of the whole trial
                    InRH.Id = {Condition,Mouse,Date,iBlock,iSuBlock};
                    InRH.TRHJVars = TRHJVars; InRH.TRHVars = TRHVars;
                    [T_RHJ0,TRHVert0] = GetRHCycleRows(InRH);
                    T_RHJ = [T_RHJ;T_RHJ0];
                    TRHVert = [TRHVert;TRHVert0];

 

                    % ---- right forelimb (RF) cycles of the range: the stability table has one row for each of them
                    % lift-offs (ePC2) and the paw contacts between them (sPC2), frames counted from the start of the range
                    ePC2 = CPC{ismember(Limbs,'FR'),2}-range2(1)+1;
                    ePC2= ePC2(ePC2>=0 & ePC2<=length(range2));

                    sPC2 = CPC{ismember(Limbs,'FR'),1}-range2(1)+1;
                    sPC2= sPC2(sPC2>ePC2(1) & sPC2<ePC2(end));

                    % number of RF cycles (lift-off to lift-off) in the range
                    nCyc2 = length(ePC2)-1;


                    % ---- CoP, CoM and xCoM of the range (lateral direction, cm)
                    % lateral position of each paw

                    PawY_HL = MyDU(range2,contains(UnderNamesy,'HLy'));
                    PawY_FL = MyDU(range2,contains(UnderNamesy,'FLy'));
                    PawY_HR = MyDU(range2,contains(UnderNamesy,'HRy'));
                    PawY_FR = MyDU(range2,contains(UnderNamesy,'FRy'));

                    % mean lateral position of the left and of the right paws
                    zL = 0.5*(PawY_HL+PawY_FL);
                    zR = 0.5*(PawY_HR+PawY_FR);

                    % center of pressure: the positions of the two sides weighted by the forces under them
                    CoP = (zL.*GRF(2,:)'+zR.*GRF(1,:)')/SubjWeight;

                    % first and last frame of the range with non-zero CoP (CoP = 0 where the force is not defined)
                    sFrameCoP = find(CoP~=0,1);
                    eFrameCoP = find(CoP~=0,1,'last')-1;
                    range3 = sFrameCoP:eFrameCoP;
                    % their times: start and end of the time axis of the plot
                    st = t(sMouseDate.NonEmptyStarts(iBlock)+range2(1)+sFrameCoP-1);
                    et= t(sMouseDate.NonEmptyStarts(iBlock)+range2(1)+eFrameCoP-1);


                    % lateral position of the CoM (marker seen from below)
                    CoMY = MyDU(range2,contains(UnderNamesy,'CoMy'));

                    % right hindlimb in the range: frames of its stance, hip and MTP position, length hip-MTP (mm) and
                    % its mean over the stance frames, hip height (hip above the lowest MTP position, mean over the
                    % stance frames, mm) and the Froude number v/sqrt(g*l)
                    isRHLimbOnGroundRange2 = LimbsOnGroundFrames(ismember(Limbs,'HR'),range2)~=0;

                    MxP_Sag2 = MxP_Sag(range2);
                    MxD_Sag2 = MxD_Sag(range2);

                    MyP_Sag2 = MyP_Sag(range2);
                    MyD_Sag2 = MyD_Sag(range2);

                    RHLengthVec = [MxP_Sag2,MyP_Sag2] - [MxD_Sag2,MyD_Sag2];
                    RHLength_mm = 10*vecnorm(RHLengthVec,2,2);% distance between Hip and Toe joints during block
                    mRHLengthAtStanceTrial_mm = mean(RHLength_mm(isRHLimbOnGroundRange2));

                    mHipHeightAtStanceTrial_mm = 10*(mean(abs(MyP_Sag2(isRHLimbOnGroundRange2)-min(MyD_Sag2(isRHLimbOnGroundRange2)))));

                    FroudeNumber = usedVTreadMill/sqrt(g*mRHLengthAtStanceTrial_mm/1000); % convert 'mm' to 'm'

                    % lateral velocity of the CoM
                    vCoMY = VMyDU(range2,contains(UnderNamesy,'CoMy'));% center of mass velocity

                    % extrapolated center of mass: xCoM = CoM + vCoM/sqrt(g/l), l - mean hindlimb length in stance
                    xCoMY = CoMY + vCoMY/sqrt(g*1000./mRHLengthAtStanceTrial_mm);% convert g to mm/s^2

                    % lateral position of each paw during its stance, NaN during its swing (columns in the order
                    % of Limbs); used for the static stability
                    zPaw2  = MyDU(range2,2:end);%Limbs = UnderVars(2:end);
                    for iLimb = 1:length(Limbs)
                        zPaw2(LimbsOnGroundFrames(iLimb,range2)==0,iLimb) = NaN;
                    end

                    % ---- rows of the stability table, one for each RF cycle of the range: shared function
                    % GetRFCycleRows (ranges, step length and width, double supports, margin of stability, force and
                    % impulse to fall)
                    InC = struct(); % input of the function
                    % what differs from the cat script
                    InC.Scale = 10;                               % positions are in cm
                    InC.HipZ2 = MyP_Sag2; InC.ToeZ2 = MyD_Sag2;   % hip height = hip - lowest toe in right-hind stance
                    InC.RHLength_mm = RHLength_mm; InC.SubjWeight = SubjWeight;
                    InC.CoPDropZeros = true; InC.NormFMul001 = true;
                    InC.LimbHR = 'HR'; InC.LimbHL = 'HL'; InC.LimbFR = 'FR'; InC.LimbFL = 'FL';
                    InC.Id = {Condition,Mouse,Date,iBlock,iSuBlock};
                    InC.Disturbance = 'No'; InC.Plat = 'Still';   % the platform does not move in the trials of this script
                    % the trial
                    InC.Limbs = Limbs; InC.Sides = Sides; InC.CPC = CPC; InC.DPhaseInfo = DPhaseInfo;
                    InC.L = L; InC.Fs = Fs; InC.g = g; InC.mStanceDuration = mStanceDuration;
                    InC.Mass_kg = Mass_kg; InC.LegLength_mm = LegLength_mm;
                    InC.Velocity = Velocity; InC.ActualTreadMillV = ActualTreadMillV;
                    InC.TVars = TVars;
                    InC.TreshDoubleSupportRelativeDuration = TreshDoubleSupportRelativeDuration;
                    % fore-aft (x) position of each paw with the belt motion added, and lateral (y) position
                    InC.PawXTM_HR = MxDU_TreadMill(:,contains(UnderNamesx,'HR')); InC.PawYTr_HR = MyDU(:,contains(UnderNamesy,'HR'));
                    InC.PawXTM_FR = MxDU_TreadMill(:,contains(UnderNamesx,'FR')); InC.PawYTr_FR = MyDU(:,contains(UnderNamesy,'FR'));
                    InC.PawXTM_FL = MxDU_TreadMill(:,contains(UnderNamesx,'FL')); InC.PawYTr_FL = MyDU(:,contains(UnderNamesy,'FL'));
                    InC.PawXTM_HL = MxDU_TreadMill(:,contains(UnderNamesx,'HL')); InC.PawYTr_HL = MyDU(:,contains(UnderNamesy,'HL'));
                    % the range
                    InC.range2 = range2; InC.L2 = L2; InC.ePC2 = ePC2; InC.sPC2 = sPC2; InC.nCyc2 = nCyc2;
                    InC.RHStancesID = LimbsOnGroundFrames(ismember(Limbs,'HR'),range2)~=0; % true for all RH stances at range2
                    InC.CoP = CoP; InC.CoMY = CoMY; InC.xCoMY = xCoMY; InC.vCoMY = vCoMY;
                    InC.PawY_HR = PawY_HR; InC.PawY_FR = PawY_FR; InC.PawY_FL = PawY_FL; InC.PawY_HL = PawY_HL;
                    InC.zPaw2 = zPaw2; InC.FroudeNumber = FroudeNumber;
                    InC.mHipHeightAtStanceTrial_mm = mHipHeightAtStanceTrial_mm; InC.mRHLengthAtStanceTrial_mm = mRHLengthAtStanceTrial_mm;
                    [T_rows,OutC] = GetRFCycleRows(InC);
                    T = [T;T_rows];
                    % the variables that are used below
                    CoMmeanAcrossBlock_mm = OutC.CoMmeanAcrossBlock_mm; CoPmaxsMeanAcrossBlock_mm = OutC.CoPmaxsMeanAcrossBlock_mm; CoPminsMeanAcrossBlock_mm = OutC.CoPminsMeanAcrossBlock_mm;
                    LDoubleSupportEnd = OutC.LDoubleSupportEnd; LDoubleSupportStart = OutC.LDoubleSupportStart; LDoubleSupportType = OutC.LDoubleSupportType;
                    RDoubleSupportEnd = OutC.RDoubleSupportEnd; RDoubleSupportStart = OutC.RDoubleSupportStart; RDoubleSupportType = OutC.RDoubleSupportType;
                    eCycles = OutC.eCycles; mean_yPaw_at_LF_PowContact = OutC.mean_yPaw_at_LF_PowContact; mean_yPaw_at_RF_PowContact = OutC.mean_yPaw_at_RF_PowContact;

                    if doPlotFigs78
                        % ---- Fig7 of the range: CoP, CoM and xCoM against time with the mean lines, and the stances of
                        % the four limbs below. Shared function PlotStabFig7, the same for mice and cats
                        InP = struct();
                        InP.t = t2 - st; InP.tLimits = [0,et-st];
                        InP.CoP = CoP; InP.CoM = CoMY; InP.xCoM = xCoMY; % cm
                        InP.PawHL = PawY_HL; InP.PawFL = PawY_FL; InP.PawHR = PawY_HR; InP.PawFR = PawY_FR;
                        InP.MeanCoM = CoMmeanAcrossBlock_mm/10; InP.MeanCoPmin = CoPminsMeanAcrossBlock_mm/10;
                        InP.MeanCoPmax = CoPmaxsMeanAcrossBlock_mm/10;
                        InP.MeanRFtd = mean_yPaw_at_RF_PowContact; InP.MeanLFtd = mean_yPaw_at_LF_PowContact;
                        InP.QuadSupport = zeros(0,2); % first and last frame of quad supports (double supports of type 'fake')
                        for iC = 1:nCyc2
                            if strcmp(LDoubleSupportType{iC},'fake')
                                InP.QuadSupport(end+1,:) = [LDoubleSupportStart(iC),LDoubleSupportEnd(iC)];
                            end
                            if strcmp(RDoubleSupportType{iC},'fake')
                                InP.QuadSupport(end+1,:) = [RDoubleSupportStart(iC),RDoubleSupportEnd(iC)];
                            end
                        end
                        % times of the paw contacts and lift-offs of each limb, on the time axis of the plot
                        st1 = t(sMouseDate.NonEmptyStarts(iBlock)) - st;
                        for iLimb = 1:length(Limbs) % rows from the bottom: RF, RH, LF, LH
                            InP.StanceStart{map1(iLimb)} = st1 + t(CPC{iLimb,1});
                            InP.StanceEnd{map1(iLimb)} = st1 + t(CPC{iLimb,2});
                        end
                        InP.LimbLabels = LimbsHP2;
                        InP.Velocity = Velocity; InP.Title = stit7; InP.FigName = strcat('Fig7_',Mouse,'D',num2str(iDate),'.',Condition,'_Trial',num2str(iBlock),'_',num2str(iSuBlock));
                        InP.yLimits = [-1,4]; InP.yTickStep = 1; InP.xTickStep = 0.5;
                        if doSavePlot
                            InP.FileName = PDFileName7;
                        else
                            InP.FileName = '';
                        end
                        PlotStabFig7(InP);
                    end
                    % script run by name: 3D plot of CoM and xCoM, if doPlotRotated = true
                    PlotRotated


                end %iSublock
                % the ranges and the RH events of the trial are kept in sMouseDate (saved only if doSaveExtraInData)
                sMouseDate.ranges2{iBlock} = ranges2;
                sMouseDate.platforms{iBlock} = platforms;
                sMouseDate.ePC2_RHs{iBlock} = ePC2_RHs;
                sMouseDate.sPC2_RHs{iBlock} = sPC2_RHs;
            end % ~isempty(PCstarts)&&~isempty(PCends)
        end   %range2 not empty
    end %iBlock

    if doSaveExtraInData
        save(filenameMouseDate,'sMouseDate', '-v7.3');
    end
end %Mouse
if doSaveExtraInData
    save(strcat(path,'CommonData'),'sCommon', '-v7.3');
end


%% Finish and save the tables
% normalized columns, column order and the column Animal are added by the
% shared function FinishStabTable. For mice only the cycles with non-negative margin of
% stability are kept (the second output), and this table is called T3 as before
[~,T3] = FinishStabTable(T,g,'Mouse');

if doSaveTable
    TFilename = strcat(outFolder,'TDynStab_',DataSet,'_v',num2str(OutFileVersion),'_',num2str(Speed),'.txt');
    writetable(T3,TFilename)
    FilenameOut = strcat(outFolder,DataSet,'_v',num2str(OutFileVersion),'_',num2str(Speed),'.mat');
    save(FilenameOut,'T3','T_RHJ','usedVTreadMill','TRHVert'); %new v60 TVert

    T_RHFilename = strcat(outFolder,'T_RH_',DataSet,'_v',num2str(OutFileVersion),'_',num2str(Speed),'.txt');
    writetable(T_RHJ,T_RHFilename)
end


