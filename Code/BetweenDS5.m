function C_out = BetweenDS5( ...
    iCycle,ThisSideDoubleSupportStarts,ThisSideDoubleSupportEnds, ...
    OtherSideDoubleSupportStarts,OtherSideDoubleSupportEnds, ...
    Side,PawY_HThisSide,PawY_FThisSide, ...
    PawY_HOtherSide,PawY_FOtherSide,range2,OtherSideFPowContact_frame1,Fs, ...
    CycTime,RHmeanLengthAtStanceCyc_mm,g,IpsiHPawOffFrame,xCoMY,vCoMY, ...
    IpsiFPawOffFrame,Mass_kg,LegLength_mm,CoMY,CoP,HipHeightAtStanceCyc_mm,...
    CoMmeanAcrossBlock_mm,CoPextremumsMeanAcrossBlock_mm,...
    CoPmeanExtremMeanAcrossBlock_mm,mean_yPaw_at_OtherSideF_PowContact,mm)


%------------------------------------------------------------
% Constants & helpers
NumVars = 81;
% 10 for cm-> mm; 1 for mm input data
m  = 0.001;
LT = RHmeanLengthAtStanceCyc_mm/CycTime;
FrNorm = sqrt(g*m*RHmeanLengthAtStanceCyc_mm);

% Side‑dependent behavior
if Side == 'R'
    SignD = -1;
    extremaFun = @max;
else
    SignD = 1;
    extremaFun = @min;
end

%------------------------------------------------------------
% DS frames
ThisStart = ThisSideDoubleSupportStarts(iCycle);
ThisEnd   = ThisSideDoubleSupportEnds(iCycle);

OtherStart = OtherSideDoubleSupportStarts( ...
    find(OtherSideDoubleSupportStarts > ThisEnd,1,'first'));
if ~isempty(OtherStart)
    OtherEnd   = OtherSideDoubleSupportEnds( ...
        find(OtherSideDoubleSupportEnds >= OtherStart,1,'first'));
end
if isempty(OtherStart) || isempty(ThisEnd)
    warning('NaN data: Side=%s iCycle=%d',Side,iCycle)
    C_out = num2cell(nan(1,NumVars));


    return
end

betweenDS = ThisEnd:OtherStart; %frames between DS only
betweenDSwithDS = ThisStart:OtherEnd;%including DS
%------------------------------------------------------------
% State 1 (end of first DS)  variables
CoMY_state1 = CoMY(ThisEnd);
CoP_state1  = CoP(ThisEnd);
CoP_resp1  = CoP(OtherStart);

[~,pkxCoMloc] = extremaFun(xCoMY(betweenDSwithDS));

StabXCoMPeakFrame = ThisStart + pkxCoMloc - 1;
StabTimeBetween  = (OtherStart-StabXCoMPeakFrame)/Fs;

vCoMY_max = -mm*SignD*extremaFun(vCoMY(betweenDS)); %always > 0

%------------------------------------------------------------
% Margins of Stability
MoS_mm      = mm*SignD*(xCoMY(StabXCoMPeakFrame)-CoP(OtherStart)); %always > 0
MoS_Norm2RH = MoS_mm/RHmeanLengthAtStanceCyc_mm;
MoS_Norm2LL = MoS_mm/LegLength_mm;

%------------------------------------------------------------
% Distances
Dist_State_z = mm*SignD*(CoP_state1-CoMY_state1); %between CoM and CoP at state1
Dist_Resp_z  = mm*SignD*(CoMY_state1-CoP_resp1);

Dist_State_H = mm*SignD*(PawY_HThisSide(ThisEnd)-CoMY_state1);
Dist_State_F = mm*SignD*(PawY_FThisSide(ThisEnd)-CoMY_state1);
Dist_Resp_H  = mm*SignD*(CoMY_state1-PawY_HOtherSide(ThisEnd)); %at other side H paw contact(same as end of this DS) 
Dist_Resp_F  = mm*SignD*(CoMY_state1-PawY_FOtherSide(OtherSideFPowContact_frame1-range2(1)+1));%at other side F paw contact

%------------------------------------------------------------
% Velocities
vCoMY_state = -mm*SignD*vCoMY(ThisEnd);

%------------------------------------------------------------
% Timing
%time of other side F paw contact from end of DS (state1)
T_ContraF = (OtherSideFPowContact_frame1-range2(1)+1-ThisEnd)/Fs;
%time between two DS phases, IpsiF off is the same as new DS start
T_IpsiF   = (OtherStart-ThisEnd)/Fs;

%------------------------------------------------------------
% Normalizations (compact)
NormRH = @(x) x/RHmeanLengthAtStanceCyc_mm;
NormLL = @(x) x/LegLength_mm;
NormF  = @(x) (m*x)/FrNorm; %FrNorm = sqrt(g*m*RHmeanLengthAtStanceCyc_mm);
NormLT = @(x) x/LT; %LT = RHmeanLengthAtStanceCyc_mm/CycTime;

%------------------------------------------------------------
% Diagonal double support phase

Other_IpsiH = IpsiHPawOffFrame - range2(1) + 1;% beginning of diagonal DS
Other_ContraF = OtherSideFPowContact_frame1 - range2(1) + 1;%end of diagonal DS
DiagFrame = round((Other_IpsiH + Other_ContraF)/2); %middle frame, new state

