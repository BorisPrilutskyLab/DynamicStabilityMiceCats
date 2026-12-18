function [T, Out] = GetRFCycleRows(In)
% GetRFCycleRows (Paper1, 12/18/2026) - measures of each RF (right forelimb) cycle of one range
% of a trial and the rows of the stability table. It holds the code that GaitEvensTM_Mice7
% and readCatData18 both had between the calculation of CoP, CoM, xCoM and the plot: the
% double supports of each side, the preallocation, the first cycle loop, the block means and the second cycle loop. The
% calculation is not changed; the tables of both animals are identical to those before.
%
% First loop, every RF cycle (lift-off to lift-off): hip height and hindlimb length during
% right-hind stance, crouch, cycle and stance time, duty factor, ranges of CoP, CoM, xCoM
% and CoM velocity, diagonal step widths, the double supports of the cycle (left, right,
% second left; type 'true' or 'fake'), margins of stability at them.
% Then: means over the range (CoM, CoP minimum and maximum, fore paw position at touchdown).
% Second loop, whole cycles only: stride and step lengths, step widths, pacing index,
% responses between double supports (BetweenDS5), impulse and force to fall, and the row of
% the table.
%
% [T, Out] = GetRFCycleRows(In)
% In - structure with the variables of the script that this code uses (same names as in
%      the scripts), and these, which the scripts set just before the call:
%   Scale        factor that makes lateral and fore-aft positions mm (10 mice: cm, 1 cats: mm)
%   HipZ2, ToeZ2 height of the hip and of the toe (MTP) in the range, in position units;
%                hip height of a cycle = Scale*|hip - lowest toe| in right-hind stance
%                (cats: ToeZ2 = 0, the hip height is already above ground)
%   RHLength_mm  hindlimb length (hip - MTP) in the range, mm
%   RHStancesID  true where the right hindlimb is on the ground, frames of the range
%   CoPDropZeros true (mice): CoP = 0 is left out of the CoP range and minimum of a cycle;
%                false (cats): all frames of the cycle are used
%   NormFMul001  which of two forms of the vCoMRangesNormF formula is used (see the code)
%   LimbHR, LimbHL, LimbFR, LimbFL   names of the limbs in Limbs ('HR'.. mice, 'RH'.. cats)
%   CPC          {limb, 1} paw contact and {limb, 2} lift-off frames of each limb in the trial
%   DPhaseInfo   double supports of each side (output of FindSidesPawOffFrames4)
%   PawXTM_HR, _FR, _FL, _HL  fore-aft position of each paw with the belt motion added, trial
%   PawYTr_HR, _FR, _FL, _HL  lateral position of each paw, trial
%   Id           cell row with the first five columns of the table
%   SubjWeight   body weight, N;   Disturbance, Plat - columns of the table
% Variable names: toL, toR - measures between two double supports, from the right one to the next
% left one (toL) or from the left one to the next right one (toR). The columns of the table keep
% their names with L and R: for example toL_CoM_Resp_mm is written to the column _L_CoM_Resp_mm.
% T   - rows of the stability table for the whole cycles of the range ([] if none)
% Out - structure with the variables that the scripts use after this code (same names)

% ---- input variables
ActualTreadMillV = In.ActualTreadMillV; CPC = In.CPC; CoMY = In.CoMY; CoP = In.CoP;
CoPDropZeros = In.CoPDropZeros; DPhaseInfo = In.DPhaseInfo; Disturbance = In.Disturbance; FroudeNumber = In.FroudeNumber;
Fs = In.Fs; HipZ2 = In.HipZ2; Id = In.Id; L = In.L;
L2 = In.L2; LegLength_mm = In.LegLength_mm; LimbFL = In.LimbFL; LimbFR = In.LimbFR;
LimbHL = In.LimbHL; LimbHR = In.LimbHR; Limbs = In.Limbs; Mass_kg = In.Mass_kg;
NormFMul001 = In.NormFMul001; PawXTM_FL = In.PawXTM_FL; PawXTM_FR = In.PawXTM_FR; PawXTM_HL = In.PawXTM_HL;
PawXTM_HR = In.PawXTM_HR; PawYTr_FL = In.PawYTr_FL; PawYTr_FR = In.PawYTr_FR; PawYTr_HL = In.PawYTr_HL;
PawYTr_HR = In.PawYTr_HR; PawY_FL = In.PawY_FL; PawY_FR = In.PawY_FR; PawY_HL = In.PawY_HL;
PawY_HR = In.PawY_HR; Plat = In.Plat; RHLength_mm = In.RHLength_mm; RHStancesID = In.RHStancesID;
Scale = In.Scale; Sides = In.Sides; SubjWeight = In.SubjWeight; TVars = In.TVars;
ToeZ2 = In.ToeZ2; TreshDoubleSupportRelativeDuration = In.TreshDoubleSupportRelativeDuration; Velocity = In.Velocity; ePC2 = In.ePC2;
g = In.g; mHipHeightAtStanceTrial_mm = In.mHipHeightAtStanceTrial_mm; mRHLengthAtStanceTrial_mm = In.mRHLengthAtStanceTrial_mm; mStanceDuration = In.mStanceDuration;
nCyc2 = In.nCyc2; range2 = In.range2; sPC2 = In.sPC2; vCoMY = In.vCoMY;
xCoMY = In.xCoMY; zPaw2 = In.zPaw2;

T = [];

% ---- double supports of each side, in frames of the range (from FindSidesPawOffFrames4):
% DS - double supports of type 'true'; FakeDS - of type 'fake' (found with the tolerance
% GRFTolerance; shown as quad supports on Fig7)
for iSide = 1:length(Sides)
    Side = Sides{iSide};
    DS_Starts = DPhaseInfo{iSide,1}-range2(1)+1;
    DS_Ends = DPhaseInfo{iSide,2}-range2(1)+1;
    FakeDS_Starts = DPhaseInfo{iSide,6}-range2(1)+1;
    FakeDS_Ends = DPhaseInfo{iSide,7}-range2(1)+1;
    FakeDS_Durations = DPhaseInfo{iSide,8};

    switch Side
        case 'R'
            R_DS_Starts = DS_Starts;
            R_DS_Ends = DS_Ends;
            R_FakeDS_Starts = FakeDS_Starts;
            R_FakeDS_Ends = FakeDS_Ends;
            R_FakeDS_Durations = FakeDS_Durations;
        case 'L'
            L_DS_Starts = DS_Starts;
            L_DS_Ends = DS_Ends;
            L_Fake_DS_Starts = FakeDS_Starts;
            L_FakeDS_Ends = FakeDS_Ends;
            L_FakeDS_Durations = FakeDS_Durations;
    end
end

% paw contact and lift-off frames of the limbs in the trial
RF_PowContact_frames = CPC{ismember(Limbs,LimbFR),1};
LF_PowContact_frames = CPC{ismember(Limbs,LimbFL),1};
LH_PowContact_frames = CPC{ismember(Limbs,LimbHL),1};
RH_PowContact_frames = CPC{ismember(Limbs,LimbHR),1};

LF_PowOff_frames = CPC{ismember(Limbs,LimbFL),2};
LH_PowOff_frames = CPC{ismember(Limbs,LimbHL),2};
RH_PowOff_frames = CPC{ismember(Limbs,LimbHR),2};
RFTrialEnds = CPC{ismember(Limbs,LimbFR),2}; % lift-off frames of the right forelimb, for the cycle number

% ---- preallocation: one value for each RF cycle of the range
% double supports of the cycle: first and last frame, duration (s, and relative to the mean
% stance duration), type ('true' or 'fake'); for the left side also the second double support,
% the one after the cycle
LDoubleSupportStart = nan(1,nCyc2);
LDoubleSupportEnd = nan(1,nCyc2);
LtimeOfDoubleSupport_sec = nan(1,nCyc2);
LDoubleSupportRelativeDuration = nan(1,nCyc2); %relative to mStance
LDoubleSupportType = cell(1,nCyc2); %clear of GRFTolerance used
LDoubleSupport2Start = nan(1,nCyc2);
LDoubleSupport2End = nan(1,nCyc2);
LPeaksTimesNorm  = nan(1,nCyc2);


RDoubleSupportStart = nan(1,nCyc2);
RDoubleSupportEnd = nan(1,nCyc2);
RtimeOfDoubleSupport_sec = nan(1,nCyc2);
RDoubleSupportRelativeDuration = nan(1,nCyc2);
RDoubleSupportType = cell(1,nCyc2);
RPeaksTimesNorm  = nan(1,nCyc2);

% range, minimum, maximum and mean of CoP, CoM, xCoM and CoM velocity over a cycle;
% first and last frame of the cycle
CoPRanges_mm = zeros(1,nCyc2);% for dStab normalization
CoPmins_mm = nan(1,nCyc2);
CoPmaxs_mm = nan(1,nCyc2);
sCycles = zeros(1,nCyc2);% RF cycle starts
eCycles = zeros(1,nCyc2);% RF cycle ends
CoMRanges_mm = zeros(1,nCyc2);%
xCoMRanges_mm = zeros(1,nCyc2);%
CoMmeans_mm = nan(1,nCyc2);

