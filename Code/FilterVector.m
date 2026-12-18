function Filtered_Data = FilterVector(data,FCutOff,No,Fs)

%creating filter
hFilt = fdesign.lowpass('N,F3dB',No,FCutOff,Fs);
Butter_Filt = design(hFilt,'butter');
L =  length(data);

%adding extra point to prevent distortion on ends
data3 = [data(L:-1:1);data;data(L:-1:1)];

%filtering forward
DsigForwardFilt = filter(Butter_Filt,data3);

%filtering backward
Filtered_Data3(3*L:-1:1) = filter(Butter_Filt,DsigForwardFilt(3*L:-1:1));

%removing extra points
Filtered_Data = Filtered_Data3(L+1:2*L);