CoMTarget = CoPmeanExtremMeanAcrossBlock_mm/mm;%(CoP_state1+CoP_resp1)/2;
CoMDiag   = CoMY(DiagFrame);
xCoMDiag  = xCoMY(DiagFrame);
xCoMDSend = xCoMY(ThisEnd);

CoM_Dev   = -mm*SignD*(CoMDiag-CoMTarget); % positive if overshoot
xCoM_Dev  = -mm*SignD*(xCoMDiag-CoMTarget);
xCoM_DS   = -mm*SignD*(xCoMDSend-CoMTarget);
vCoM_diag = -mm*SignD*vCoMY(DiagFrame);%always > 0


CoPTarget = CoPextremumsMeanAcrossBlock_mm/mm;
CoP_Extr = extremaFun(CoP(OtherStart:OtherEnd));
CoP_Dev = -mm*SignD*(CoP_Extr - CoPTarget);% positive if overshoot
CoMTarget2 = CoMmeanAcrossBlock_mm/mm;% another target
CoM_Dev2   = -mm*SignD*(CoMDiag-CoMTarget2);% positive if overshoot

PawY_FOtherSide_Dev = -mm*SignD*(PawY_FOtherSide(Other_ContraF) - mean_yPaw_at_OtherSideF_PowContact);% positive if overshoot

%------------------------------------------------------------
% Response
if isnan(IpsiFPawOffFrame)
    RespVars = nan(1,9);
else
    f = IpsiFPawOffFrame-range2(1)+1; %OtherSideDoubleSupportStart
    CoM_AtNewDS = CoMY(f);
    xCoM_AtNewDS = xCoMY(f);
    Dist_CoM_CoP_new = mm*SignD*(CoM_AtNewDS-CoP_resp1);%always > 0
    Dist_xCoM_CoP_new = mm*SignD*(xCoM_AtNewDS-CoP_resp1);%always > 0
    RespVars = [ ...
        f, ...
        (f-DiagFrame)/Fs, ...
        CoM_AtNewDS, ...
        CoP_resp1, ...
        Dist_CoM_CoP_new, ...
        xCoM_AtNewDS, ...
        Dist_xCoM_CoP_new,...
        Mass_kg*g*Dist_CoM_CoP_new,...
        (Other_ContraF -DiagFrame)/Fs]; % time from middle of diag phase to the end of diag phase
end
     StepWidth = mm*SignD*(CoP_state1-CoP_resp1);%always > 0
if StepWidth<0
    disp('BetweenDS4, StepWidth<0, check')
end

%------------------------------------------------------------
% Output vector (UNCHANGED ORDER, NumVars elements)
D_out = [ ...
    Dist_State_z,Dist_Resp_z,NormRH(Dist_State_z),NormRH(Dist_Resp_z), ...%4
    vCoMY_state,vCoMY_max,NormF(vCoMY_state),NormF(vCoMY_max), ...%8
    NormLT(vCoMY_state),NormLT(vCoMY_max), ...%10
    Dist_State_H,Dist_State_F,Dist_Resp_H,Dist_Resp_F, ...%14
    NormRH(Dist_State_H),NormRH(Dist_State_F), ...
    NormRH(Dist_Resp_H),NormRH(Dist_Resp_F), ...%18
    T_ContraF,T_IpsiF,T_ContraF/CycTime,T_IpsiF/CycTime, ...%22
    DiagFrame,CoMTarget,CoMDiag,xCoMDiag,xCoMDSend, ...%27
    CoM_Dev,CoM_Dev2,xCoM_Dev,xCoM_DS,...
    CoP_Dev,PawY_FOtherSide_Dev,...
    vCoM_diag, ...
    RespVars,RespVars(9)/CycTime, ...%resp time to end of diag phase
    CoM_Dev/StepWidth,CoM_Dev2/StepWidth, ...
    NormRH(CoM_Dev),NormRH(CoM_Dev2),NormRH(xCoM_Dev),NormRH(xCoM_DS), ...
    NormRH(CoP_Dev),NormRH(PawY_FOtherSide_Dev),...
    NormLL(CoM_Dev),NormLL(CoM_Dev2),NormLL(xCoM_Dev),NormLL(xCoM_DS), ...
    NormLL(CoP_Dev),NormLL(PawY_FOtherSide_Dev),...
    NormF(vCoM_diag),NormLT(vCoM_diag),RespVars(2)/CycTime, ...
    NormRH(RespVars(5)),NormRH(RespVars(7)), ...
    NormLL(RespVars(5)),NormLL(RespVars(7)), ...%Dist_CoM_CoP_new used for moments norm since its Mom/weight
    NormRH(RespVars(5)),NormLL(RespVars(5)),RespVars(5)/HipHeightAtStanceCyc_mm, ...
    ThisEnd,Other_ContraF,mm*CoP_state1,mm*CoMY_state1,Dist_State_z, ...
    mm*PawY_FOtherSide(Other_ContraF),Dist_Resp_F, ...
    MoS_mm,MoS_Norm2RH,MoS_Norm2LL, ...
    StabXCoMPeakFrame,OtherStart,StabTimeBetween...
    ];
  % deviation of Position Other_ContraF with respect to mean of it
  % similar to CoP_dev but for one paw, F at the end of diag phase
C_out = num2cell(D_out);
end