vCoMRanges_mm_s = zeros(1,nCyc2);%

% the ranges divided by the hindlimb length (Norm2RH); the velocity range as a Froude number
% (NormF) and divided by hindlimb length / cycle time (NormLT)
CoPRangesNorm2RH = zeros(1,nCyc2);
CoMRangesNorm2RH = zeros(1,nCyc2);%
xCoMRangesNorm2RH = zeros(1,nCyc2);%
vCoMRangesNormF = zeros(1,nCyc2);%
vCoMRangesNormLT = zeros(1,nCyc2);

% step widths: diagonal pairs, hind pair, fore pair
StepWDiagHRFL_mm = nan(1,nCyc2);%
StepWDiagHLFR_mm = nan(1,nCyc2);%
StepWH_mm= nan(1,nCyc2);%
StepWF_mm= nan(1,nCyc2);%

StepWDiagHRFLNorm2RH= nan(1,nCyc2);%
StepWDiagHLFRNorm2RH= nan(1,nCyc2);%
StepWHNorm2RH = nan(1,nCyc2);%
StepWFNorm2RH = nan(1,nCyc2);%


% margin of stability (MoS) toward the right and the left and their mean; normalized to the
% hindlimb length (Norm2RH) and to the leg length (Norm2LL)

MoSRight_mm = nan(1,nCyc2);
MoSRight_Norm2RH = nan(1,nCyc2);
MoSRight_Norm2LL = nan(1,nCyc2);

MoSLeft_mm = nan(1,nCyc2);
MoSLeft_Norm2RH = nan(1,nCyc2);
MoSLeft_Norm2LL = nan(1,nCyc2);

MoSMean_mm = nan(1,nCyc2);
MoSMean_Norm2RH = nan(1,nCyc2);
MoSMean_Norm2LL = nan(1,nCyc2);

timeOfDoubleSupportMean_sec = nan(1,nCyc2);


% frames of the xCoM and CoP peaks used for the margin of stability, and the time between them
MoSLeftTimeBetween_sec  = nan(1,nCyc2);
MoSLeftXCoMPeakFrame = nan(1,nCyc2);
MoSLeftCoPPeakFrame = nan(1,nCyc2);

MoSRightTimeBetween_sec  = nan(1,nCyc2);
MoSRightXCoMPeakFrame = nan(1,nCyc2);
MoSRightCoPPeakFrame = nan(1,nCyc2);

% stride and step lengths, pacing index
RFStrideLength_mm = nan(1,nCyc2);
RHStrideLength_mm = nan(1,nCyc2);
FStepLength_mm = nan(1,nCyc2);
HStepLength_mm = nan(1,nCyc2);
PacingIndex = nan(1,nCyc2);

% trot index and diagonal phases (calculated, not written to the table)
Trot_Index  = nan(1,nCyc2);
RF_LH_DiagPhase = nan(1,nCyc2);
LF_RH_DiagPhase  = nan(1,nCyc2);


% cycle time, stance time, duty factor


CycTime = nan(1,nCyc2);
StTime = nan(1,nCyc2);
DF = nan(1,nCyc2);

% hip height and hindlimb length during right-hind stance of the cycle;
% Crouch = hindlimb length / leg length, CrouchHH = hip height / leg length
HipHeightAtStanceCyc_mm = nan(1,nCyc2);
maxHipHeightAtStanceCyc_mm = nan(1,nCyc2);
minHipHeightAtStanceCyc_mm = nan(1,nCyc2);

RHmeanLengthAtStanceCyc_mm = nan(1,nCyc2);
RHmaxLengthAtStanceCyc_mm = nan(1,nCyc2);
RHminLengthAtStanceCyc_mm = nan(1,nCyc2);

CrouchMeanAtStanceCyc = nan(1,nCyc2);
CrouchMaxAtStanceCyc = nan(1,nCyc2);
CrouchMinAtStanceCyc = nan(1,nCyc2);

CrouchHHMeanAtStanceCyc = nan(1,nCyc2);
CrouchHHMaxAtStanceCyc = nan(1,nCyc2);
CrouchHHMinAtStanceCyc = nan(1,nCyc2);

% measures between two double supports of opposite sides (from BetweenDS5). Names with R: from a
% left double support to the next right one; with L: from a right to the next left.
% State - at the end of the first double support; Resp - the response
Dist_State_zL_toR = nan(1,nCyc2);
Dist_Resp_zR_toR = nan(1,nCyc2);
vCoMY_State_toR = nan(1,nCyc2);
vCoMY_max_toR = nan(1,nCyc2);

Dist_State_zL_toR_Norm2RH = nan(1,nCyc2);
Dist_Resp_zR_toR_Norm2RH = nan(1,nCyc2);
vCoMY_State_toR_NormF = nan(1,nCyc2);
vCoMY_max_toR_NormF = nan(1,nCyc2);
vCoMY_State_toR_NormLT = nan(1,nCyc2);
vCoMY_max_toR_NormLT = nan(1,nCyc2);

Dist_State_zR_toL = nan(1,nCyc2);
Dist_Resp_zL_toL = nan(1,nCyc2);
vCoMY_State_toL = nan(1,nCyc2);
vCoMY_max_toL = nan(1,nCyc2);

Dist_State_zR_toL_Norm2RH = nan(1,nCyc2);
Dist_Resp_zL_toL_Norm2RH = nan(1,nCyc2);
vCoMY_State_toL_NormF = nan(1,nCyc2);
vCoMY_max_toL_NormF = nan(1,nCyc2);
vCoMY_State_toL_NormLT = nan(1,nCyc2);
vCoMY_max_toL_NormLT = nan(1,nCyc2);

% the same distances for the hind and the fore paw separately, and the times of the response
Dist_State_HL_toR= nan(1,nCyc2);
Dist_State_FL_toR= nan(1,nCyc2);
Dist_Resp_HR_toR= nan(1,nCyc2);
Dist_Resp_FR_toR= nan(1,nCyc2);

Dist_State_HL_toR_Norm2RH= nan(1,nCyc2);
Dist_State_FL_toR_Norm2RH= nan(1,nCyc2);
Dist_Resp_HR_toR_Norm2RH= nan(1,nCyc2);
Dist_Resp_FR_toR_Norm2RH= nan(1,nCyc2);

Dist_State_HR_toL= nan(1,nCyc2);
Dist_State_FR_toL= nan(1,nCyc2);
Dist_Resp_HL_toL= nan(1,nCyc2);
Dist_Resp_FL_toL= nan(1,nCyc2);

Dist_State_HR_toL_Norm2RH= nan(1,nCyc2);
Dist_State_FR_toL_Norm2RH= nan(1,nCyc2);
Dist_Resp_HL_toL_Norm2RH= nan(1,nCyc2);
Dist_Resp_FL_toL_Norm2RH= nan(1,nCyc2);

Time_Resp_ContraF_On_toR_sec= nan(1,nCyc2);
Time_Resp_IpsiF_Off_toR_sec= nan(1,nCyc2);

Time_Resp_ContraF_On_toL_sec= nan(1,nCyc2);
Time_Resp_IpsiF_Off_toL_sec= nan(1,nCyc2);

Time_Resp_ContraF_On_toR_Norm= nan(1,nCyc2);
Time_Resp_IpsiF_Off_toR_Norm= nan(1,nCyc2);

Time_Resp_ContraF_On_toL_Norm= nan(1,nCyc2);
Time_Resp_IpsiF_Off_toL_Norm= nan(1,nCyc2);

% values for checking (not written to the table)
toR_CheckStateFrame = nan(1,nCyc2);
toR_responseFrame = nan(1,nCyc2);
toR_StateDSposition = nan(1,nCyc2);
toR_StateCoMposition = nan(1,nCyc2);
toR_StateDistance = nan(1,nCyc2);
toR_ResponseContraFposition = nan(1,nCyc2);
toR_ResponseDistance = nan(1,nCyc2);

toL_CheckStateFrame = nan(1,nCyc2);
toL_responseFrame = nan(1,nCyc2);
toL_StateDSposition = nan(1,nCyc2);
toL_StateCoMposition = nan(1,nCyc2);
toL_StateDistance = nan(1,nCyc2);
toL_ResponseContraFposition = nan(1,nCyc2);
toL_ResponseDistance = nan(1,nCyc2);

% measures at the diagonal support phase (Diag) and at the start of the next double support:
% CoM, xCoM and CoP, their deviations from the targets and the responses
toR_CoMTarget = nan(1,nCyc2);
toR_CoMDiagState = nan(1,nCyc2);
toR_xCoMDiagState = nan(1,nCyc2);
toR_xCoMDSState = nan(1,nCyc2);
toR_CoM_atNewDS = nan(1,nCyc2);
toR_CoP_atNewDS = nan(1,nCyc2);
toR_DiagStateFrame = nan(1,nCyc2);
toR_IpsiFPawOffFrame = nan(1,nCyc2);

