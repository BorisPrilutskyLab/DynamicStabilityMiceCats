function [T3, T3Clean] = FinishStabTable(T, g, AnimalName)
% FinishStabTable (Paper1, 12/18/2026) - the last step of the stability table, the same for
% mice (GaitEvensTM_Mice7) and cats (readCatData18): adds the normalized columns, puts the
% first columns in order, adds the column Animal. The code is the one both scripts had at
% their end; nothing in the calculation is changed.
%   T          table with one row per RF cycle, as built by GetRFCycleRows
%   g          9.81 m/s^2
%   AnimalName 'Mouse' or 'Cat' (column Animal)
%   T3         the finished table, all cycles
%   T3Clean    the same without the cycles where the left or the right margin of stability
%              is negative
% Added columns: CycTimeNorm (cycle time / sqrt(hindlimb length / g)), CycTimeNormUsingLL
% (the same with leg length), and _Norm2LL (/ leg length) or _Norm2RH (/ hindlimb length in
% stance of the cycle) of the distances, ranges, stride and step lengths and step widths.

T2 = T;

% ---- cycle time divided by t0 = sqrt(l/g), l - mean hindlimb length in stance of the cycle, m
t0 = sqrt(0.001*T2.RHmeanLengthAtStanceCyc_mm/g);
CycTimeNorm = T2.CycTime./t0;
T2 = addvars(T2,CycTimeNorm,'After','DF');

% the same with the leg length (sum of the segment lengths)
t0_LL = sqrt(0.001*T2.LegLength_mm/g);
CycTimeNormUsingLL = T2.CycTime./t0_LL;
T2 = addvars(T2,CycTimeNormUsingLL,'After','CycTimeNorm');

% ---- distances at the state and at the response divided by the leg length: for the mean of the
% two paws of a side (zL, zR), then for the hind and the fore paw separately; each new column is
% put after its Norm2RH column
Dist_State_zL_R_Norm2LL = T2.Dist_State_zL_R_mm./T2.LegLength_mm;
T2 = addvars(T2,Dist_State_zL_R_Norm2LL,'After','Dist_State_zL_R_Norm2RH');

Dist_State_zR_L_Norm2LL = T2.Dist_State_zR_L_mm./T2.LegLength_mm;
T2 = addvars(T2,Dist_State_zR_L_Norm2LL,'After','Dist_State_zR_L_Norm2RH');

Dist_Resp_zR_R_Norm2LL = T2.Dist_Resp_zR_R_mm./T2.LegLength_mm;
T2 = addvars(T2,Dist_Resp_zR_R_Norm2LL,'After','Dist_Resp_zR_R_Norm2RH');

Dist_Resp_zL_L_Norm2LL = T2.Dist_Resp_zL_L_mm./T2.LegLength_mm;
T2 = addvars(T2,Dist_Resp_zL_L_Norm2LL,'After','Dist_Resp_zL_L_Norm2RH');

Dist_State_HL_R_Norm2LL = T2.Dist_State_HL_R_mm./T2.LegLength_mm;
T2 = addvars(T2,Dist_State_HL_R_Norm2LL,'After','Dist_State_HL_R_Norm2RH');

Dist_State_FL_R_Norm2LL = T2.Dist_State_FL_R_mm./T2.LegLength_mm;
T2 = addvars(T2,Dist_State_FL_R_Norm2LL,'After','Dist_State_FL_R_Norm2RH');

Dist_Resp_HR_R_Norm2LL = T2.Dist_Resp_HR_R_mm./T2.LegLength_mm;
T2 = addvars(T2,Dist_Resp_HR_R_Norm2LL,'After','Dist_Resp_HR_R_Norm2RH');

Dist_Resp_FR_R_Norm2LL = T2.Dist_Resp_FR_R_mm./T2.LegLength_mm;
T2 = addvars(T2,Dist_Resp_FR_R_Norm2LL,'After','Dist_Resp_FR_R_Norm2RH');
Dist_State_HR_L_Norm2LL = T2.Dist_State_HR_L_mm./T2.LegLength_mm;
T2 = addvars(T2,Dist_State_HR_L_Norm2LL,'After','Dist_State_HR_L_Norm2RH');

Dist_State_FR_L_Norm2LL = T2.Dist_State_FR_L_mm./T2.LegLength_mm;
T2 = addvars(T2,Dist_State_FR_L_Norm2LL,'After','Dist_State_FR_L_Norm2RH');

Dist_Resp_HL_L_Norm2LL = T2.Dist_Resp_HL_L_mm./T2.LegLength_mm;
T2 = addvars(T2,Dist_Resp_HL_L_Norm2LL,'After','Dist_Resp_HL_L_Norm2RH');

