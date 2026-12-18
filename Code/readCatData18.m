%% readCatData18 - dynamic stability of cats walking on a treadmill at 0.4 m/s (control)
% Step 2 of 3:  GaitEvensTM_Mice7 -> readCatData18 -> UniteToward2Sides3wCats
%
% INPUT, in ..\Data\Input\Cats\ (four cats: MO, NO, TA, WE; positions in mm):
%   TCatMassLen1.txt      body mass (kg) and segment lengths (m) of each cat
%   <Cat>_DATA.xlsx       sheet <Cat>_0404: time, x (fore-aft) and y (lateral) of the CoM and of the
%                         four paws, and the stance flag of each limb (<Limb>_ON = 1 in stance)
%   kinematics .xls file  markers of the right hindlimb in the side view (RIC, RHIP, RKNE, RANK, RMTP):
%                         X - fore-aft, Z - vertical
% OUTPUT, in ..\Data\Output\ :
%   TDynStabCats_v17.txt        stability table: one row for each cycle of the right forelimb (RF),
%                               only the cycles with non-negative margin of stability
%   TDynStabNegMoSCats_v17.txt  the same table with all cycles
%   T_RHCats_v17.txt            right hindlimb (RH) table: one row for each RH cycle
%   Cats_v17.mat                these tables (T3, T3Clean, T_RHJ) and the stick-figure table TRHVert
%   and in ..\Figures\Cats\ :   Fig7_*.pdf and .eps, one plot for each range
%
% WHAT IT DOES, for each cat (one trial) and each range of the trial ('Block'):
%   1. paw contacts and lift-offs of each limb from the stance flags of the DATA file
%   2. frames where one side has no limb on the ground -> estimated force under the right and left side
%   3. lateral CoP from these forces and the paw positions; CoM from the DATA file;
%      extrapolated CoM: xCoM = CoM + vCoM/sqrt(g/l), l - mean right-hindlimb length in stance
%   4. for each RH cycle - joint angles and stick figures (function GetRHCycleRows)
%   5. for each RF cycle - one row of the stability table (function GetRFCycleRows)
%   6. the Fig7 plot of the range (function PlotStabFig7)
% After the loops the normalized columns are added (function FinishStabTable) and the tables are saved.
% The calculation is the same as in GaitEvensTM_Mice7; what differs is listed where the input of
% GetRFCycleRows is filled.

clearvars
%% Settings
% names in the output files
DataSet = 'Cats';
Version = 17;
close all
% Paper1 (12/18/2026): all folders are found from the place of this script (...\Paper1\Code\),
% so no drive letter or Dropbox path is used: the Paper1 folder can be moved or copied anywhere
codeFolder = fileparts(mfilename('fullpath'));
if isempty(codeFolder) % e.g. when a part of the script is run from the editor
    codeFolder = fileparts(which('readCatData18'));