toR_CoM_DevAtDiag_mm = nan(1,nCyc2);
toR_CoM_DevAtDiag2_mm = nan(1,nCyc2);
toR_xCoM_DevAtDiag_mm = nan(1,nCyc2);
toR_vCoM_stateAtDiag_mm_s = nan(1,nCyc2);
toR_ResponseTime_sec = nan(1,nCyc2);
toR_CoM_Resp_mm = nan(1,nCyc2);
toR_xCoM_atNewDS = nan(1,nCyc2);
toR_xCoM_Resp_mm = nan(1,nCyc2);

toR_Mom_Resp_N_mm = nan(1,nCyc2);
toR_Mom_Resp_Norm2RH = nan(1,nCyc2);
toR_Mom_Resp_Norm2LL = nan(1,nCyc2);
toR_Mom_Resp_Norm2HipH = nan(1,nCyc2);

toR_CoM_DevAtDiag_Norm2SW = nan(1,nCyc2);
toR_CoM_DevAtDiag_Norm2RH = nan(1,nCyc2);
toR_xCoM_DevAtDiag_Norm2RH = nan(1,nCyc2);
toR_vCoM_stateAtDiag_NormF = nan(1,nCyc2);
toR_vCoM_stateAtDiag_NormLT = nan(1,nCyc2);
toR_CoM_Resp_Norm2RH = nan(1,nCyc2);
toR_xCoM_Resp_Norm2RH = nan(1,nCyc2);
toR_ResponseTime_Norm = nan(1,nCyc2);
toR_CoM_DevAtDiag_Norm2LL = nan(1,nCyc2);
toR_xCoM_DevAtDiag_Norm2LL = nan(1,nCyc2);
toR_CoM_Resp_Norm2LL = nan(1,nCyc2);
toR_xCoM_Resp_Norm2LL = nan(1,nCyc2);

toL_CoMTarget = nan(1,nCyc2);
toL_CoMDiagState = nan(1,nCyc2);
toL_xCoMDiagState = nan(1,nCyc2);
toL_xCoMDSState = nan(1,nCyc2);
toL_CoM_atNewDS = nan(1,nCyc2);
toL_CoP_atNewDS = nan(1,nCyc2);
toL_DiagStateFrame = nan(1,nCyc2);
toL_IpsiFPawOffFrame = nan(1,nCyc2);


toL_CoM_DevAtDiag_mm = nan(1,nCyc2);
toL_CoM_DevAtDiag2_mm = nan(1,nCyc2);
toL_xCoM_DevAtDiag_mm = nan(1,nCyc2);
toL_vCoM_stateAtDiag_mm_s = nan(1,nCyc2);
toL_ResponseTime_sec = nan(1,nCyc2);
toL_CoM_Resp_mm = nan(1,nCyc2);
toL_xCoM_atNewDS = nan(1,nCyc2);
toL_xCoM_Resp_mm = nan(1,nCyc2);
toL_Mom_Resp_N_mm = nan(1,nCyc2);
toL_Mom_Resp_Norm2RH = nan(1,nCyc2);
toL_Mom_Resp_Norm2LL = nan(1,nCyc2);
toL_Mom_Resp_Norm2HipH = nan(1,nCyc2);

toL_CoM_DevAtDiag_Norm2SW = nan(1,nCyc2);
toL_CoM_DevAtDiag_Norm2RH = nan(1,nCyc2);
toL_xCoM_DevAtDiag_Norm2RH = nan(1,nCyc2);
toL_vCoM_stateAtDiag_NormF = nan(1,nCyc2);
toL_vCoM_stateAtDiag_NormLT = nan(1,nCyc2);
toL_CoM_Resp_Norm2RH = nan(1,nCyc2);
toL_xCoM_Resp_Norm2RH = nan(1,nCyc2);
toL_ResponseTime_Norm = nan(1,nCyc2);
toL_CoM_DevAtDiag_Norm2LL = nan(1,nCyc2);
toL_xCoM_DevAtDiag_Norm2LL = nan(1,nCyc2);
toL_CoM_Resp_Norm2LL = nan(1,nCyc2);
toL_xCoM_Resp_Norm2LL = nan(1,nCyc2);

toR_xCoM_DevAtDSend_mm = nan(1,nCyc2);
toR_xCoM_DevAtDSend_Norm2RH = nan(1,nCyc2);
toR_xCoM_DevAtDSend_Norm2LL = nan(1,nCyc2);
toL_xCoM_DevAtDSend_mm = nan(1,nCyc2);
toL_xCoM_DevAtDSend_Norm2RH = nan(1,nCyc2);
toL_xCoM_DevAtDSend_Norm2LL = nan(1,nCyc2);


toR_CoP_Dev_mm = nan(1,nCyc2);
toL_CoP_Dev_mm = nan(1,nCyc2);

toR_DiagRespTime_s = nan(1,nCyc2);
toL_DiagRespTime_s = nan(1,nCyc2);

toR_PawY_F_positionAtContact_Dev_mm = nan(1,nCyc2);
toL_PawY_F_positionAtContact_Dev_mm = nan(1,nCyc2);

toR_DiagRespTime_Norm = nan(1,nCyc2);
toR_CoM_DevAtDiag2_Norm2SW = nan(1,nCyc2);
toR_CoM_DevAtDiag2_Norm2RH = nan(1,nCyc2);
toR_CoP_Dev_Norm2RH = nan(1,nCyc2);
toR_PawY_F_positionAtContact_Dev_Norm2RH = nan(1,nCyc2);
toR_CoM_DevAtDiag2_Norm2LL = nan(1,nCyc2);
toR_CoP_Dev_Norm2LL = nan(1,nCyc2);
toR_PawY_F_positionAtContact_Dev_Norm2LL = nan(1,nCyc2);

toL_DiagRespTime_Norm = nan(1,nCyc2);
toL_CoM_DevAtDiag2_Norm2SW = nan(1,nCyc2);
toL_CoM_DevAtDiag2_Norm2RH = nan(1,nCyc2);
toL_CoP_Dev_Norm2RH = nan(1,nCyc2);
toL_PawY_F_positionAtContact_Dev_Norm2RH = nan(1,nCyc2);
toL_CoM_DevAtDiag2_Norm2LL = nan(1,nCyc2);
toL_CoP_Dev_Norm2LL = nan(1,nCyc2);
toL_PawY_F_positionAtContact_Dev_Norm2LL = nan(1,nCyc2);

% numbers of the frames of the range
range2ID = 1:length(range2);



% ==== FIRST LOOP: every RF cycle of the range (lift-off to lift-off) ====
for iC = 1:nCyc2 %RF cycles
    % frames of right-hind stance inside this RF cycle: hip height (hip above the lowest toe
    % position), hindlimb length and crouch - mean, maximum and minimum
    RHStanceAtRFCycleID = RHStancesID&range2ID>=ePC2(iC)&range2ID<=ePC2(iC+1);
    absHipHeightsAtStanceCyc = abs(HipZ2(RHStanceAtRFCycleID)-min(ToeZ2(RHStanceAtRFCycleID)));
    HipHeightAtStanceCyc_mm(iC) = Scale*(mean(absHipHeightsAtStanceCyc));
    maxHipHeightAtStanceCyc_mm(iC) = Scale*(max(absHipHeightsAtStanceCyc));
    minHipHeightAtStanceCyc_mm(iC) = Scale*(min(absHipHeightsAtStanceCyc));

    CrouchHHMeanAtStanceCyc(iC) = HipHeightAtStanceCyc_mm(iC)/LegLength_mm;
    CrouchHHMaxAtStanceCyc(iC) = maxHipHeightAtStanceCyc_mm(iC)/LegLength_mm;
    CrouchHHMinAtStanceCyc(iC) = minHipHeightAtStanceCyc_mm(iC)/LegLength_mm;


    RHmeanLengthAtStanceCyc_mm(iC) = mean(RHLength_mm(RHStanceAtRFCycleID));
    RHmaxLengthAtStanceCyc_mm(iC) = max(RHLength_mm(RHStanceAtRFCycleID));
    RHminLengthAtStanceCyc_mm(iC) = min(RHLength_mm(RHStanceAtRFCycleID));

    CrouchMeanAtStanceCyc(iC) = RHmeanLengthAtStanceCyc_mm(iC)/LegLength_mm;
    CrouchMaxAtStanceCyc(iC) = RHmaxLengthAtStanceCyc_mm(iC)/LegLength_mm;
    CrouchMinAtStanceCyc(iC) = RHminLengthAtStanceCyc_mm(iC)/LegLength_mm;

    % first and last frame of the cycle, kept inside the range; cycle time, stance time (s), duty factor
    sCycles(iC) = ePC2(iC);
    eCycles(iC) = ePC2(iC+1);
    if sCycles(iC) < 1
        sCycles(iC) = 1;
    end
    if eCycles(iC)>length(range2)
        eCycles(iC)=length(range2);
    end
    CycTime(iC) = (ePC2(iC+1)-ePC2(iC))/Fs;
    StTime(iC) = (ePC2(iC+1)-sPC2(iC))/Fs;
    DF(iC) =StTime(iC)/CycTime(iC);

    % frames of the cycle and of its stance
    range2Cycle = sCycles(iC):eCycles(iC);% in range2 domain
    range3Stance = sPC2(iC):eCycles(iC);

    % CoP of the cycle, mm: range and minimum over the cycle, maximum over the stance
    CoP_NZ = CoP(range2Cycle);
    if CoPDropZeros, CoP_NZ = CoP_NZ(CoP_NZ~=0); end% without zeros,to avoid non-existing CoP
    CoPRanges_mm(iC) =  Scale*range(CoP_NZ); % -> mm
