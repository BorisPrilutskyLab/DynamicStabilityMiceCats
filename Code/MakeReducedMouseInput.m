%% MakeReducedMouseInput - makes the reduced mouse input files that GaitEvensTM_Mice7 reads
% The full data files (Data<Mouse>D<Date>.mat, 280-540 MB each) hold the whole recording of a mouse:
% all its trials at all speeds, and every step of the data processing. GaitEvensTM_Mice7 uses the
% first one or two trials (treadmill 0.1 m/s) and a few of the variables. This script copies only
% that part to new files with the same names and the same structure (sMouseDate), so
% GaitEvensTM_Mice7 reads them without any other change.
%
% INPUT  (full files):    ..\Data\Input\New WT mouse data treadmill-perturbations\mat\
% OUTPUT (reduced files): ..\Data\Input\Mice\
%   CommonData.mat          copied as it is
%   Data<Mouse>D<Date>.mat  sMouseDate with:
%     kept as they are      Date, SaggitalNames, UnderNames, SetupNames
%     only the used trials  NonEmptyStarts, NonEmptyEnds, and the cells with one matrix for a trial:
%                           CSaggitalFiltDataC, CUnderFiltDataC, CVUnderFiltDataC (used for the tables
%                           and Fig7), CSaggitalFiltData, CUnderFiltData (only for the plots of the
%                           input data, PlotBlockID)
%     only the rows up to the end of the last used trial; outside the used trials every channel
%     except Time is set to NaN (the rows stay, so the frame numbers do not change)
%                           T2, RawData, RawDataCorrectedRErr
%     not copied            T0, RawDataCorrectedMeanSD, CDataFixed, the velocities and accelerations
%                           that are not used (CVSaggital*, CASaggital*, CVUnderFiltData, CAUnder*),
%                           and ranges2, platforms, ePC2_RHs, sPC2_RHs (GaitEvensTM_Mice7 sets them)
%
% The used trials must be the same as UsedBlocksMouse in GaitEvensTM_Mice7.
% The full files are needed only to run this script; they are not changed.

clear variables

% trials used for each mouse M1-M5 (the same list as UsedBlocksMouse in GaitEvensTM_Mice7)
UsedBlocksMouse = {[1,2],1,[1,2],[1,2],1};

% fields of sMouseDate that are copied
KeepWhole  = {'Date','SaggitalNames','UnderNames','SetupNames'};
KeepRows   = {'T2','RawData','RawDataCorrectedRErr'};   % one row for each frame of the recording
KeepTrials = {'CSaggitalFiltData','CUnderFiltData','CSaggitalFiltDataC','CUnderFiltDataC','CVUnderFiltDataC'}; % one cell for each trial

%% Folders, found from the place of this script (...\Code\)
codeFolder = fileparts(mfilename('fullpath'));
if isempty(codeFolder)
    codeFolder = fileparts(which('MakeReducedMouseInput'));
end
baseFolder = fileparts(codeFolder);
inFolder  = fullfile(baseFolder,'Data','Input','New WT mouse data treadmill-perturbations','mat');
outFolder = fullfile(baseFolder,'Data','Input','Mice');
if ~exist(inFolder,'dir')
    error(['Folder with the full data files not found: ',inFolder])
end
if ~exist(outFolder,'dir'), mkdir(outFolder); end

%% Data common to all mice: copied as it is
copyfile(fullfile(inFolder,'CommonData.mat'),fullfile(outFolder,'CommonData.mat'));
load(fullfile(inFolder,'CommonData.mat'),'sCommon')

%% Loop over mice
for MouseID = 1:length(sCommon.Mouses)
    Mouse = sCommon.Mouses{MouseID};
    FileName = strcat('Data',Mouse,'D',sCommon.Dates{MouseID,1},'.mat');
    Full = load(fullfile(inFolder,FileName),'sMouseDate');
    Full = Full.sMouseDate;

    Trials = UsedBlocksMouse{MouseID};
    nTrials = max(Trials);                      % trials 1..nTrials are kept, so their numbers do not change
    LastRow = Full.NonEmptyEnds(nTrials);       % last frame of the last used trial

    sMouseDate = struct();
    for iF = 1:length(KeepWhole)
        sMouseDate.(KeepWhole{iF}) = Full.(KeepWhole{iF});
    end
    sMouseDate.NonEmptyStarts = Full.NonEmptyStarts(1:nTrials);
    sMouseDate.NonEmptyEnds   = Full.NonEmptyEnds(1:nTrials);

    % rows (frames) that belong to a used trial
    isUsedRow = false(LastRow,1);
    for iBlock = Trials
        isUsedRow(Full.NonEmptyStarts(iBlock):Full.NonEmptyEnds(iBlock)) = true;
    end
    % all channels except Time are set to NaN outside the used trials
    isChannel = ~ismember(Full.T2.Properties.VariableNames,'Time');
    for iF = 1:length(KeepRows)
        Data = Full.(KeepRows{iF})(1:LastRow,:);
        if istable(Data)
            Data{~isUsedRow,isChannel} = NaN;
        else
            Data(~isUsedRow,isChannel) = NaN;
        end
        sMouseDate.(KeepRows{iF}) = Data;
    end

    % cells with one matrix for a trial: only the used trials are filled
    for iF = 1:length(KeepTrials)
        C = cell(1,nTrials);
        C(Trials) = Full.(KeepTrials{iF})(Trials);
        sMouseDate.(KeepTrials{iF}) = C;
    end

    save(fullfile(outFolder,FileName),'sMouseDate');
    dIn = dir(fullfile(inFolder,FileName)); dOut = dir(fullfile(outFolder,FileName));
    fprintf('%s: trials %s, %d of %d frames, %.1f MB -> %.2f MB\n',FileName,mat2str(Trials),...
        LastRow,size(Full.RawData,1),dIn.bytes/1e6,dOut.bytes/1e6);
    clear Full
end