end
if isempty(codeFolder), error('readCatData18: the folder of the script is not found; add Paper1\Code to the MATLAB path'), end
paper1Folder = strcat(fileparts(codeFolder),filesep); % ...\Paper1\
% Paper1 (12/18/2026): input data are read from Paper1\Data\Input\Cats\, tables and
% are written to Paper1\Data\Output\, plots to Paper1\Figures\Cats\
% (was Turgay\data\Cats\ for all)
path = strcat(paper1Folder,'Data\Input\Cats\');
pathOut = strcat(paper1Folder,'Data\Output\');
pathFigures = strcat(paper1Folder,'Figures\Cats\');
if ~exist(path,'dir'), error(['Input folder not found: ',path]), end
if ~exist(pathOut,'dir'), mkdir(pathOut); end

% constants
g = 9.81;
L_sp =101; %number of frame for one cicle of normalized time

% cats: names in TCatMassLen1.txt and short names in the data files
CatFullNames = {'Moon','November','Taffy','Wenbal'};
Cats = {'MO','NO','TA','WE'};
Sides = {'R','L'};

Condition = 'Wild'; % for compatability with Mice program
Disturbance = 'No';
Plat = 'Still';

% what to run: numbers of cats and of ranges; empty = all of them
xCat = [];% all cats (was 4)
xBlock = [];% all blocks (was 2)

% kinematics file and date of each cat, in the order of Cats (control, 0.4 m/s)
xFilesKin = {'MO_7-30-15a01.xls','NO_12-14-1502.xls','TA_1-22-1508.xls','WE_12-14-1502.xls'};
Dates = {'7-30-15a','12-14-15','1-22-15','12-14-15'};


%% Mass and segment lengths of the cats; leg length = thigh + shank + tarsals + digits
TCatsMassLength = readtable(strcat(path,'TCatMassLen1.txt'),'VariableNamingRule', 'preserve');
TCatsMassLengthVars = TCatsMassLength.Properties.VariableNames;
Segments4LegLength = {'Thigh_L,m','Shank_L,m','Tarsals_L,m','Hind_dights_L,m'};


%% Empty output tables
% the column names of the three tables come from the shared function StabTableColumns
[TVars,TRHJVars,TRHVars] = StabTableColumns({'Subject','Date','Block'});
T = cell2table(cell(0,length(TVars)),'VariableNames',TVars);          % stability table, RF cycles
T_RHJ = cell2table(cell(0,length(TRHJVars)),'VariableNames',TRHJVars);  % right hindlimb, joint angles
TRHVert = cell2table(cell(0,length(TRHVars)),'VariableNames',TRHVars);  % right hindlimb, stick figures


%% Parameters
% how the data are extended at the ends before filtering
FilterExtraMethod = 'shiftWithTrend';%'endpoints';%'mirror';

% limbs, in the order used for the stance flags and the stance panel of Fig7 (from the bottom up)
Limbs = {'RF','RH','LF','LH'};

% low-pass Butterworth filter of the positions: cut-off frequency (Hz) and order
FCutOff = 6;% cut off freq
No = 2;
% tolerance for the frames with one side off the ground, as a part of the mean stance duration
GRFTolerance = .1;
TreshDoubleSupportRelativeDuration = .011; % for F to overturn, relative to mStance

% Paper1 (12/18/2026): plot options that were not used are removed - the code now does what
% the settings did: Fig7 with vertical offset, mean left and right paw lines, paw lines,
% time on the x axis. Removed: useVerOffset, show_zLzR, show_Paws (were true), show_vCoMY,
% showVertCycleEvents (were false), the x axis in cycles, the Fig8 plot (doPlotFigs8, was false).
% what to save and draw (doCheckGRFEstimate: one check figure per range, not saved)
doSaveTable = true;%false;%
doCheckGRFEstimate = true;%false;%
doPlotFigs78 = true;%false;%
doSavePlot = true;%false;%


% treadmill speed: text in the sheet name and value, m/s
VelocityStr = '0404';
Velocity = .4; %m/s
ActualTreadMillV = Velocity;% for compatability with Mice program

% markers of the right hindlimb from proximal to distal, and the joints whose angles go to the
% hindlimb table (RKNE.Orig - the knee angle as first calculated, saved by GetJointAngles2)
MaxKneeAngle_deg =   165;% Max possible theoretical angle
MarkersRH = {'RIC','RHIP','RKNE','RANK','RMTP'};%,'RHT'
JointNames = MarkersRH(2:end-1);
JointNames = [JointNames,{'RKNE.Orig'}];

% names of their X and Z columns in the kinematics file
X4JointAngles = strcat(MarkersRH,':X');
Z4JointAngles = strcat(MarkersRH,':Z');

if isempty(xCat) 
    rCat = 1:length(Cats);
else
    rCat = xCat;
end


%% Loop over cats
for iCat = rCat%1:length(Cats)
    % ---- mass, weight and leg length of the cat
    Cat = Cats{iCat};
    CatFullName = CatFullNames{iCat};
    TCatInfo = TCatsMassLength(ismember(TCatsMassLength.Cat,CatFullName),:);
    Date = Dates{iCat};
    iTrial = 1;

    Mass_kg = TCatInfo.("Mass,kg");
    SubjWeight_N = Mass_kg*g;

    SegmentsLengths = 1000*TCatInfo{:,ismember(TCatsMassLengthVars,Segments4LegLength)};%m->mm
    LegLength_mm = sum(SegmentsLengths);

    % ---- DATA file: CoM, paws and stance flags; time and sampling frequency
    xfile = strcat(path,Cats{iCat},'_DATA.xlsx');% MO_DATA.xlsx
    TData = readtable(xfile,'Sheet',strcat(Cats{iCat},'_',VelocityStr));%'ReadVariableNames',false
    TVarNames = TData.Properties.VariableNames;
    L = height(TData);
    t = TData.TIME;
    Fs = 1./mean(diff(t));
    dt = 1./Fs;
    % ---- kinematics file: markers of the side view; cut to the length of the DATA file if longer
    xFileKinName = strcat(path,xFilesKin{iCat});
    TDataRaw = readtable(xFileKinName,'FileType','text','VariableNamingRule', 'preserve');%'ReadVariableNames',false

    if L~=height(TDataRaw)
        disp(strcat('Cat->',CatFullName,'. has different length of data'))
        disp(strcat('DATA file height =',num2str(L),'. Raw data file height =',num2str(height(TDataRaw))))
        TDataRaw(L+1:end,:) = [];
    end

    % X and Z of the right-hindlimb markers
    TRHNames = [X4JointAngles,Z4JointAngles];
    TDataRawRH = TDataRaw(:,ismember(TDataRaw.Properties.VariableNames,TRHNames));
    TDataRawRHVars = TDataRawRH.Properties.VariableNames;
    TDataRawRHVarsX = TDataRawRHVars(contains(TDataRawRHVars,'X'));

    RawRHData = table2array(TDataRawRH);

    % change the sign of X (the x axis is turned by 180 deg)
    RawRHData(:,ismember(TDataRawRHVars,TDataRawRHVarsX)) = -RawRHData(:,ismember(TDataRawRHVars,TDataRawRHVarsX));

    % filter them
    CRHFiltData = ...
        FilterAndGetVelocityAcceleration(RawRHData,TDataRawRHVars,TDataRawRHVars,...
        FCutOff,No,Fs,1,L,FilterExtraMethod);

    % hip and MTP of the right hindlimb, filtered separately: for hip height and hindlimb length
    RHip_Z = TDataRaw.("RHIP:Z");
    RHip_X = TDataRaw.("RHIP:X");
    RMTP_Z = TDataRaw.("RMTP:Z");
    RMTP_X = TDataRaw.("RMTP:X");
    if any(RHip_Z==0)
        disp(strcat('Check HipHeigh ==0, Cat ->',CatFullName))
    end

    RHip_Z_Filt_Trial_mm = FilterVector(RHip_Z,FCutOff,No,Fs);% - GroundLevel;
    RHip_X_Filt_Trial_mm = FilterVector(RHip_X,FCutOff,No,Fs);
    RMTP_Z_Filt_Trial_mm = FilterVector(RMTP_Z,FCutOff,No,Fs);
    RMTP_X_Filt_Trial_mm = FilterVector(RMTP_X,FCutOff,No,Fs);


    % length of the right hindlimb (distance hip-MTP) at each frame of the trial, mm
    RHLengthVec = [RHip_X_Filt_Trial_mm', RHip_Z_Filt_Trial_mm']-[RMTP_X_Filt_Trial_mm', RMTP_Z_Filt_Trial_mm'];
    RHLength_Trial_mm = vecnorm(RHLengthVec,2,2);% distance between Hip and MTP joints during block

    % (hip height is taken above ground: the ground level is 0 in the cat data)

    % ---- CoM and paws from the DATA file: all columns except the time and the stance flags

    ChanData = table2array(TData);
    UsedChanNames  = TVarNames(~contains(TVarNames,{'TIME','ON'}));
    % change the sign of x and y (the axes are turned by 180 deg, as for the side view)
    ChanData(:,ismember(TVarNames,UsedChanNames)) = -ChanData(:,ismember(TVarNames,UsedChanNames));


    % filtered positions and velocities
    [CUnderFiltData,CVUnderFiltData] = ...
        FilterAndGetVelocityAcceleration(ChanData,TVarNames,UsedChanNames,...
        FCutOff,No,Fs,1,L,FilterExtraMethod);

    % ---- gait events of the trial
    % CPC{limb,1} - paw contact frames, CPC{limb,2} - lift-off frames, from the stance flag of the limb
    CPC = cell(length(Limbs),2); %StancesStarts,StancesEnds

    for iLimb = 1:length(Limbs)
        Limb = Limbs{iLimb};
        onLimb = TData{:,ismember(TVarNames,strcat(Limb,'_ON'))};
        [CPC{iLimb,1},CPC{iLimb,2}] = FindSuppDurations(onLimb',1,Fs);
    end

    % the mean stance duration (cycles of each limb from lift-off to lift-off, stance
    % from the paw contact inside the cycle to its end) comes from the shared function GetLimbCycles
    mStanceDuration = GetLimbCycles(CPC,L,Fs,Limbs,['Cat-',Cat]);

    % LimbsOnGroundFrames(limb,frame) = number of the limb while it is in stance, 0 in swing
    LimbsOnGroundFrames = GetLimbsOnGroundFrames(CPC,L); % Paper1: shared function (row of a limb = its number in stance, 0 in swing)



    % frames where both limbs of one side are off the ground (function FindSidesPawOffFrames4):
    %   SidePOffStrict - exactly these frames
    %   SidePOff - also allows a paw contact on that side that lasts no more than
    %              GRFTolerance*mStanceDuration; this version is used here for the force estimate
    %   DPhaseInfo - the double support phases of each side
    [~,SidePOff,~,DPhaseInfo] = FindSidesPawOffFrames4(Limbs,...
        Sides,L,GRFTolerance,LimbsOnGroundFrames, Fs,mStanceDuration);

    % ---- for the whole trial (Paper1: moved here from the loop over blocks, they do not depend on the block)
    % markers of the right hindlimb for stick figures
    TVert = table();
    UsedsDataS = CRHFiltData{1,1}';
    for iVert = 1:length(MarkersRH)
        SaggitalVar = MarkersRH{iVert};
        VarNameX = strcat(SaggitalVar,'_X');
        VarX = UsedsDataS(:,contains(TDataRawRHVars,SaggitalVar)...
            &contains(TDataRawRHVars,'X'));
        TVert = addvars(TVert,VarX,'NewVariableNames',VarNameX);
        VarNameZ = strcat(SaggitalVar,'_Z');
        VarZ = UsedsDataS(:,contains(TDataRawRHVars,SaggitalVar)...
            &contains(TDataRawRHVars,'Z'));
        TVert = addvars(TVert,VarZ,'NewVariableNames',VarNameZ);
    end

    % paw and CoM positions, mm; x also in the treadmill system of coordinates (belt motion added)
    dx = linspace(0,L-1,L)'*Velocity*1000*dt;% m/s -> mm/s
    MDU = CUnderFiltData{1,1}'; %L x 10
    MDU_TreadMill = MDU;%pre-allocate for speed
    for iVar = 1:length(UsedChanNames)
        MDU_TreadMill(:,iVar) = MDU(:,iVar) + dx;
    end
    % lateral (y) position of each paw, and fore-aft (x) position with the belt motion added
    PawYTr_HR = MDU(:,ismember(UsedChanNames,'RH_Y')); PawXTM_HR = MDU_TreadMill(:,ismember(UsedChanNames,'RH_X'));
    PawYTr_FR = MDU(:,ismember(UsedChanNames,'RF_Y')); PawXTM_FR = MDU_TreadMill(:,ismember(UsedChanNames,'RF_X'));
    PawYTr_FL = MDU(:,ismember(UsedChanNames,'LF_Y')); PawXTM_FL = MDU_TreadMill(:,ismember(UsedChanNames,'LF_X'));
    PawYTr_HL = MDU(:,ismember(UsedChanNames,'LH_Y')); PawXTM_HL = MDU_TreadMill(:,ismember(UsedChanNames,'LH_X'));

    % ---- ranges of the trial used for the analysis ('Block'): parts with steady walking, selected by hand
    switch Cat
        case 'MO'
            ranges2 = {600:2000,2000:6400,6600:7300,7500:8000,8200:13400};
        case 'NO'
            ranges2 = {1000:1800,1900:3300,3400:5000,5700:7810};%Fs =15;{500:5000,5100:L};%{300:5000,5100:L};
        case 'TA'
            ranges2 = {250:550,550:1600,1600:3200,3200:3500,3500:6100,6100:6500};%Fs =15;{250:550,550:1600,1600:3200,3200:3500,3500:6100,6100:6500};% {130:550,550:1600,1600:3200,3200:3500,3500:6100,6100:6500};
        case 'WE'
            ranges2 = {777:2100,2450:6930};
    end

    NSubLocks = length(ranges2);

    if isempty(xBlock)
        rBlock = 1:NSubLocks;
    else
        rBlock = xBlock;
    end
    %% Loop over ranges of the trial ('Block')
    for iBlock = rBlock%1:NSubLocks

        % frames of the range and their number; estimated vertical force under the right (row 1) and the
        % left (row 2) side, N: the whole body weight on a side while the other side is off the ground
        % (function EstimateGRF)
        range2 = ranges2{iBlock};
        L2 = length(range2);
        GRF = EstimateGRF(L2,Sides,SidePOff,range2,SubjWeight_N);

        % ---- right hindlimb (RH) cycles of the range, for the joint angles and stick figures
        % frames are counted from the start of the range
        % lift-offs (end of stance)
        ePC2_RH = CPC{ismember(Limbs,'RH'),2}-range2(1)+1;
        ePC2_RH = ePC2_RH(ePC2_RH>=0 & ePC2_RH<=length(range2));

        % paw contacts (start of stance) between the first and the last lift-off
        sPC2_RH = CPC{ismember(Limbs,'RH'),1}-range2(1)+1;
        sPC2_RH= sPC2_RH(sPC2_RH>ePC2_RH(1) & sPC2_RH<ePC2_RH(end));


        % joint angles of the right hindlimb in the range, deg
        RHJointAngles = ...
            GetJointAngles2(CRHFiltData{1,1}(:,range2)',...
            TDataRawRHVars,MarkersRH,Segments4LegLength,...
            SegmentsLengths,MaxKneeAngle_deg,'deg');

        % the rows of the two hindlimb tables, one for each RH cycle (lift-off to lift-off): shared
        % function GetRHCycleRows
        InRH = struct();
        InRH.ePC2 = ePC2_RH; InRH.sPC2 = sPC2_RH; InRH.RangeStart = range2(1);
        InRH.TrialEnds = CPC{ismember(Limbs,'RH'),2};
        InRH.Fs = Fs; InRH.L_sp = L_sp;
        InRH.TVert = TVert; InRH.VertToMm = 1; InRH.LegJoints = {'RHIP','RMTP'}; % TVert is in mm
        InRH.JointAngles = RHJointAngles; InRH.JointRowOffset = 0; InRH.JointNames = JointNames; % angles of the range
        InRH.Id = {Cat,Date,iBlock};
        InRH.TRHJVars = TRHJVars; InRH.TRHVars = TRHVars;
        [T_RHJ0,TRHVert0] = GetRHCycleRows(InRH);
        T_RHJ = [T_RHJ;T_RHJ0];
        TRHVert = [TRHVert;TRHVert0];

        % ---- right forelimb (RF) cycles of the range: the stability table has one row for each of them
        % lift-offs (ePC2) and the paw contacts between them (sPC2), frames counted from the start of the range
        ePC2 = CPC{ismember(Limbs,'RF'),2}-range2(1)+1;
        ePC2= ePC2(ePC2>=0 & ePC2<=length(range2));

        sPC2 = CPC{ismember(Limbs,'RF'),1}-range2(1)+1;
        sPC2= sPC2(sPC2>ePC2(1) & sPC2<ePC2(end));

        % number of RF cycles (lift-off to lift-off) in the range
        nCyc2 = length(ePC2)-1;
        if length(sPC2)~= nCyc2
            disp(strcat('Cat- ',Cat,', Block-',num2str(iBlock),...
                '. Number of RF cycles not equeal to number of Stance-Swing transition'))
        end


        if doCheckGRFEstimate
            xMaxGRFFrame = 1000;
            % check figure: frames with a side off the ground, the estimated forces (in body weights) and
            % the stances of each limb, for the first xMaxGRFFrame frames of the range
            figure(iCat*1000+iBlock*100+5), plot(SidePOff(:,range2)','LineWidth',1)
            hold on
            plot((1.05*GRF/SubjWeight_N)','LineWidth',5)

            for iLimb = 1:length(Limbs)

                sPC = CPC{iLimb,1}-range2(1);%CPC - Pow contact
                ePC = CPC{iLimb,2}-range2(1);%could be negative
                for iPC = 1:length(sPC)
                    plot([sPC(iPC),ePC(iPC)],[iLimb*.1,iLimb*.1],'LineWidth',3)
                end
                text(-50,iLimb*.1,Limbs{iLimb})
            end
            hold off
            ylim([0,1.1])
            xlim([1,xMaxGRFFrame])
            title(strcat('Block=',num2str(iBlock),' from-',num2str(range2(1)),' to-',num2str(range2(end))))
        end %doCheckGRFEstimate

        % ---- CoP, CoM and xCoM of the range (lateral direction, mm)
        % lateral position of each paw in the range
        PawY_HL = PawYTr_HL(range2); PawY_HR = PawYTr_HR(range2);
        PawY_FL = PawYTr_FL(range2); PawY_FR = PawYTr_FR(range2);

        % mean lateral position of the left and of the right paws
        zL = 0.5*(PawY_HL+PawY_FL);
        zR = 0.5*(PawY_HR+PawY_FR);

        % center of pressure: the positions of the two sides weighted by the forces under them
        CoP = (zL.*GRF(2,:)'+zR.*GRF(1,:)')/SubjWeight_N;


        % first and last frame of the range with non-zero CoP (CoP = 0 where the force is not defined)
        sFrameCoP = find(CoP~=0,1);
        eFrameCoP = find(CoP~=0,1,'last')-1;
        % their times: start and end of the time axis of the plot
        st = t(range2(1)+sFrameCoP);
        et= t(range2(1)+eFrameCoP);


        % lateral position of the CoM
        CoMY = CUnderFiltData{1,1}(ismember(UsedChanNames,'COM_Y'),range2)';


        % right hindlimb in the range: length hip-MTP and hip height, their means over the frames of RH
        % stance (stance flag RH_ON of the DATA file), and the Froude number v/sqrt(g*l)
        RHLength2 = RHLength_Trial_mm(range2);
        RHip_Z_Filt2_mm = RHip_Z_Filt_Trial_mm(range2);

        TrialRHStancesID = TData{range2,ismember(TVarNames,'RH_ON')}==1;
        mHipHeightAtStanceTrial_mm = mean(RHip_Z_Filt2_mm(TrialRHStancesID));
        mRHLengthAtStanceTrial_mm = mean(RHLength2(TrialRHStancesID));

        FroudeNumber = Velocity/sqrt(g*mRHLengthAtStanceTrial_mm/1000); % convert 'mm' to 'm'

        % lateral velocity of the CoM
        vCoMY = CVUnderFiltData{1,1}(ismember(UsedChanNames,'COM_Y'),range2)';

        % extrapolated center of mass: xCoM = CoM + vCoM/sqrt(g/l), l - mean hindlimb length in stance
        xCoMY = CoMY + vCoMY/sqrt(g*1000./mRHLengthAtStanceTrial_mm);% convert g to mm/s^2

        % lateral position of each paw during its stance, NaN during swing; columns in the order of Limbs
        zPaw2 = [PawY_FR,PawY_HR,PawY_FL,PawY_HL];
        zPaw2(LimbsOnGroundFrames(:,range2)'==0) = NaN;

        % ---- rows of the stability table, one for each RF cycle of the range: shared function
        % GetRFCycleRows (ranges, step length and width, double supports, margin of stability, force and
        % impulse to fall)
        InC = struct(); % input of the function
        % what differs from the mouse script
        InC.Scale = 1;                                % positions are in mm
        InC.HipZ2 = RHip_Z_Filt2_mm; InC.ToeZ2 = zeros(size(RHip_Z_Filt2_mm)); % hip height is above ground
        InC.RHLength_mm = RHLength2; InC.SubjWeight = SubjWeight_N;
        InC.CoPDropZeros = false; InC.NormFMul001 = false;
        InC.LimbHR = 'RH'; InC.LimbHL = 'LH'; InC.LimbFR = 'RF'; InC.LimbFL = 'LF';
        InC.Id = {Condition,Cat,Date,iTrial,iBlock};
        % the trial
        InC.Limbs = Limbs; InC.Sides = Sides; InC.CPC = CPC; InC.DPhaseInfo = DPhaseInfo;
        InC.L = L; InC.Fs = Fs; InC.g = g; InC.mStanceDuration = mStanceDuration;
        InC.Mass_kg = Mass_kg; InC.LegLength_mm = LegLength_mm;
        InC.Velocity = Velocity; InC.ActualTreadMillV = ActualTreadMillV;
        InC.Disturbance = Disturbance; InC.Plat = Plat; InC.TVars = TVars;
        InC.TreshDoubleSupportRelativeDuration = TreshDoubleSupportRelativeDuration;
        InC.PawXTM_HR = PawXTM_HR; InC.PawXTM_FR = PawXTM_FR; InC.PawXTM_FL = PawXTM_FL; InC.PawXTM_HL = PawXTM_HL;
        InC.PawYTr_HR = PawYTr_HR; InC.PawYTr_FR = PawYTr_FR; InC.PawYTr_FL = PawYTr_FL; InC.PawYTr_HL = PawYTr_HL;
        % the range
        InC.range2 = range2; InC.L2 = L2; InC.ePC2 = ePC2; InC.sPC2 = sPC2; InC.nCyc2 = nCyc2;
        InC.RHStancesID = LimbsOnGroundFrames(ismember(Limbs,'RH'),range2)~=0; % true for all RH stances at range2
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
        mean_yPaw_at_LF_PowContact = OutC.mean_yPaw_at_LF_PowContact; mean_yPaw_at_RF_PowContact = OutC.mean_yPaw_at_RF_PowContact;

        if doPlotFigs78
            % ---- Fig7 of the range: CoP, CoM and xCoM against time with the mean lines, and the stances of
            % the four limbs below
            % title of the plot
            stit7 = strcat(Cat,', Block=',num2str(iBlock));

            % name of the file
            if doSavePlot && ~exist(pathFigures,'dir'), mkdir(pathFigures); end % Paper1
            PDFileName7 = strcat(pathFigures,'Fig7_',Cat,'_b',num2str(iBlock),'_','.pdf');

            % the plot is drawn by the shared function PlotStabFig7, the same for mice and cats
            InP = struct();
            InP.t = t(range2) - st; InP.tLimits = [0,et-st];
            InP.CoP = 0.1*CoP; InP.CoM = 0.1*CoMY; InP.xCoM = 0.1*xCoMY; % mm -> cm
            InP.PawHL = 0.1*PawY_HL; InP.PawFL = 0.1*PawY_FL; InP.PawHR = 0.1*PawY_HR; InP.PawFR = 0.1*PawY_FR;
            InP.MeanCoM = CoMmeanAcrossBlock_mm/10; InP.MeanCoPmin = CoPminsMeanAcrossBlock_mm/10;
            InP.MeanCoPmax = CoPmaxsMeanAcrossBlock_mm/10;
            InP.MeanRFtd = 0.1*mean_yPaw_at_RF_PowContact; InP.MeanLFtd = 0.1*mean_yPaw_at_LF_PowContact;
            InP.QuadSupport = zeros(0,2); % first and last frame of quad supports (double supports of type 'fake')
            for iC = 1:nCyc2
                if strcmp(LDoubleSupportType{iC},'fake')
                    InP.QuadSupport(end+1,:) = [LDoubleSupportStart(iC),LDoubleSupportEnd(iC)];
                end
                if strcmp(RDoubleSupportType{iC},'fake')
                    InP.QuadSupport(end+1,:) = [RDoubleSupportStart(iC),RDoubleSupportEnd(iC)];
                end
            end
            for iLimb = 1:length(Limbs) % rows from the bottom: RF, RH, LF, LH
                InP.StanceStart{iLimb} = t(CPC{iLimb,1}) - st;
                InP.StanceEnd{iLimb} = t(CPC{iLimb,2}) - st;
            end
            InP.LimbLabels = Limbs;
            InP.Velocity = Velocity; InP.Title = stit7; InP.FigName = strcat('Fig7_',Cat,'_b',num2str(iBlock));
            InP.yLimits = [-4,10]; InP.yTickStep = 2; InP.xTickStep = 1; % all cat curves are between -3.0 and 9.3 cm
            if doSavePlot
                InP.FileName = PDFileName7;
            else
                InP.FileName = '';
            end
            PlotStabFig7(InP);
        end %doPlotFigs78
    end %iBlock
end %iCat


%% Finish and save the tables
% normalized columns, column order and the column Animal are added by the
% shared function FinishStabTable. T3 - all cycles, T3Clean - without cycles with negative
% margin of stability
[T3,T3Clean] = FinishStabTable(T,g,'Cat');

if doSaveTable
    TFilename = strcat(pathOut,'TDynStab',DataSet,'_v',num2str(Version),'.txt');
    writetable(T3Clean,TFilename)

    TFilenameNegMoS = strcat(pathOut,'TDynStabNegMoS',DataSet,'_v',num2str(Version),'.txt');
    writetable(T3,TFilenameNegMoS)

    FilenameOut = strcat(pathOut,DataSet,'_v',num2str(Version),'.mat');
    save(FilenameOut,'T3','T3Clean','T_RHJ','TRHVert');

    T_RHFilename = strcat(pathOut,'T_RH',DataSet,'_v',num2str(Version),'.txt');
    writetable(T_RHJ,T_RHFilename)

end