Dist_Resp_FL_L_Norm2LL = T2.Dist_Resp_FL_L_mm./T2.LegLength_mm;
T2 = addvars(T2,Dist_Resp_FL_L_Norm2LL,'After','Dist_Resp_FL_L_Norm2RH');

% ---- ranges of CoM, CoP and xCoM divided by the leg length
CoMRangesNorm2LL = T2.CoMRange_mm./T2.LegLength_mm;
T2 = addvars(T2,CoMRangesNorm2LL,'After','CoMRangesNorm2RH');

CoPRangesNorm2LL = T2.CoPRange_mm./T2.LegLength_mm;
T2 = addvars(T2,CoPRangesNorm2LL,'After','CoPRangesNorm2RH');

xCoMRangesNorm2LL = T2.xCoMRange_mm./T2.LegLength_mm;
T2 = addvars(T2,xCoMRangesNorm2LL,'After','xCoMRangesNorm2RH');

% ---- stride and step lengths divided by the hindlimb length in stance of the cycle (Norm2RH)
% and by the leg length (Norm2LL)
RFStrideLength_Norm2RH = T2.RFStrideLength_mm./T2.RHmeanLengthAtStanceCyc_mm;
T2 = addvars(T2,RFStrideLength_Norm2RH,'After','RFStrideLength_mm');

RFStrideLength_Norm2LL = T2.RFStrideLength_mm./T2.LegLength_mm;
T2 = addvars(T2,RFStrideLength_Norm2LL,'After','RFStrideLength_Norm2RH');

RHStrideLength_Norm2RH = T2.RHStrideLength_mm./T2.RHmeanLengthAtStanceCyc_mm;
T2 = addvars(T2,RHStrideLength_Norm2RH,'After','RHStrideLength_mm');

RHStrideLength_Norm2LL = T2.RHStrideLength_mm./T2.LegLength_mm;
T2 = addvars(T2,RHStrideLength_Norm2LL,'After','RHStrideLength_Norm2RH');

FStepLength_Norm2RH = T2.FStepLength_mm./T2.RHmeanLengthAtStanceCyc_mm;
T2 = addvars(T2,FStepLength_Norm2RH,'After','FStepLength_mm');

FStepLength_Norm2LL = T2.FStepLength_mm./T2.LegLength_mm;
T2 = addvars(T2,FStepLength_Norm2LL,'After','FStepLength_Norm2RH');

HStepLength_Norm2RH = T2.HStepLength_mm./T2.RHmeanLengthAtStanceCyc_mm;
T2 = addvars(T2,HStepLength_Norm2RH,'After','HStepLength_mm');

HStepLength_Norm2LL = T2.HStepLength_mm./T2.LegLength_mm;
T2 = addvars(T2,HStepLength_Norm2LL,'After','HStepLength_Norm2RH');

% ---- step widths divided by the leg length
StepWDiagHRFL_Norm2LL = T2.StepWDiagHRFL_mm./T2.LegLength_mm;
T2 = addvars(T2,StepWDiagHRFL_Norm2LL,'After','StepWDiagHRFLNorm2RH');

StepWDiagHLFR_Norm2LL = T2.StepWDiagHLFR_mm./T2.LegLength_mm;
T2 = addvars(T2,StepWDiagHLFR_Norm2LL,'After','StepWDiagHLFRNorm2RH');

StepWH_Norm2LL = T2.StepWH_mm./T2.LegLength_mm;
T2 = addvars(T2,StepWH_Norm2LL,'After','StepWHNorm2RH');

StepWF_Norm2LL = T2.StepWF_mm./T2.LegLength_mm;
T2 = addvars(T2,StepWF_Norm2LL,'After','StepWFNorm2RH');

% ---- order of the first columns: Subject is moved next to Block, with Disturbance and Platform
% before it; the column Animal is put first
TMouse2 = movevars(T2,'Subject','Before','Block');
TMouse3 = movevars(TMouse2,'Disturbance','Before','Subject');
TMouse4 = movevars(TMouse3,'Platform','Before','Subject');
Animal = repmat({AnimalName},height(TMouse4),1);

T3 = addvars(TMouse4,Animal,'Before','Condition');
% the date is kept in cells (it is a number for mice and text for cats), so the mouse and cat
% tables can be stacked
if ~iscell(T3.Date)
    T3.Date= num2cell(T3.Date);
end

% cycles with negative margin of stability are left out
T3Clean = T3;
T3Clean(T3Clean.MoSLeft_mm<0,:) = [];
T3Clean(T3Clean.MoSRight_mm<0,:) = [];
end
