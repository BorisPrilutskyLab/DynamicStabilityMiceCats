function [T_RHJ, TRHVert] = GetRHCycleRows(In)
% GetRHCycleRows (Paper1, 12/18/2026) - right-hindlimb cycles of one range of a trial: the
% rows of the joint-angle table (T_RHJ) and of the stick-figure table (TRHVert). The code is
% the right-hindlimb cycle loop that GaitEvensTM_Mice7 and readCatData18 both had; nothing
% in the calculation is changed.
% A cycle is from one lift-off to the next (swing, then stance). For each cycle: cycle and
% stance time, duty factor, marker positions resampled to L_sp points (cycle and stance),
% leg length and leg angle (first to second marker of LegJoints), and for each joint the
% maxima and minima in swing and stance, angle at paw contact, yield and rebound - from the
% frames and from the resampled angles.
%
% In - structure:
%   ePC2        lift-off frames of the right hindlimb in the range (ends of stance)
%   sPC2        paw-contact frames between them (starts of stance)
%   RangeStart  first frame of the range in the trial (range2(1))
%   TrialEnds   lift-off frames of the right hindlimb in the trial (for the cycle number)
%   Fs          sampling frequency, Hz;   L_sp - number of points of a resampled cycle
%   TVert       table of marker coordinates of the trial, variables <Marker>_X, <Marker>_Z
%   VertToMm    factor that makes TVert mm (10 for mice: cm, 1 for cats: mm)
%   LegJoints   {proximal, distal} marker names for leg length ({'Hip','MTP'}, {'RHIP','RMTP'})
%   JointAngles joint angles, one row per frame, one column per name of JointNames
%   JointRowOffset  row of JointAngles = frame of the range + this number
%               (mice: range2(1)-1, angles of the whole trial; cats: 0, angles of the range)
%   JointNames  names of the joints (columns of JointAngles)
%   Id          cell row with the first columns of both tables
%               (mice {Condition,Mouse,Date,Block,SubBlock}, cats {Cat,Date,Block})
%   TRHJVars, TRHVars   column names of T_RHJ and TRHVert
% T_RHJ   - one row per cycle and joint;  TRHVert - one row per cycle
%           ([] if the range has no whole cycle)

% ---- input
ePC2_RH = In.ePC2; sPC2_RH = In.sPC2; Fs = In.Fs; L_sp = In.L_sp;
TVert = In.TVert; TVertVars = TVert.Properties.VariableNames;
RHJointAngles = In.JointAngles; JointNames = In.JointNames;
RangeOffset = In.RangeStart - 1;
nCyc2_RH = length(ePC2_RH)-1; %number of cycles of RH
T_RHJ = []; TRHVert = [];

