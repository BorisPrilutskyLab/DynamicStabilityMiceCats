%% UniteToward2Sides3wCats - one table for mice and cats, with the right and left side united
% Step 3 of 3:  GaitEvensTM_Mice7 -> readCatData18 -> UniteToward2Sides3wCats
%
% INPUT, in ..\Data\Output\ (written by the first two scripts):
%   TDynStab_WT-TM_v1_0.1.txt, T_RH_WT-TM_v1_0.1.txt   mice
%   TDynStabCats_v17.txt, T_RHCats_v17.txt             cats
% OUTPUT, in ..\Data\Output\ :
%   TDynStab2_WT-TM_and_Cats_v2_0.1.txt    mouse and cat stability tables stacked: one row for each
%                                          cycle of the right forelimb
%   T_RH_WT-TM_and_Cats_v2_0.1.txt         mouse and cat right-hindlimb tables stacked
%   TDynStab3wO_WT-TM_and_Cats_v2_0.1.txt  two rows for each cycle: the measures toward the right
%                                          side in one row and toward the left side in the other,
%                                          under the same column names; the column TowardsTo (R or L)
%                                          tells which
%   TDynStab3_WT-TM_and_Cats_v2_0.1.txt    the same without outliers (rows with RPeaksTimesNorm or
%                                          LPeaksTimesNorm above PeaksTimesNormTreshold)

clear variables

% Paper1 (12/18/2026): all folders are found from the place of this script (...\Paper1\Code\),
% so no drive letter or Dropbox path is used: the Paper1 folder can be moved or copied anywhere
codeFolder = fileparts(mfilename('fullpath'));
if isempty(codeFolder) % e.g. when a part of the script is run from the editor
    codeFolder = fileparts(which('UniteToward2Sides3wCats'));