CoPmins_mm(iC) =  Scale*min(CoP_NZ);
CoPmaxs_mm(iC) =  Scale*max(CoP(range3Stance)); %during stance so it will be second DS


    % range and mean of CoM, range of xCoM and of the CoM velocity over the cycle
    CoMRanges_mm(iC) =  Scale*range(CoMY(range2Cycle)); % -> mm
    CoMmeans_mm(iC) =  Scale*mean(CoMY(range2Cycle));
    xCoMRanges_mm(iC) =   Scale*range(xCoMY(range2Cycle)); %v58

    vCoMRanges_mm_s(iC) =  Scale*range(vCoMY(range2Cycle)); % -> mm

    % ranges divided by the mean hindlimb length in stance of the cycle
    CoPRangesNorm2RH(iC) = CoPRanges_mm(iC)/RHmeanLengthAtStanceCyc_mm(iC);
    CoMRangesNorm2RH(iC) = CoMRanges_mm(iC)/RHmeanLengthAtStanceCyc_mm(iC);
    xCoMRangesNorm2RH(iC) = xCoMRanges_mm(iC)/RHmeanLengthAtStanceCyc_mm(iC);

    % as Froude number, mm/s -> m/s, mm -> m. The two scripts wrote this formula in two ways that
    % can differ in the last digit; each animal keeps its own, so the tables stay identical
    if NormFMul001
        vCoMRangesNormF(iC) = .001*vCoMRanges_mm_s(iC)/sqrt(g*.001*RHmeanLengthAtStanceCyc_mm(iC));
    else
        vCoMRangesNormF(iC) = .001*vCoMRanges_mm_s(iC)/sqrt(g*RHmeanLengthAtStanceCyc_mm(iC)/1000);
    end
    % velocity range divided by (hindlimb length / cycle time)
    vCoMRangesNormLT(iC) = vCoMRanges_mm_s(iC)/(RHmeanLengthAtStanceCyc_mm(iC)/CycTime(iC));


    % diagonal step widths: the largest lateral distance between the two paws of a diagonal pair
    % while both are in stance (zPaw2 is NaN during swing)
    sW = abs(diff(zPaw2(range2Cycle,ismember(Limbs,{LimbHR,LimbFL})),1,2));
    StepWDiagHRFL_mm(iC) = Scale*(max(sW',[],'omitnan')'); %cm->mm

    sW = abs(diff(zPaw2(range2Cycle,ismember(Limbs,{LimbHL,LimbFR})),1,2));
    StepWDiagHLFR_mm(iC) = Scale*(max(sW',[],'omitnan')');

    StepWDiagHRFLNorm2RH(iC) = StepWDiagHRFL_mm(iC)/RHmeanLengthAtStanceCyc_mm(iC);
    StepWDiagHLFRNorm2RH(iC) = StepWDiagHLFR_mm(iC)/RHmeanLengthAtStanceCyc_mm(iC);


    % ---- double supports of this RF cycle, first among those of type 'true'
    % RDS is approximately in a middle of RF cycle
    RDoubleSupportID = find(sCycles(iC)<R_DS_Ends & eCycles(iC)>R_DS_Ends,1,'last');

    %for RF cycle, first LDS starts close to begining of cycle: sCycles(iC)
    LDoubleSupportID = find(sCycles(iC)<L_DS_Ends & eCycles(iC)>L_DS_Ends,1,'first');

    % second LDS, in next cycle (for true DS) but before next paw contact or the end of trial
    if iC<nCyc2
        LDoubleSupport2ID = find(eCycles(iC)<L_DS_Ends & L_DS_Ends<sPC2(iC+1),1,'first');
    else
        LDoubleSupport2ID = find(eCycles(iC)<L_DS_Ends & L_DS_Ends<L2,1,'first');
    end

    % the same search among the double supports of type 'fake'
    RDoubleSupportToleranceID = find(sCycles(iC)-1<R_FakeDS_Ends & eCycles(iC)>R_FakeDS_Ends,1,'last');
    LDoubleSupportToleranceID = find(sCycles(iC)-1<L_FakeDS_Ends & eCycles(iC)>L_FakeDS_Ends,1,'first');

    % for fake DS second DS maybe inside cycle,but
    % close to the end, so I replaced eCycles
    % with sPC2 -beginning of stance
    LDoubleSupportTolerance2ID = find(sPC2(iC)<=L_FakeDS_Ends & L_FakeDS_Ends<L2,1,'first');

    % type, first and last frame, duration (s) and duration relative to the mean stance duration
    % of the double supports that were found
    if ~isempty(RDoubleSupportID)
        RDoubleSupportType{iC} = 'true';
        RDoubleSupportStart(iC) = R_DS_Starts(RDoubleSupportID);
        RDoubleSupportEnd(iC) = R_DS_Ends(RDoubleSupportID);
        RtimeOfDoubleSupport_sec(iC) = (RDoubleSupportEnd(iC)-RDoubleSupportStart(iC))/Fs;
        RDoubleSupportRelativeDuration(iC) = RtimeOfDoubleSupport_sec(iC)/mStanceDuration;
    end
    if ~isempty(LDoubleSupportID)
        LDoubleSupportType{iC} = 'true';
        LDoubleSupportStart(iC) = L_DS_Starts(LDoubleSupportID);
        LDoubleSupportEnd(iC) = L_DS_Ends(LDoubleSupportID);
        LtimeOfDoubleSupport_sec(iC) = (LDoubleSupportEnd(iC)-LDoubleSupportStart(iC))/Fs;
        LDoubleSupportRelativeDuration(iC) = LtimeOfDoubleSupport_sec(iC)/mStanceDuration;
    end
    if ~isempty(LDoubleSupport2ID)
        LDoubleSupport2Start(iC) = L_DS_Starts(LDoubleSupport2ID);
        LDoubleSupport2End(iC) = L_DS_Ends(LDoubleSupport2ID);
    end

    % a 'fake' double support, if found, takes the place of the 'true' one (a message is shown
    % below when both are found)
    if ~isempty(RDoubleSupportToleranceID)
        RDoubleSupportType{iC} = 'fake';
        RDoubleSupportStart(iC) = R_FakeDS_Starts(RDoubleSupportToleranceID);
        RDoubleSupportEnd(iC) = R_FakeDS_Ends(RDoubleSupportToleranceID);
        RtimeOfDoubleSupport_sec(iC) = R_FakeDS_Durations(RDoubleSupportToleranceID);
        RDoubleSupportRelativeDuration(iC) = RtimeOfDoubleSupport_sec(iC)/mStanceDuration;
    end
    if ~isempty(LDoubleSupportToleranceID)
        LDoubleSupportType{iC} = 'fake';
        LDoubleSupportStart(iC) = L_Fake_DS_Starts(LDoubleSupportToleranceID);
        LDoubleSupportEnd(iC) = L_FakeDS_Ends(LDoubleSupportToleranceID);
        LtimeOfDoubleSupport_sec(iC) = L_FakeDS_Durations(LDoubleSupportToleranceID);
        LDoubleSupportRelativeDuration(iC) = LtimeOfDoubleSupport_sec(iC)/mStanceDuration;
    end
    if ~isempty(LDoubleSupportTolerance2ID)&isempty(LDoubleSupport2ID)
        LDoubleSupport2Start(iC) = L_Fake_DS_Starts(LDoubleSupportTolerance2ID);
        LDoubleSupport2End(iC) = L_FakeDS_Ends(LDoubleSupportTolerance2ID);
    end

    if ~isempty(RDoubleSupportID)&&~isempty(RDoubleSupportToleranceID)
        disp(' Check double Right support')
    end
    if ~isempty(LDoubleSupportID)&&~isempty(LDoubleSupportToleranceID)
        disp(' Check double Left support')
    end
end

% ---- the second loop is separate because it needs the double supports of all cycles.
% It runs over whole cycles only: the last one is left out if it ends at the last frame of the trial
if ePC2(end) == L
    nCyc3 = nCyc2-1;
else
    nCyc3 = nCyc2;
end
% ---- means over the cycles of the range: CoM, CoP minimum and CoP maximum (lines on Fig7,
% and the targets in BetweenDS5)
CoMmeanAcrossBlock_mm = mean(CoMmeans_mm);
CoPminsMeanAcrossBlock_mm = mean(CoPmins_mm);
CoPmaxsMeanAcrossBlock_mm = mean(CoPmaxs_mm);

% the middle between the mean CoP minimum and maximum
CoPmeanExtremMeanAcrossBlock_mm = .5*(CoPminsMeanAcrossBlock_mm+CoPmaxsMeanAcrossBlock_mm);


% mean lateral position of the left and of the right fore paw at its paw contacts inside the range
LF_PowContact_frames2 = LF_PowContact_frames - range2(1)+1;
LF_PowContact_frames2(LF_PowContact_frames2<=0) = [];
LF_PowContact_frames2(LF_PowContact_frames2>L2) = [];

mean_yPaw_at_LF_PowContact = mean(PawY_FL(LF_PowContact_frames2));

RF_PowContact_frames2 = RF_PowContact_frames - range2(1)+1;
RF_PowContact_frames2(RF_PowContact_frames2<=0) = [];
RF_PowContact_frames2(RF_PowContact_frames2>L2) = [];

mean_yPaw_at_RF_PowContact = mean(PawY_FR(RF_PowContact_frames2));


% ==== SECOND LOOP: whole RF cycles - step measures, measures between double supports, margin
% of stability, force to fall, and the row of the table ====
for iC = 1:nCyc3 % only whole cycles
    % ---- frames in the trial: start, paw contact and end of this RF cycle

    RFCycleStart_frame1 = ePC2(iC) + range2(1) - 1;
    RFCycleEnd_frame1 = ePC2(iC+1) + range2(1) - 1;
    RFPowContact_frame1 = sPC2(iC) + range2(1) - 1;

    %RH last contact before RF pow contact in this cycle, usually in the middle of RH stance phase
    RHPowContact_frame1 = RH_PowContact_frames(find(RH_PowContact_frames<RFPowContact_frame1,1,'last'));
    %RH cycle that started before RF cycle; usually
    %whole stance inside RF cycle
    RHCycleStart_frame1 = RH_PowOff_frames(find(RH_PowOff_frames<RHPowContact_frame1,1,'last'));
    RHCycleEnd_frame1 = RH_PowOff_frames(find(RH_PowOff_frames>RHPowContact_frame1,1,'first'));

    %LF/LH pow contact for step length/width. first inside cycle
    LFPowContact_frame1 = LF_PowContact_frames(find(LF_PowContact_frames>RFPowContact_frame1,1,'first'));
    if ~isempty(LFPowContact_frame1)
        LFCycleStart_frame1 = LF_PowOff_frames(find(LF_PowOff_frames<LFPowContact_frame1,1,'last'));
    else
        LFCycleStart_frame1 = NaN;
    end

    LHPowContact_frame1 = LH_PowContact_frames(find(LH_PowContact_frames>RHPowContact_frame1,1,'first'));
    if ~isempty(LHPowContact_frame1)
        LHCycleStart_frame1 = LH_PowOff_frames(find(LH_PowOff_frames<LHPowContact_frame1,1,'last'));
    else
        LHCycleStart_frame1 = NaN;
    end

    % fore-aft position (belt motion added) of the right hind and of the right fore paw at the start,
    % the paw contact and the end of its cycle, and its lateral position at the paw contact
    RHToeMarkerXCycleStart = PawXTM_HR(RHCycleStart_frame1);
    RHToeMarkerXPowContact = PawXTM_HR(RHPowContact_frame1);
    RHToeMarkerXCycleEnd = PawXTM_HR(RHCycleEnd_frame1);
    RHToeMarkerYPowContact = PawYTr_HR(RHPowContact_frame1);

    RFToeMarkerXCycleStart = PawXTM_FR(RFCycleStart_frame1);
    RFToeMarkerXPowContact = PawXTM_FR(RFPowContact_frame1);
    RFToeMarkerXCycleEnd = PawXTM_FR(RFCycleEnd_frame1);
    RFToeMarkerYPowContact = PawYTr_FR(RFPowContact_frame1);

    % stride length: fore-aft distance covered by the paw over its cycle, belt motion added, mm
    RFStrideLength_mm(iC) = Scale*(RFToeMarkerXCycleEnd - RFToeMarkerXCycleStart);% cm->mm
    if ~isempty(RHToeMarkerXCycleStart)
        RHStrideLength_mm(iC) = Scale*(RHToeMarkerXCycleEnd - RHToeMarkerXCycleStart);% cm->mm
    end

    % step length and step width: fore-aft and lateral distance between the left and the right paw
    % of a pair (fore, hind) at their paw contacts, mm
    if ~isempty(LFPowContact_frame1)
        LFToeMarkerXPowContact = PawXTM_FL(LFPowContact_frame1);
        LFToeMarkerYPowContact = PawYTr_FL(LFPowContact_frame1);
        FStepLength_mm(iC) = Scale*abs(LFToeMarkerXPowContact - RFToeMarkerXPowContact);% cm->mm
        StepWF_mm(iC) = Scale*abs(LFToeMarkerYPowContact - RFToeMarkerYPowContact);% cm->mm
    end
    if ~isempty(LHPowContact_frame1)
        LHToeMarkerXPowContact = PawXTM_HL(LHPowContact_frame1);
        LHToeMarkerYPowContact = PawYTr_HL(LHPowContact_frame1);
        HStepLength_mm(iC) = Scale*abs(LHToeMarkerXPowContact - RHToeMarkerXPowContact);% cm->mm
        StepWH_mm(iC) = Scale*abs(LHToeMarkerYPowContact - RHToeMarkerYPowContact);% cm->mm
    end

    % pacing index: time from the RH paw contact to the RF paw contact, relative to the cycle duration
    if ~isempty(RHPowContact_frame1)
        PacingIndex(iC) = (RFPowContact_frame1 - RHPowContact_frame1)/(ePC2(iC+1)-ePC2(iC));
    end

    % trot index (time from the RF to the next LH paw contact) and the two phases of diagonal
    % support, relative to the cycle duration (not written to the table)
    if ~isempty(LHPowContact_frame1)
        Trot_Index(iC) = (LHPowContact_frame1-RFPowContact_frame1)/(ePC2(iC+1)-ePC2(iC));
    end

    if ~isempty(LHPowContact_frame1)&&~isempty(RHCycleEnd_frame1)...
            &&~isempty(LFPowContact_frame1)
        start2DSframe = max(LHPowContact_frame1,RHCycleEnd_frame1);
        endDSframe = min(RFCycleEnd_frame1,LFPowContact_frame1);
        RF_LH_DiagPhase(iC) = (endDSframe-start2DSframe)/(ePC2(iC+1)-ePC2(iC));
    end
    if ~isempty(LFCycleStart_frame1)&&~isempty(RHPowContact_frame1)...
            &&~isempty(LHCycleStart_frame1)
        start2DSframe = max(RHPowContact_frame1,LHCycleStart_frame1);
        endDSframe = min(LFCycleStart_frame1,RFPowContact_frame1);
        LF_RH_DiagPhase(iC) = (endDSframe-start2DSframe)/(ePC2(iC+1)-ePC2(iC));
    end

    StepWHNorm2RH(iC) = StepWH_mm(iC)/RHmeanLengthAtStanceCyc_mm(iC);
    StepWFNorm2RH(iC) = StepWF_mm(iC)/RHmeanLengthAtStanceCyc_mm(iC);

    % the margin of stability is taken at the local peaks between two double supports of opposite
    % sides, not at all peaks of the trial

    % ---- measures between two double supports of opposite sides (function BetweenDS5): the state
    % at the end of the first double support, the diagonal support phase between them, the response
    % at the start of the next double support, and the margin of stability
    for iSide = 1:length(Sides)
        Side = Sides{iSide};

        switch Side
            case 'R' %from R DS to L DS
                % Names (12/18/2026): the measures between two double supports carry the direction in the name:
                % toL - from a right double support to the next left one (this case),
                % toR - from a left double support to the next right one (case 'L').
                % Before they had L or R in the same place (Dist_State_zR_L, L_CoMTarget, LStateDistance).
                % The table columns keep their names, with L and R (see TVars in StabTableColumns).
                %used in plots:
                %new state (middle of diag DS phase): 'toL_DiagStateFrame' from R DS to L DS;
                % between two DS: 'toL_CoMTarget' from R DS to L DS;
                %CoM at middle of diag DS phase: 'toL_CoMDiagState' from R DS to L DS;
                %xCoM at middle of diag DS phase: 'toL_xCoMDiagState' from R DS to L DS;
                %xCoM at end of DS:    'toL_xCoMDSState' from R DS to L DS;
                %CoM deviation from target: 'toL_CoM_DevAtDiag_mm = -toL_CoMDiagState+toL_CoMTarget' from R DS to L DS;
                %xCoM at end of DS minus traget at diag DS phase: 'toL_xCoM_DevAtDSend_mm'
                % begining of new DS: 'toL_IpsiFPawOffFrame' = RFCycleEnd_frame1- range2(1) + 1
                % time between diag phase and begining of new DS: 'toL_ResponseTime_sec'

                C_out = BetweenDS5(iC,RDoubleSupportStart,RDoubleSupportEnd...
                    ,LDoubleSupport2Start,LDoubleSupport2End...
                    ,Side,PawY_HR,PawY_FR,PawY_HL,PawY_FL,range2...
                    ,LFPowContact_frame1,Fs,CycTime(iC),RHmeanLengthAtStanceCyc_mm(iC)...
                    ,g,RHCycleEnd_frame1,xCoMY,vCoMY,RFCycleEnd_frame1,Mass_kg...
                    ,LegLength_mm,CoMY,CoP,HipHeightAtStanceCyc_mm(iC)...
                    ,CoMmeanAcrossBlock_mm, CoPmaxsMeanAcrossBlock_mm...
                    ,CoPmeanExtremMeanAcrossBlock_mm,mean_yPaw_at_LF_PowContact,Scale);

                [Dist_State_zR_toL(iC),Dist_Resp_zL_toL(iC)...
                    ,Dist_State_zR_toL_Norm2RH(iC),Dist_Resp_zL_toL_Norm2RH(iC)...
                    ,vCoMY_State_toL(iC),vCoMY_max_toL(iC),vCoMY_State_toL_NormF(iC),vCoMY_max_toL_NormF(iC)...
                    ,vCoMY_State_toL_NormLT(iC),vCoMY_max_toL_NormLT(iC),Dist_State_HR_toL(iC),Dist_State_FR_toL(iC)...
                    ,Dist_Resp_HL_toL(iC),Dist_Resp_FL_toL(iC),Dist_State_HR_toL_Norm2RH(iC),Dist_State_FR_toL_Norm2RH(iC)...
                    ,Dist_Resp_HL_toL_Norm2RH(iC),Dist_Resp_FL_toL_Norm2RH(iC),Time_Resp_ContraF_On_toL_sec(iC)...
                    ,Time_Resp_IpsiF_Off_toL_sec(iC),Time_Resp_ContraF_On_toL_Norm(iC)...
                    ,Time_Resp_IpsiF_Off_toL_Norm(iC),toL_DiagStateFrame(iC)...
                    ,toL_CoMTarget(iC),toL_CoMDiagState(iC)...
                    ,toL_xCoMDiagState(iC),toL_xCoMDSState(iC)...
                    ,toL_CoM_DevAtDiag_mm(iC),toL_CoM_DevAtDiag2_mm(iC),toL_xCoM_DevAtDiag_mm(iC)...
                    ,toL_xCoM_DevAtDSend_mm(iC),toL_CoP_Dev_mm(iC),toL_PawY_F_positionAtContact_Dev_mm(iC)...
                    ,toL_vCoM_stateAtDiag_mm_s(iC)...
                    ,toL_IpsiFPawOffFrame(iC),toL_ResponseTime_sec(iC)...
                    ,toL_CoM_atNewDS(iC),toL_CoP_atNewDS(iC),toL_CoM_Resp_mm(iC)...
                    ,toL_xCoM_atNewDS(iC),toL_xCoM_Resp_mm(iC),toL_Mom_Resp_N_mm(iC)...
                    ,toL_DiagRespTime_s(iC),toL_DiagRespTime_Norm(iC)...
                    ,toL_CoM_DevAtDiag_Norm2SW(iC),toL_CoM_DevAtDiag2_Norm2SW(iC)...
                    ,toL_CoM_DevAtDiag_Norm2RH(iC),toL_CoM_DevAtDiag2_Norm2RH(iC),toL_xCoM_DevAtDiag_Norm2RH(iC)...
                    ,toL_xCoM_DevAtDSend_Norm2RH(iC),toL_CoP_Dev_Norm2RH(iC),toL_PawY_F_positionAtContact_Dev_Norm2RH(iC)...
                    ,toL_CoM_DevAtDiag_Norm2LL(iC),toL_CoM_DevAtDiag2_Norm2LL(iC),toL_xCoM_DevAtDiag_Norm2LL(iC)...
                    ,toL_xCoM_DevAtDSend_Norm2LL(iC),toL_CoP_Dev_Norm2LL(iC),toL_PawY_F_positionAtContact_Dev_Norm2LL(iC)...
                    ,toL_vCoM_stateAtDiag_NormF(iC),toL_vCoM_stateAtDiag_NormLT(iC),toL_ResponseTime_Norm(iC)...
                    ,toL_CoM_Resp_Norm2RH(iC),toL_xCoM_Resp_Norm2RH(iC)...
                    ,toL_CoM_Resp_Norm2LL(iC),toL_xCoM_Resp_Norm2LL(iC)...
                    ,toL_Mom_Resp_Norm2RH(iC),toL_Mom_Resp_Norm2LL(iC),toL_Mom_Resp_Norm2HipH(iC)...
                    ,toL_CheckStateFrame(iC), toL_responseFrame(iC), toL_StateDSposition(iC)...
                    ,toL_StateCoMposition(iC), toL_StateDistance(iC)...
                    ,toL_ResponseContraFposition(iC),toL_ResponseDistance(iC)...
                    ,MoSLeft_mm(iC),MoSLeft_Norm2RH(iC),MoSLeft_Norm2LL(iC)...
                    ,MoSLeftXCoMPeakFrame(iC),MoSLeftCoPPeakFrame(iC),MoSLeftTimeBetween_sec(iC)...
                    ] = deal(C_out{:});

            case 'L' %from L DS to R DS
                C_out = BetweenDS5(iC,LDoubleSupportStart,LDoubleSupportEnd...
                    ,RDoubleSupportStart,RDoubleSupportEnd...
                    ,Side,PawY_HL,PawY_FL,PawY_HR,PawY_FR,range2...
                    ,RFPowContact_frame1,Fs,CycTime(iC),RHmeanLengthAtStanceCyc_mm(iC)...
                    ,g,LHCycleStart_frame1,xCoMY,vCoMY,LFCycleStart_frame1,Mass_kg...
                    ,LegLength_mm,CoMY,CoP,HipHeightAtStanceCyc_mm(iC)...
                    ,CoMmeanAcrossBlock_mm,CoPminsMeanAcrossBlock_mm...
                    ,CoPmeanExtremMeanAcrossBlock_mm, mean_yPaw_at_RF_PowContact,Scale);

                [Dist_State_zL_toR(iC),Dist_Resp_zR_toR(iC)...
                    ,Dist_State_zL_toR_Norm2RH(iC),Dist_Resp_zR_toR_Norm2RH(iC)...
                    ,vCoMY_State_toR(iC),vCoMY_max_toR(iC),vCoMY_State_toR_NormF(iC),vCoMY_max_toR_NormF(iC)...
                    ,vCoMY_State_toR_NormLT(iC),vCoMY_max_toR_NormLT(iC),Dist_State_HL_toR(iC),Dist_State_FL_toR(iC)...
                    ,Dist_Resp_HR_toR(iC),Dist_Resp_FR_toR(iC),Dist_State_HL_toR_Norm2RH(iC),Dist_State_FL_toR_Norm2RH(iC)...
                    ,Dist_Resp_HR_toR_Norm2RH(iC),Dist_Resp_FR_toR_Norm2RH(iC),Time_Resp_ContraF_On_toR_sec(iC)...
                    ,Time_Resp_IpsiF_Off_toR_sec(iC),Time_Resp_ContraF_On_toR_Norm(iC)...
                    ,Time_Resp_IpsiF_Off_toR_Norm(iC),toR_DiagStateFrame(iC)...
                    ,toR_CoMTarget(iC),toR_CoMDiagState(iC)...
                    ,toR_xCoMDiagState(iC),toR_xCoMDSState(iC)...
                    ,toR_CoM_DevAtDiag_mm(iC),toR_CoM_DevAtDiag2_mm(iC),toR_xCoM_DevAtDiag_mm(iC)...
                    ,toR_xCoM_DevAtDSend_mm(iC),toR_CoP_Dev_mm(iC),toR_PawY_F_positionAtContact_Dev_mm(iC)...
                    ,toR_vCoM_stateAtDiag_mm_s(iC)...
                    ,toR_IpsiFPawOffFrame(iC),toR_ResponseTime_sec(iC)...
                    ,toR_CoM_atNewDS(iC),toR_CoP_atNewDS(iC),toR_CoM_Resp_mm(iC)...
                    ,toR_xCoM_atNewDS(iC),toR_xCoM_Resp_mm(iC),toR_Mom_Resp_N_mm(iC)...
                    ,toR_DiagRespTime_s(iC),toR_DiagRespTime_Norm(iC)...
                    ,toR_CoM_DevAtDiag_Norm2SW(iC),toR_CoM_DevAtDiag2_Norm2SW(iC)...
                    ,toR_CoM_DevAtDiag_Norm2RH(iC),toR_CoM_DevAtDiag2_Norm2RH(iC),toR_xCoM_DevAtDiag_Norm2RH(iC)...
                    ,toR_xCoM_DevAtDSend_Norm2RH(iC),toR_CoP_Dev_Norm2RH(iC),toR_PawY_F_positionAtContact_Dev_Norm2RH(iC)...
                    ,toR_CoM_DevAtDiag_Norm2LL(iC),toR_CoM_DevAtDiag2_Norm2LL(iC),toR_xCoM_DevAtDiag_Norm2LL(iC)...
                    ,toR_xCoM_DevAtDSend_Norm2LL(iC),toR_CoP_Dev_Norm2LL(iC),toR_PawY_F_positionAtContact_Dev_Norm2LL(iC)...
                    ,toR_vCoM_stateAtDiag_NormF(iC),toR_vCoM_stateAtDiag_NormLT(iC),toR_ResponseTime_Norm(iC)...
                    ,toR_CoM_Resp_Norm2RH(iC),toR_xCoM_Resp_Norm2RH(iC)...
                    ,toR_CoM_Resp_Norm2LL(iC),toR_xCoM_Resp_Norm2LL(iC)...
                    ,toR_Mom_Resp_Norm2RH(iC),toR_Mom_Resp_Norm2LL(iC),toR_Mom_Resp_Norm2HipH(iC)...
                    ,toR_CheckStateFrame(iC), toR_responseFrame(iC), toR_StateDSposition(iC)...
                    ,toR_StateCoMposition(iC), toR_StateDistance(iC)...
                    ,toR_ResponseContraFposition(iC),toR_ResponseDistance(iC)...
                    ,MoSRight_mm(iC),MoSRight_Norm2RH(iC),MoSRight_Norm2LL(iC)...
                    ,MoSRightXCoMPeakFrame(iC),MoSRightCoPPeakFrame(iC),MoSRightTimeBetween_sec(iC)...
                    ] = deal(C_out{:});
        end
    end %Sides

    % mean margin of stability and mean double support time of the cycle: the mean of the two sides,
    % or the side that exists
    if ~isnan(MoSLeft_mm(iC))
        if ~isnan(MoSRight_mm(iC)) % both exist
            MoSMean_mm(iC) = 0.5*(MoSLeft_mm(iC)+MoSRight_mm(iC));
            timeOfDoubleSupportMean_sec(iC) = .5*(RtimeOfDoubleSupport_sec(iC)+LtimeOfDoubleSupport_sec(iC));
        else % no right stab but there is left
            MoSMean_mm(iC) = MoSLeft_mm(iC);
            timeOfDoubleSupportMean_sec(iC) = LtimeOfDoubleSupport_sec(iC);
        end
    elseif ~isnan(MoSRight_mm(iC)) % no left but there is right
        MoSMean_mm(iC) = MoSRight_mm(iC);
        timeOfDoubleSupportMean_sec(iC) = RtimeOfDoubleSupport_sec(iC);
    end
    MoSMean_Norm2RH(iC) = MoSMean_mm(iC)/RHmeanLengthAtStanceCyc_mm(iC);
    MoSMean_Norm2LL(iC) = MoSMean_mm(iC)/LegLength_mm;

    % number of the cycle in the trial
    gCycle = find(RFTrialEnds == (sCycles(iC) + range2(1) - 1));

    % ---- impulse to fall: J = mass*sqrt(g/l)*MoS, N*s (l - hindlimb length, m), and force to fall =
    % J / duration of the double support, in N and in body weights. The force is NaN if the double
    % support is shorter than TreshDoubleSupportRelativeDuration of the mean stance duration
    % toward the right
    J_R = Mass_kg*sqrt(g/(RHmeanLengthAtStanceCyc_mm(iC)*0.001))*0.001*MoSRight_mm(iC); % mm -> m
    if RDoubleSupportRelativeDuration(iC)<TreshDoubleSupportRelativeDuration
        Force2Fall_R_N = NaN;
    else
        Force2Fall_R_N = J_R/RtimeOfDoubleSupport_sec(iC);
    end
    Force2Fall_R_Norm = Force2Fall_R_N/SubjWeight;

    % toward the left
    J_L = Mass_kg*sqrt(g/(RHmeanLengthAtStanceCyc_mm(iC)*0.001))*0.001*MoSLeft_mm(iC); % mm -> m
    if LDoubleSupportRelativeDuration(iC)<TreshDoubleSupportRelativeDuration
        Force2Fall_L_N = NaN;
    else
        Force2Fall_L_N = J_L/LtimeOfDoubleSupport_sec(iC);
    end
    Force2Fall_L_Norm = Force2Fall_L_N/SubjWeight;

    % mean of the two sides
    J_m = Mass_kg*sqrt(g/(RHmeanLengthAtStanceCyc_mm(iC)*0.001))*0.001*MoSMean_mm(iC); % mm -> m
    if timeOfDoubleSupportMean_sec(iC)/mStanceDuration<TreshDoubleSupportRelativeDuration
        Force2Fall_m_N = NaN;
    else
        Force2Fall_m_N = J_m/timeOfDoubleSupportMean_sec(iC);
    end
    Force2Fall_m_Norm = Force2Fall_m_N/SubjWeight;


    if iC == 1
        % time from the CoP peak of the previous cycle to the xCoM peak of this one
        % (first cycle: cycle time minus the time between the two peaks)
        Prev2RightMoSTimeBetween_sec = CycTime(iC) - MoSRightTimeBetween_sec(iC);
        Prev2LeftMoSTimeBetween_sec = CycTime(iC) - MoSLeftTimeBetween_sec(iC);
    else
        Prev2RightMoSTimeBetween_sec = (MoSRightXCoMPeakFrame(iC) - MoSRightCoPPeakFrame(iC-1))/Fs;
        Prev2LeftMoSTimeBetween_sec = (MoSLeftXCoMPeakFrame(iC) - MoSLeftCoPPeakFrame(iC-1))/Fs;
    end

    % time from the xCoM peak to the start of the double support (right) or to the CoP peak (left),
    % relative to the cycle time; UniteToward2Sides3wCats uses these two columns to find outliers
    RPeaksTimesNorm(iC) = (RDoubleSupportStart(iC)-MoSRightXCoMPeakFrame(iC))/(Fs*CycTime(iC));
    LPeaksTimesNorm(iC) = (MoSLeftCoPPeakFrame(iC) - MoSLeftXCoMPeakFrame(iC))/(Fs*CycTime(iC));

    % ---- row of the stability table (values in the order of TVars)
    T0 = cell2table([Id,{iC,gCycle ...
        ,CycTime(iC),StTime(iC),DF(iC),LegLength_mm...
        ,mHipHeightAtStanceTrial_mm,mRHLengthAtStanceTrial_mm,HipHeightAtStanceCyc_mm(iC)...
        ,maxHipHeightAtStanceCyc_mm(iC),minHipHeightAtStanceCyc_mm(iC) ...
        ,RHmeanLengthAtStanceCyc_mm(iC),CrouchMeanAtStanceCyc(iC)...
        ,CrouchMaxAtStanceCyc(iC),CrouchMinAtStanceCyc(iC) ...
        ,CrouchHHMeanAtStanceCyc(iC),CrouchHHMaxAtStanceCyc(iC),CrouchHHMinAtStanceCyc(iC) ...
        ,Disturbance,Plat,CoMRanges_mm(iC),CoMRangesNorm2RH(iC)...
        ,vCoMRanges_mm_s(iC),vCoMRangesNormF(iC),vCoMRangesNormLT(iC) ...
        ,CoPRanges_mm(iC),CoPRangesNorm2RH(iC) ...
        ,xCoMRanges_mm(iC),xCoMRangesNorm2RH(iC) ...
        ,J_R,Force2Fall_R_N, Force2Fall_R_Norm ...
        ,J_L,Force2Fall_L_N, Force2Fall_L_Norm ...
        ,J_m,Force2Fall_m_N, Force2Fall_m_Norm ...
        ,RFStrideLength_mm(iC),RHStrideLength_mm(iC),FStepLength_mm(iC),HStepLength_mm(iC),PacingIndex(iC) ...
        ,StepWDiagHRFL_mm(iC),StepWDiagHRFLNorm2RH(iC) ...
        ,StepWDiagHLFR_mm(iC),StepWDiagHLFRNorm2RH(iC) ...
        ,StepWH_mm(iC),StepWHNorm2RH(iC),StepWF_mm(iC),StepWFNorm2RH(iC) ...
        ,MoSLeft_mm(iC),MoSLeft_Norm2RH(iC),MoSLeft_Norm2LL(iC) ...
        ,MoSRight_mm(iC),MoSRight_Norm2RH(iC),MoSRight_Norm2LL(iC)...
        ,MoSMean_mm(iC),MoSMean_Norm2RH(iC),MoSMean_Norm2LL(iC)...
        ,Velocity,ActualTreadMillV,FroudeNumber...
        ,MoSLeftTimeBetween_sec(iC), MoSLeftXCoMPeakFrame(iC), MoSLeftCoPPeakFrame(iC)...
        ,MoSRightTimeBetween_sec(iC), MoSRightXCoMPeakFrame(iC), MoSRightCoPPeakFrame(iC)...
        ,sCycles(iC),sPC2(iC),eCycles(iC)}...
        ,RDoubleSupportType(iC), {RDoubleSupportStart(iC)...
        ,RDoubleSupportEnd(iC), RDoubleSupportRelativeDuration(iC)}...
        ,RPeaksTimesNorm(iC)...
        ,LDoubleSupportType(iC), {LDoubleSupportStart(iC)...
        ,LDoubleSupportEnd(iC), LDoubleSupportRelativeDuration(iC)... %V63
        ,LPeaksTimesNorm(iC)...
        ,Dist_State_zL_toR(iC),Dist_State_zL_toR_Norm2RH(iC) ...
        ,Dist_Resp_zR_toR(iC),Dist_Resp_zR_toR_Norm2RH(iC) ...
        ,vCoMY_State_toR(iC),vCoMY_max_toR(iC)...
        ,Dist_State_zR_toL(iC),Dist_State_zR_toL_Norm2RH(iC) ...
        ,Dist_Resp_zL_toL(iC),Dist_Resp_zL_toL_Norm2RH(iC) ...
        ,vCoMY_State_toL(iC),vCoMY_max_toL(iC)...
        ,vCoMY_State_toR_NormF(iC),vCoMY_max_toR_NormF(iC)...
        ,vCoMY_State_toR_NormLT(iC),vCoMY_max_toR_NormLT(iC)...
        ,vCoMY_State_toL_NormF(iC),vCoMY_max_toL_NormF(iC)...
        ,vCoMY_State_toL_NormLT(iC),vCoMY_max_toL_NormLT(iC)...
        ,Dist_State_HL_toR(iC),Dist_State_HL_toR_Norm2RH(iC), Dist_State_FL_toR(iC), Dist_State_FL_toR_Norm2RH(iC) ...
        , Dist_Resp_HR_toR(iC), Dist_Resp_HR_toR_Norm2RH(iC), Dist_Resp_FR_toR(iC), Dist_Resp_FR_toR_Norm2RH(iC)...
        ,Dist_State_HR_toL(iC),Dist_State_HR_toL_Norm2RH(iC), Dist_State_FR_toL(iC), Dist_State_FR_toL_Norm2RH(iC) ...
        , Dist_Resp_HL_toL(iC), Dist_Resp_HL_toL_Norm2RH(iC), Dist_Resp_FL_toL(iC), Dist_Resp_FL_toL_Norm2RH(iC)...
        ,Time_Resp_ContraF_On_toR_sec(iC),Time_Resp_ContraF_On_toR_Norm(iC),Time_Resp_IpsiF_Off_toR_sec(iC),Time_Resp_IpsiF_Off_toR_Norm(iC)...
        ,Time_Resp_ContraF_On_toL_sec(iC),Time_Resp_ContraF_On_toL_Norm(iC),Time_Resp_IpsiF_Off_toL_sec(iC),Time_Resp_IpsiF_Off_toL_Norm(iC)...
        ,toR_CoM_DevAtDiag_mm(iC), toR_CoM_DevAtDiag_Norm2RH(iC), toR_CoM_DevAtDiag_Norm2LL(iC),toR_CoM_DevAtDiag_Norm2SW(iC)...
        ,toR_CoM_DevAtDiag2_mm(iC),toR_CoM_DevAtDiag2_Norm2RH(iC),toR_CoM_DevAtDiag2_Norm2LL(iC),toR_CoM_DevAtDiag2_Norm2SW(iC)...
        ,toR_xCoM_DevAtDiag_mm(iC), toR_xCoM_DevAtDiag_Norm2RH(iC), toR_xCoM_DevAtDiag_Norm2LL(iC)...
        ,toR_vCoM_stateAtDiag_mm_s(iC), toR_vCoM_stateAtDiag_NormF(iC), toR_vCoM_stateAtDiag_NormLT(iC)...
        ,toR_ResponseTime_sec(iC), toR_ResponseTime_Norm(iC), toR_Mom_Resp_N_mm(iC)...
        ,toR_Mom_Resp_Norm2RH(iC),toR_Mom_Resp_Norm2LL(iC),toR_Mom_Resp_Norm2HipH(iC)...
        ,toR_CoM_Resp_mm(iC), toR_CoM_Resp_Norm2RH(iC), toR_CoM_Resp_Norm2LL(iC)...
        ,toR_xCoM_Resp_mm(iC), toR_xCoM_Resp_Norm2RH(iC), toR_xCoM_Resp_Norm2LL(iC)...
        ,toR_xCoM_DevAtDSend_mm(iC), toR_xCoM_DevAtDSend_Norm2RH(iC), toR_xCoM_DevAtDSend_Norm2LL(iC)...
        ,toR_CoP_Dev_mm(iC),toR_CoP_Dev_Norm2RH(iC),toR_CoP_Dev_Norm2LL(iC)...
        ,toR_DiagRespTime_s(iC),toR_DiagRespTime_Norm(iC)...
        ,toR_PawY_F_positionAtContact_Dev_mm(iC),toR_PawY_F_positionAtContact_Dev_Norm2RH(iC),toR_PawY_F_positionAtContact_Dev_Norm2LL(iC)...
        ,toL_CoM_DevAtDiag_mm(iC), toL_CoM_DevAtDiag_Norm2RH(iC), toL_CoM_DevAtDiag_Norm2LL(iC),toL_CoM_DevAtDiag_Norm2SW(iC)...
        ,toL_CoM_DevAtDiag2_mm(iC),toL_CoM_DevAtDiag2_Norm2RH(iC),toL_CoM_DevAtDiag2_Norm2LL(iC),toL_CoM_DevAtDiag2_Norm2SW(iC)...
        ,toL_xCoM_DevAtDiag_mm(iC), toL_xCoM_DevAtDiag_Norm2RH(iC),toL_xCoM_DevAtDiag_Norm2LL(iC)...
        ,toL_vCoM_stateAtDiag_mm_s(iC), toL_vCoM_stateAtDiag_NormF(iC), toL_vCoM_stateAtDiag_NormLT(iC)...
        ,toL_ResponseTime_sec(iC), toL_ResponseTime_Norm(iC), toL_Mom_Resp_N_mm(iC)...
        ,toL_Mom_Resp_Norm2RH(iC),toL_Mom_Resp_Norm2LL(iC),toL_Mom_Resp_Norm2HipH(iC)...
        ,toL_CoM_Resp_mm(iC), toL_CoM_Resp_Norm2RH(iC), toL_CoM_Resp_Norm2LL(iC)...
        ,toL_xCoM_Resp_mm(iC), toL_xCoM_Resp_Norm2RH(iC), toL_xCoM_Resp_Norm2LL(iC)...
        ,toL_xCoM_DevAtDSend_mm(iC), toL_xCoM_DevAtDSend_Norm2RH(iC), toL_xCoM_DevAtDSend_Norm2LL(iC)} ...
        ,Prev2RightMoSTimeBetween_sec,Prev2LeftMoSTimeBetween_sec...
        ,toL_CoP_Dev_mm(iC),toL_CoP_Dev_Norm2RH(iC),toL_CoP_Dev_Norm2LL(iC)...
        ,toL_DiagRespTime_s(iC),toL_DiagRespTime_Norm(iC)...
        ,toL_PawY_F_positionAtContact_Dev_mm(iC),toL_PawY_F_positionAtContact_Dev_Norm2RH(iC),toL_PawY_F_positionAtContact_Dev_Norm2LL(iC)]...
        ,'VariableNames',TVars);

    T = [T;T0];
end

% ---- variables used by the scripts after this code
Out = struct();
Out.CoMmeanAcrossBlock_mm = CoMmeanAcrossBlock_mm; Out.CoPmaxsMeanAcrossBlock_mm = CoPmaxsMeanAcrossBlock_mm; Out.CoPminsMeanAcrossBlock_mm = CoPminsMeanAcrossBlock_mm;
Out.LDoubleSupportEnd = LDoubleSupportEnd; Out.LDoubleSupportStart = LDoubleSupportStart; Out.LDoubleSupportType = LDoubleSupportType;
Out.RDoubleSupportEnd = RDoubleSupportEnd; Out.RDoubleSupportStart = RDoubleSupportStart; Out.RDoubleSupportType = RDoubleSupportType;
Out.eCycles = eCycles; Out.mean_yPaw_at_LF_PowContact = mean_yPaw_at_LF_PowContact; Out.mean_yPaw_at_RF_PowContact = mean_yPaw_at_RF_PowContact;

end