% ---- loop over the cycles of the right hindlimb (lift-off to lift-off)
for iCyc2_RH = 1:nCyc2_RH
    % frames in the trial: the lift-off that starts the cycle, the paw contact, the lift-off that ends it
    StartFrame = ePC2_RH(iCyc2_RH)+RangeOffset;
    PCFrame = sPC2_RH(iCyc2_RH)+RangeOffset;
    EndFrame = ePC2_RH(iCyc2_RH+1)+RangeOffset;

    % gCycleRH - number of the cycle in the trial; iCyc2_RH - its number in the range
    gCycleRH = find(In.TrialEnds == (ePC2_RH(iCyc2_RH) + RangeOffset));

    % frames of the cycle (counted in the range) and L_sp points evenly spread over them, for resampling
    x_raw = ePC2_RH(iCyc2_RH):ePC2_RH(iCyc2_RH+1);
    x_sp = linspace(ePC2_RH(iCyc2_RH),ePC2_RH(iCyc2_RH+1),L_sp);

    % cycle time, stance time (s) and duty factor
    CycTimeRH = (ePC2_RH(iCyc2_RH+1)-ePC2_RH(iCyc2_RH))/Fs;
    StTimeRH = (ePC2_RH(iCyc2_RH+1)-sPC2_RH(iCyc2_RH))/Fs;
    DF = StTimeRH/CycTimeRH;
    % frames and resampling points of the stance (paw contact to lift-off)
    x_rawST = sPC2_RH(iCyc2_RH):ePC2_RH(iCyc2_RH+1);
    x_spST = linspace(sPC2_RH(iCyc2_RH),ePC2_RH(iCyc2_RH+1),L_sp);

    % and of the swing (lift-off to paw contact)
    x_rawSW = ePC2_RH(iCyc2_RH):sPC2_RH(iCyc2_RH);
    x_spSW = linspace(ePC2_RH(iCyc2_RH),sPC2_RH(iCyc2_RH),L_sp);

    % marker positions resampled by a spline to L_sp points over the cycle and over the stance, mm
    % (for the stick figures)
    TVertCyc_mm = table();
    TVertST_mm = table();
    for iVertXZ = 1:length(TVertVars)
        OneVert_mm = TVert{x_raw+RangeOffset,iVertXZ}*In.VertToMm;
        OneVert_SP = spline(x_raw,OneVert_mm,x_sp)';
        TVertCyc_mm = addvars(TVertCyc_mm,OneVert_SP,'NewVariableNames',TVertVars(iVertXZ));

        OneVertST_mm = TVert{x_rawST+RangeOffset,iVertXZ}*In.VertToMm;
        OneVertST_SP = spline(x_rawST,OneVertST_mm,x_spST)';
        TVertST_mm = addvars(TVertST_mm,OneVertST_SP,'NewVariableNames',TVertVars(iVertXZ));

    end
    % leg length (distance between the two markers of LegJoints) and leg angle at each resampled
    % point of the cycle
    Joints4LegLength = In.LegJoints;
    Points = nan(2,2);
    LegLengthCyc = nan(L_sp,1);
    LegAngleCyc = nan(L_sp,1);
    ant_post = nan(L_sp,1);
    for iFrame = 1:L_sp
        Points(1,1) = TVertCyc_mm{iFrame,contains(TVertVars,Joints4LegLength(1))...
            &contains(TVertVars,'_X')};
        Points(1,2) = TVertCyc_mm{iFrame,contains(TVertVars,Joints4LegLength(1))...
            &contains(TVertVars,'_Z')};
        Points(2,1) = TVertCyc_mm{iFrame,contains(TVertVars,Joints4LegLength(2))...
            &contains(TVertVars,'_X')};
        Points(2,2) = TVertCyc_mm{iFrame,contains(TVertVars,Joints4LegLength(2))...
            &contains(TVertVars,'_Z')};

        LegLengthCyc(iFrame,1) = norm(Points(1,:)  - Points(2,:));

        % n1 - unit vector from the distal to the proximal marker, n2 - unit vector along -x;
        % leg angle - the angle between them, deg; ant_post - the determinant of [n2; n1]
        n1 = (Points(1,:) - Points(2,:)) / LegLengthCyc(iFrame,1);
        n2 = [-1,0];
        ant_post1 = det([n2; n1]);

        LegAngleCyc0 = atan2(norm(det([n2; n1])), dot(n1, n2));

        LegAngleCyc(iFrame,1) =  rad2deg(LegAngleCyc0);
        ant_post(iFrame,1) = ant_post1;
    end

    LegLengthCyc_mm = LegLengthCyc;
    LegAngleCyc_deg = LegAngleCyc;

    % extremes over the cycle
    MinLegLength = min(LegLengthCyc);
    MaxLegLength = max(LegLengthCyc);

    MinLegAngle = min(LegAngleCyc);
    MaxLegAngle = max(LegAngleCyc);

    % ---- joint angles of the cycle, of its swing and of its stance: one row of T_RHJ for each joint
    JointAnglesCycle = [];
    JointAnglesSwing = [];
    JointAnglesStance = [];

    for iJoint = 1:numel(JointNames)
        % angle at the frames of the cycle, the swing and the stance, and resampled to L_sp points
        OneJoint = RHJointAngles(x_raw + In.JointRowOffset,iJoint);
        JointName = JointNames{iJoint};
        JointAngle = spline(x_raw,OneJoint,x_sp);

        JointSw = RHJointAngles(x_rawSW + In.JointRowOffset,iJoint);
        JointAngleSW = spline(x_rawSW,JointSw,x_spSW);

        JointSt = RHJointAngles(x_rawST + In.JointRowOffset,iJoint);
        JointAngleST = spline(x_rawST,JointSt,x_spST);

        % from the frames: maximum and minimum in swing and in stance
        JointSwMax = max(JointSw);
        JointSwMin = min(JointSw);

        JointStMax = max(JointSt);
        [JointStMin,JointStMinLocation] = min(JointSt);

        % angle at paw contact; yield - decrease from paw contact to the minimum in stance;
        % rebound - increase from that minimum to the largest angle after it in stance
        AngleAtPC = JointSt(1);
        Yield = AngleAtPC - JointStMin;
        [JointStMaxAfterMin,JointStMaxAfterMinLocation] = max(JointSt(JointStMinLocation:end)); %#ok<ASGLU>
        ReBound = JointStMaxAfterMin - JointStMin;

        % the same from the resampled angles (names ending with Sp)
        JointSwMaxSp = max(JointAngleSW);
        JointSwMinSp = min(JointAngleSW);

        JointStMaxSp = max(JointAngleST);
        [JointStMinSp,JointStMinLocationSp] = min(JointAngleST);

        AngleAtPCSp = JointAngleST(1);
        YieldSp = AngleAtPCSp - JointStMinSp;
        [JointStMaxAfterMinSp,JointStMaxAfterMinLocationSp] = max(JointAngleST(JointStMinLocationSp:end)); %#ok<ASGLU>
        ReBoundSp = JointStMaxAfterMinSp - JointStMinSp;

        % row of the joint-angle table
        T0_RH = cell2table([In.Id,{iCyc2_RH,gCycleRH,JointName,...
            JointSwMax,JointSwMin,JointStMax,JointStMin,...
            AngleAtPC,Yield,ReBound,...
            JointSwMaxSp,JointSwMinSp,JointStMaxSp,JointStMinSp,...
            AngleAtPCSp,YieldSp,ReBoundSp,...
            CycTimeRH,StTimeRH,DF,JointAngle}],'VariableNames',In.TRHJVars);
        T_RHJ = [T_RHJ;T0_RH]; %#ok<AGROW>

        % resampled angles of all joints, one column for each joint
        JointAnglesCycle = [JointAnglesCycle,JointAngle']; %#ok<AGROW>
        JointAnglesSwing = [JointAnglesSwing,JointAngleSW']; %#ok<AGROW>
        JointAnglesStance = [JointAnglesStance,JointAngleST']; %#ok<AGROW>
    end

    % ---- row of the stick-figure table; the tables of resampled joint angles and marker positions
    % are stored inside the row
    T_RHJA_Cycle = array2table(JointAnglesCycle,'VariableNames',JointNames);
    T_RHJA_Swing = array2table(JointAnglesSwing,'VariableNames',JointNames);
    T_RHJA_Stance = array2table(JointAnglesStance,'VariableNames',JointNames);

    TRHVert0 = cell2table([In.Id,{iCyc2_RH,gCycleRH ...
        ,CycTimeRH,DF,StartFrame, PCFrame,EndFrame...
        ,MinLegLength,MaxLegLength...
        ,MinLegAngle,MaxLegAngle,TVertST_mm...
        ,TVertCyc_mm,LegLengthCyc_mm,LegAngleCyc_deg,ant_post...
        ,T_RHJA_Cycle,T_RHJA_Swing,T_RHJA_Stance}],'VariableNames',In.TRHVars);
    TRHVert = [TRHVert;TRHVert0]; %#ok<AGROW>
end
end
