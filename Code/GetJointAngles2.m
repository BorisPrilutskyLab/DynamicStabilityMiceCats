function [RHJointAngles,ant_post,L_24_atMax,MaxDistanceM2_M4,KneeData] = GetJointAngles2(UsedsDataS,SaggitalNames...
    ,SaggitalVars,Segments,SegmentsLengths,M3MaxAngle,units)
% Calculates Joint Angles of RH, UsedsDataS - Joints center 2D coordinates,
% SaggitalNames - 'Cr','Hip','Kn','Ank','MTP','Toe',
% Segments - {'Crest','Thigh','Shank','Paw','Toe'}
% OR
% SaggitalNames - {'RIC'}    {'RHIP'}    {'RKNE'}    {'RANK'}    {'RMTP'}    {'RHT'}
% Segments - {'Thigh_L,m'}    {'Shank_L,m'}    {'Tarsals_L,m'}

NJoints = length(SaggitalVars)-2;

OrientAngles = repmat({'Anterior'},1,NJoints);

if any(ismember(SaggitalVars,'Kn'))
    KneeID = find(ismember(SaggitalVars,'Kn'))-1;
    ThighName ='Thigh';%Segments
    ShankName = 'Shank';
    HipName = 'Hip';%SaggitalNames
    AnkName = 'Ank';
    xName = 'x';
    zName = 'y';
end
if any(contains(SaggitalVars,'KNE'))
    KneeID = find(contains(SaggitalVars,'KNE'))-1;
    ThighName ='Thigh_L,m';%Segments
    ShankName = 'Shank_L,m';
    HipName = 'HIP';%SaggitalNames
    AnkName = 'ANK';
    xName = 'X';
    zName = 'Z';
end

OrientAngles{KneeID} ='Posterior';

[L,~] = size(UsedsDataS);
RHJointAngles = nan(L,NJoints);

ant_post = nan(L,NJoints);% positive if angle calculated as posterior, negative otherwise

% start Knee recalc prep
L_24_Knee = nan(L,1); %'hip-ankle' length
LUpper = SegmentsLengths(ismember(Segments,ThighName));
LLower = SegmentsLengths(ismember(Segments,ShankName));

% Max possible theoretical lengths
L_24_atMax = sqrt(LUpper^2+LLower^2-2*LUpper*LLower*cosd(M3MaxAngle));%LUpper+LLower

% vector from 'Ank' to 'Hip'
V_24 = UsedsDataS(:,contains(SaggitalNames,HipName))-UsedsDataS(:,contains(SaggitalNames,AnkName));
L_V_24 = nan(1,L); % length of vector from 'Ank' to 'Hip'
for iFrame= 1:L
    L_V_24(iFrame) = norm(V_24(iFrame,:));
end
% max distance between markers 'Hip' and 'Ank'
MaxDistanceM2_M4 = max(L_V_24); %3D
if L_24_atMax <= MaxDistanceM2_M4 % need to increase segments lengths
    dL24 = MaxDistanceM2_M4 - L_24_atMax;
else
    dL24 = 0;
end
if dL24>0
    dLUpper = dL24*LUpper/L_24_atMax;
    dLLower = dL24*LLower/L_24_atMax;
    LUpper = LUpper+dLUpper;
    LLower = LLower+dLLower;
    disp(strcat(' Segments length were increased by = ',num2str(dL24/L_24_atMax)))
end
KneeData = zeros(L,2); % recalculated knee 2D coordinates 
%end Knee recalc prep

for iFrame = 1:L
    for iJoint = 1:NJoints
        Points = nan(3,2);
        for iPoint = 1:3
            x0 = UsedsDataS(iFrame,contains(SaggitalNames,SaggitalVars{iJoint+iPoint-1})&contains(SaggitalNames,xName));
            y0 = UsedsDataS(iFrame,contains(SaggitalNames,SaggitalVars{iJoint+iPoint-1})&contains(SaggitalNames,zName));
            Points(iPoint,:) = [x0, y0];
        end

        % Normalized vectors
        n1 = (Points(3,:) - Points(2,:)) / norm(Points(3,:)  - Points(2,:)); %from knee to ank
        n2 = (Points(1,:) - Points(2,:)) / norm(Points(1,:) - Points(2,:)); % from knee to hip
        ant_post1 = det([n2; n1]);
        RHJointAngle = atan2(norm(det([n2; n1])), dot(n1, n2));
        %for 3D use  atan2(norm(cross(n1, n2)), dot(n1, n2));

        if ant_post1>0 && ismember(OrientAngles(iJoint),'Anterior')
            RHJointAngle = 2*pi-RHJointAngle;
        end
        ant_post(iFrame,iJoint)  = ant_post1;
        RHJointAngles(iFrame,iJoint) = RHJointAngle;
    end
    % start knee recalc
    iJoint = KneeID; % knee
    % save original knee angle
    RHJointAngles(iFrame,NJoints+1) = RHJointAngles(iFrame,iJoint);
    ant_post(iFrame,NJoints+1)  = ant_post(iFrame,iJoint);

    for iPoint = 1:3
        x0 = UsedsDataS(iFrame,contains(SaggitalNames,SaggitalVars{iJoint+iPoint-1})&contains(SaggitalNames,xName));
        y0 = UsedsDataS(iFrame,contains(SaggitalNames,SaggitalVars{iJoint+iPoint-1})&contains(SaggitalNames,zName));
        Points(iPoint,:) = [x0, y0];
    end

    v3 = Points(3,:) - Points(1,:); % vector from hip to ank
    n3 = norm(v3); %'hip-ankle' length
    L_24_Knee(iFrame,1) = n3;

    if v3(1) == 0 %'hip-ankle' horizontal projection
        t2lcn = pi / 2; % angle of 'hip-ankle' with horizon
    else
        t2lcn = abs(atan(v3(2)/v3(1)));
    end
    if (n3 ^ 2 + LLower ^ 2 - LUpper ^ 2) / (2 * n3 * LLower) > 1
        tn = 0; %acos(1)
    else %angle between 'hip-ankle line' and 'shank'
        tn = acos((n3 ^ 2 + LLower ^ 2 - LUpper ^ 2) / (2 * n3 * LLower));
    end
    if v3(1) > 0 %'hip-ankle line' horizontal projection
        t1n = pi - (t2lcn + tn);
    else
        t1n = t2lcn - tn;% angle of shank' with horizon
    end

    % recalculated knee position
    Points_Knee = Points(1,:) + v3 + LLower * [cos(t1n),sin(t1n)];
    KneeData(iFrame,:) = Points_Knee;
        
    % Normalized vectors
    n1 = (Points(3,:) - Points_Knee) / norm(Points(3,:)  - Points_Knee); %from knee to ank
    n2 = (Points(1,:) - Points_Knee) / norm(Points(1,:) - Points_Knee); % from knee to hip
    ant_post1 = det([n2; n1]);
    RHJointAngle = atan2(norm(det([n2; n1])), dot(n1, n2));
    %for 3D use  atan2(norm(cross(n1, n2)), dot(n1, n2));

    % Knee is posterior so no need to check
    ant_post(iFrame,iJoint)  = ant_post1;
    RHJointAngles(iFrame,iJoint) = RHJointAngle;
    % end knee recalc

end

if strcmp(units,'deg')
    RHJointAngles = rad2deg(RHJointAngles);
end
end