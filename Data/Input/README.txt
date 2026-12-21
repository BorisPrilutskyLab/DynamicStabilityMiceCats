Data\Input - input data
=======================
Mice\ is in the repository; the cat files are not and must be put in Cats\.

  Data\Input\Mice\      (in the repository, 28 MB)
      CommonData.mat
      DataM1D20220422.mat
      DataM2D20220419.mat
      DataM3D20220420.mat
      DataM4D20220422.mat
      DataM5D20220421.mat
  These are reduced files: the used trials and variables of each mouse, taken from the
  full recordings (2.0 GB, not in the repository) by Code\MakeReducedMouseInput.m.
  GaitEvensTM_Mice7 reads them as they are.

  Data\Input\Cats\      (not in the repository, 68 MB)
      TCatMassLen1.txt
      MO_DATA.xlsx, NO_DATA.xlsx, TA_DATA.xlsx, WE_DATA.xlsx
      MO_7-30-15a01.xls, NO_12-14-1502.xls, TA_1-22-1508.xls, WE_12-14-1502.xls

Without the cat files readCatData18 stops with the message 'Input folder not found'.
GaitEvensTM_Mice7 can be run as it is. UniteToward2Sides3wCats needs only the tables in
Data\Output, which are in the repository, so it can be run as it is.