end
if isempty(codeFolder), error('UniteToward2Sides3wCats: the folder of the script is not found; add Paper1\Code to the MATLAB path'), end
paper1Folder = strcat(fileparts(codeFolder),filesep); % ...\Paper1\
% Paper1 (12/18/2026): reads the tables of GaitEvensTM_Mice7 and readCatData18 from
% Paper1\Data\Output\ and writes there (was Turgay\data\ and Turgay\data\Cats\)
workFolder = strcat(paper1Folder,'Data\Output\');

%% Settings
% speed in the names of the mouse files; threshold for the outliers
Speed = 0.1;
PeaksTimesNormTreshold = 0.3;

% data sets to unite and the versions of their tables
DataSets = {'WT-TM','Cats'};
Versions = [1,17]; % versions of input files

% version and names of the output files
Version_out = 2;
TFilenameOut2 = strcat(workFolder,'TDynStab2_',strjoin(DataSets,'_and_'),'_v',num2str(Version_out),'_',num2str(Speed),'.txt');
TFilenameOut3 = strcat(workFolder,'TDynStab3_',strjoin(DataSets,'_and_'),'_v',num2str(Version_out),'_',num2str(Speed),'.txt');
TFilenameOut3wO = strcat(workFolder,'TDynStab3wO_',strjoin(DataSets,'_and_'),'_v',num2str(Version_out),'_',num2str(Speed),'.txt');
T_RHFilenameOut = strcat(workFolder,'T_RH_',strjoin(DataSets,'_and_'),'_v',num2str(Version_out),'_',num2str(Speed),'.txt');

% text in the names of the columns that belong to one side, and the sides
TowardsTos = {'_R_','_L_'};
Sides= {'R','L'};


%% Stack the mouse and cat tables
% T2Clean - stability tables, T_RHJ - right-hindlimb tables
T2Clean = [];
T_RHJ = [];

for iDataSet = 1:length(DataSets)
    DataSet = DataSets{iDataSet};
    switch DataSet
        case 'WT-TM'
            TFilenameIn = strcat(workFolder,'TDynStab_',DataSet,'_v',num2str(Versions(iDataSet)),'_',num2str(Speed),'.txt');
            T_RHFilenameIn = strcat(workFolder,'T_RH_',DataSet,'_v',num2str(Versions(iDataSet)),'_',num2str(Speed),'.txt');

        case 'Cats'
            TFilenameIn = strcat(workFolder,'TDynStab',DataSet,'_v',num2str(Versions(iDataSet)),'.txt');
            T_RHFilenameIn = strcat(workFolder,'T_RH',DataSet,'_v',num2str(Versions(iDataSet)),'.txt');

    end
    % stability table: the date is a number for mice and text for cats, so it is kept in cells
    T0 = readtable(TFilenameIn);
    if ~iscell(T0.Date)
        T0.Date= num2cell(T0.Date);
    end
    T2Clean = [T2Clean;T0];

    % right-hindlimb table: the joint angle columns are left out and the columns are brought to the
    % same names for both animals (Animal, Subject, Date, Trial, Block)
    T_RHJ0 = readtable(T_RHFilenameIn);
    T_RHJ0Vars = T_RHJ0.Properties.VariableNames;
    T_RHJ0(:,contains(T_RHJ0Vars,'JointAngle')) = [];
    switch DataSet
        case 'WT-TM'
            Animal = repmat({'Mouse'},height(T_RHJ0),1);
            T_RHJ0.Properties.VariableNames(ismember(T_RHJ0Vars,'Mouse')) = {'Subject'};
            T_RHJ0.Properties.VariableNames(ismember(T_RHJ0Vars,'Block')) = {'Trial'};
            T_RHJ0.Properties.VariableNames(ismember(T_RHJ0Vars,'SubBlock')) = {'Block'};
            T_RHJ0(:,'Condition') = [];
        case 'Cats'
            Animal = repmat({'Cat'},height(T_RHJ0),1);
            Trial = repmat({1},height(T_RHJ0),1);

            T_RHJ0 = addvars(T_RHJ0,Trial,'After','Date');
    end
    T_RHJ1 = addvars(T_RHJ0,Animal,'Before','Subject');
    if ~iscell(T_RHJ1.Date)
        T_RHJ1.Date= num2cell(T_RHJ1.Date);
    end
    if ~iscell(T_RHJ1.Trial)
        T_RHJ1.Trial= num2cell(T_RHJ1.Trial);
    end

    T_RHJ = [T_RHJ;T_RHJ1];
end

writetable(T2Clean,TFilenameOut2)
writetable(T_RHJ,T_RHFilenameOut)


%% Unite the two sides
% T_Sides - the columns of one side under side-free names, the right side on top of the left;
% TCommonVars - the columns that do not belong to a side
Tvars = T2Clean.Properties.VariableNames;
T_Sides = [];
TCommonVars = Tvars;
for iSide = 1:length(TowardsTos)
    TowardsTo = TowardsTos(iSide);
    Side = Sides(iSide);
    % columns of this side
    Variables2Side = Tvars(contains(Tvars,TowardsTo)|...
        contains(Tvars,strcat(Side,'_PawY'))|...
        contains(Tvars,strcat(Side,'_CoP'))|...
        contains(Tvars,strcat(Side,'_CoM'))|...
        contains(Tvars,strcat(Side,'_Diag')));

    TCommonVars = TCommonVars(~contains(TCommonVars,TowardsTo));

    % take these columns and remove the side from their names (e.g. '_zL_' -> '_z_', '_HR_' -> '_H_',
    % '_R_' -> '_'), then add the column TowardsTo
    T_Side = T2Clean(:,Variables2Side);
    for iVar = 1:length(Variables2Side)
        Var = Variables2Side(iVar);
        Var1 = strrep(Var,'_zL_','_z_');
        Var2 = strrep(Var1,'_zR_','_z_');
        Var3 = strrep(Var2,'_HL_','_H_');
        Var4 = strrep(Var3,'_FL_','_F_');
        Var5 = strrep(Var4,'_HR_','_H_');
        Var6 = strrep(Var5,'_FR_','_F_');
        Var7 = strrep(Var6,TowardsTo,'_');
        Var8 = strrep(Var7,strcat(Side,'_Diag'),'_Diag');
        Var9 = strrep(Var8,strcat(Side,'_CoP'),'_CoP');
        Var10 = strrep(Var9,strcat(Side,'_CoM'),'_CoM');
        Var11 = strrep(Var10,strcat(Side,'_PawY'),'_PawY');
        T_Side = renamevars(T_Side,Var,Var11);
        T_Side2 = addvars(T_Side,repmat(Side,height(T_Side),1),'NewVariableNames','TowardsTo');
    end
    T_Sides = [T_Sides;T_Side2];
end
% the common columns twice (for the right and the left rows) beside the side columns
T_Common = T2Clean(:,TCommonVars);
T3 = [[T_Common;T_Common],T_Sides];


%% Remove outliers, format and save
% rows where RPeaksTimesNorm or LPeaksTimesNorm is above the threshold are outliers
T3_withOutliests = T3;
T3(T3.RPeaksTimesNorm>PeaksTimesNormTreshold|T3.LPeaksTimesNorm>PeaksTimesNormTreshold,:) = [];

% formatting of the tables by formatStabTable
T3 = formatStabTable(11,T3);
T3_withOutliests = formatStabTable(11,T3_withOutliests);

writetable(T3,TFilenameOut3)
writetable(T3_withOutliests,TFilenameOut3wO)

