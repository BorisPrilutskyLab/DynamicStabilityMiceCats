Data\Input - raw input data (not in this repository)
====================================================
The raw data are not stored in the repository: the mouse files are 264-512 MB each
(2.0 GB in all), more than GitHub accepts. To run the scripts, put the files here:

  Data\Input\New WT mouse data treadmill-perturbations\mat\
      CommonData.mat
      DataM1D20220422.mat
      DataM2D20220419.mat
      DataM3D20220420.mat
      DataM4D20220422.mat
      DataM5D20220421.mat

  Data\Input\Cats\
      TCatMassLen1.txt
      MO_DATA.xlsx, NO_DATA.xlsx, TA_DATA.xlsx, WE_DATA.xlsx
      MO_7-30-15a01.xls, NO_12-14-1502.xls, TA_1-22-1508.xls, WE_12-14-1502.xls

Without them GaitEvensTM_Mice7 and readCatData18 stop with the message
'Input folder not found'. UniteToward2Sides3wCats needs only the tables in
Data\Output, which are in the repository, so it can be run as it is.
