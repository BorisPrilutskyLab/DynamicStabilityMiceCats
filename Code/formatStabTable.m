function T3 = formatStabTable(StartFrom_Var,T3)
T3Vars = T3.Properties.VariableNames;
Vars4Format6 = T3Vars(contains(T3Vars,'J'));
for iVar = 1:length(Vars4Format6)
    VarName = Vars4Format6{iVar};
    T3.(VarName) = num2str(T3.(VarName),'%.6f');
end

Nformat3 = StartFrom_Var:length(T3Vars);
Nformat3 = Nformat3(~contains(T3Vars(StartFrom_Var:end),'Frame')&...
    ~contains(T3Vars(StartFrom_Var:end),'Type')&...
    ~contains(T3Vars(StartFrom_Var:end),'TowardsTo'));

for iVar = Nformat3
    VarName = T3Vars{iVar};
    T3.(VarName) = num2str(T3.(VarName),'%.3f');
end