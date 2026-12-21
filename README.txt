Dynamic stability of walking in mice and cats - MATLAB code, data and figures
============================================================================
The code computes measures of lateral dynamic stability (center of pressure, center of
mass, extrapolated center of mass, margin of stability and related measures) for
wild-type mice walking on a treadmill at 0.1 m/s and for cats walking on a treadmill
at 0.4 m/s, writes one table for both animals, and draws a stability plot for each
analysed part of a trial.

1. FOLDERS
----------
  README.txt        this file
  Code\             28 MATLAB files: 3 scripts to run, 24 files they use, and
                    MakeReducedMouseInput (makes the mouse input files)
  Data\Input\       input data, read only
    Mice\           mice: 6 files, 28 MB - the used trials and variables, taken from the
                    full recordings by MakeReducedMouseInput
    Cats\           cats: 9 files, 68 MB. NOT in this repository: see
                    Data\Input\README.txt for the files to put there
  Data\Output\      tables written by the scripts
  Figures\Mice\     stability plots of the mice (PDF and EPS)
  Figures\Cats\     stability plots of the cats (PDF and EPS)

The full recordings of the mice (6 files, 2.0 GB) are not in this folder and are not
read by the three scripts. They are needed only to make the files of Mice again: for
that, put them in Data\Input\New WT mouse data treadmill-perturbations\mat\ and run
MakeReducedMouseInput.

The scripts contain no drive letter and no fixed path. Each script finds its own folder
(Code) and takes the folder above it as the base, so the whole folder can be moved,
renamed or copied to another computer. Only Code, Data\Input\Mice and Data\Input\Cats
are needed: Data\Output and Figures are created by the scripts if they are missing.

2. HOW TO RUN
-------------
Requirements: MATLAB (tested with R2024b) with the Signal Processing Toolbox and the
Statistics and Machine Learning Toolbox.

Make Code the current folder in MATLAB, or add it to the MATLAB path, and run the three
scripts in this order:
    GaitEvensTM_Mice7           mice: tables and plots
    readCatData18               cats: tables and plots
    UniteToward2Sides3wCats     one table for both animals
The first two take about 1.5 minutes each. The third reads the tables of the first two,
so it must be run last.
For a faster run that writes only the tables, set doPlotFigs78 = false and
doSavePlot = false at the top of the first two scripts.

3. THE THREE SCRIPTS
--------------------
1) GaitEvensTM_Mice7.m - wild-type mice M1-M5, treadmill 0.1 m/s.
   Reads   Data\Input\Mice\
             CommonData.mat      list of mice, dates, body mass, segment names and lengths
             DataM1D20220422.mat, DataM2D20220419.mat, DataM3D20220420.mat,
             DataM4D20220422.mat, DataM5D20220421.mat
                                 the used trials of one mouse, 500 frames/s, positions in cm:
                                 side view - crest, hip, knee, ankle, MTP and toe of the
                                 right hindlimb; view from below - CoM marker and the
                                 four paws
   Writes  Data\Output\
             TDynStab_WT-TM_v1_0.1.txt   stability table, 74 cycles of the right forelimb
             T_RH_WT-TM_v1_0.1.txt       right-hindlimb table (joint angles), 365 rows
             WT-TM_v1_0.1.mat            the same tables and the stick-figure table
           Figures\Mice\Fig7_<Mouse>D1.Wild_b<trial>_Platform not moving_<range>.pdf, .eps
                                         12 plots, one for each range of a trial
   Settings at the top of the script:
     uMouse, uTrial, uSuBlock    numbers of mice, trials and ranges to run; [] = all
     UsedBlocksMouse             trials used for each mouse
     TrialRanges                 ranges of frames of each trial used for the analysis:
                                 parts with steady walking and alternating double
                                 supports, selected by hand (trial 1 of M3 has no range
                                 and gives the message 'no data')
     doSaveTable, doPlotFigs78, doSavePlot    write the tables, draw and save the plots
     doPlotLimbPC, doCheckGRFEstimate, doPlotRotated    extra check figures (off)
     PlotDataType                'Saggital' or 'Under': which input data are plotted on
                                 screen (raw, filtered, corrected) when one trial is
                                 chosen with uTrial

2) readCatData18.m - cats MO, NO, TA, WE, treadmill 0.4 m/s.
   Reads   Data\Input\Cats\
             TCatMassLen1.txt    body mass and segment lengths of each cat
             MO_DATA.xlsx, NO_DATA.xlsx, TA_DATA.xlsx, WE_DATA.xlsx
                                 time, x and y of the CoM and of the four paws (mm), and
                                 the stance flag of each limb
             MO_7-30-15a01.xls, NO_12-14-1502.xls, TA_1-22-1508.xls, WE_12-14-1502.xls
                                 markers of the right hindlimb in the side view (mm)
   Writes  Data\Output\
             TDynStabCats_v17.txt        stability table, 144 cycles of the right forelimb
             TDynStabNegMoSCats_v17.txt  the same with the cycles of negative margin of
                                         stability, 148 cycles
             T_RHCats_v17.txt            right-hindlimb table (joint angles)
             Cats_v17.mat                the same tables and the stick-figure table
           Figures\Cats\Fig7_<Cat>_b<range>_.pdf, .eps     17 plots, one for each range
   Settings at the top of the script:
     xCat, xBlock                numbers of cats and ranges to run; [] = all
     doSaveTable, doPlotFigs78, doSavePlot    write the tables, draw and save the plots
     doCheckGRFEstimate          one check figure per range on screen, not saved (on)
   The ranges of frames used for each cat are set in the script (ranges2).

3) UniteToward2Sides3wCats.m - one table for mice and cats.
   Reads   Data\Output\   the stability and right-hindlimb tables of scripts 1 and 2
   Writes  Data\Output\
             TDynStab2_WT-TM_and_Cats_v2_0.1.txt    the mouse and cat stability tables
                                         stacked: 218 cycles (74 mouse + 144 cat)
             TDynStab3wO_WT-TM_and_Cats_v2_0.1.txt  436 rows: each cycle twice, with the
                                         measures toward the right side in one row and
                                         toward the left side in the other, under the
                                         same column names; the column TowardsTo (R or L)
                                         tells which
             TDynStab3_WT-TM_and_Cats_v2_0.1.txt    the same without outliers: 394 rows
                                         (rows with RPeaksTimesNorm or LPeaksTimesNorm
                                         above 0.3 are left out)
             T_RH_WT-TM_and_Cats_v2_0.1.txt         right-hindlimb tables of both animals

4. WHAT IS COMPUTED
-------------------
For each animal, each trial and each range of the trial:
  1. Paw contacts and lift-offs of each limb. Mice: from the fore-aft position of the
     paw seen from below. Cats: from the stance flags of the data file.
  2. The frames where one side of the body has no limb on the ground, and from them the
     estimated vertical force under the right and the left side.
  3. Lateral center of pressure (CoP) from these forces and the lateral positions of
     the paws; lateral center of mass (CoM); extrapolated center of mass
         xCoM = CoM + vCoM / sqrt(g / l),
     where vCoM is the lateral velocity of the CoM and l is the mean length of the
     right hindlimb (hip to MTP) during its stance.
  4. For each cycle of the right hindlimb: joint angles (maximum and minimum in swing
     and stance, angle at paw contact, yield, rebound), leg length and angle, and marker
     positions for stick figures.
  5. For each cycle of the right forelimb (one row of the stability table): cycle and
     stance time, duty factor, hip height and hindlimb length, ranges of CoP, CoM, xCoM
     and CoM velocity, stride and step lengths, step widths, the double supports of the
     cycle, the measures between two double supports of opposite sides (state, diagonal
     support phase, response), the margin of stability toward each side, and the impulse
     and force to fall.
  6. The stability plot of the range.
A cycle is taken from one lift-off of the limb to the next.

5. THE TABLES
-------------
Stability table (TDynStab...): one row for each cycle of the right forelimb. The names of
its columns are listed in Code\StabTableColumns.m, with a guide to reading them. In short:
  Cycle, gCycle     number of the cycle in the range and in the trial
  ..._mm, _sec, _N  units
  Norm2RH           divided by the mean hindlimb length (hip to MTP) in stance of the cycle
  Norm2LL           divided by the leg length (sum of the hindlimb segment lengths)
  NormF             velocity as a Froude number, v / sqrt(g * hindlimb length)
  NormLT            velocity divided by (hindlimb length / cycle time)
  MoS               margin of stability; J - impulse, Force2Fall - force to fall
  R or L in a name  measured between two double supports of opposite sides:
                    R - from a left double support to the next right one,
                    L - from a right double support to the next left one
  State, Diag, Resp at the end of the first double support, at the diagonal support phase
                    between the two, and at the start of the next double support
  ...DoubleSupportType   'true' or 'fake'; a 'fake' double support is shown as a quad
                    support on the plot
Right-hindlimb table (T_RH...): one row for each cycle of the right hindlimb and each
joint.
In the united tables (TDynStab3...) the side is taken out of the column names and given
in the column TowardsTo.

6. THE PLOTS
------------
One plot (Fig7) for each range, the same layout for mice and cats.
  Upper panel, lateral position in cm against time:
    CoP (black), CoM (red), xCoM (blue);
    horizontal lines: mean CoM (red), mean CoP minimum and maximum (green), mean position
      of the right and left fore paw at touchdown (blue);
    hind paws (black dashed) and fore paws (blue dashed);
    triangles on the CoP curve at quad supports;
    the treadmill velocity in the top left corner; the legend to the right.
    All curves are shifted by the lowest value of CoP, CoM and xCoM in the plotted time.
  Lower panel: stance of LH, LF, RH, RF (top to bottom), on the same time axis.
  Title: the trial (mice: M1.Block1, Trial=1; cats: WE, Block=2).
The y axis is -1 to 4 cm for mice and -4 to 10 cm for cats; the time ticks are every
0.5 s for mice and every 1 s for cats. A message is shown if a curve is outside the
y limits.

7. THE FILES IN Code
--------------------
Scripts to run:
  GaitEvensTM_Mice7.m, readCatData18.m, UniteToward2Sides3wCats.m    (part 3)

Functions used by both the mouse and the cat script:
  StabTableColumns        names of the columns of the three tables
  GetLimbCycles           cycles of each limb, the paw contact of each cycle, the mean
                          stance duration of the trial
  GetLimbsOnGroundFrames  which limbs are on the ground in each frame of a trial
  FindSidesPawOffFrames4  frames where both limbs of a side are off the ground, and the
                          double supports of each side
  EstimateGRF             estimated vertical force under the right and the left side
  GetJointAngles2         joint angles of the right hindlimb from the side-view markers
  GetRHCycleRows          rows of the right-hindlimb tables, one cycle at a time
  GetRFCycleRows          measures of each right-forelimb cycle and the rows of the
                          stability table
  BetweenDS5              measures between two double supports of opposite sides, and
                          the margin of stability (called by GetRFCycleRows)
  FinishStabTable         normalized columns, column order, column Animal; the table
                          with all cycles and the one without negative margin of stability
  PlotStabFig7            the stability plot
  DerivativeBP            derivative of a signal

Used by the mouse script only:
  GetPC                   paw contacts of the right hindlimb from the side view
  GetTreadMillPC4         paw contacts and lift-offs of a paw from its fore-aft position
                          on the treadmill
  PlotFilteredData3a, PlotFilteredData4b    plots of the input data of a trial
  plotNames               (script) titles and file names of the plots
  PlotLimbs, CheckGRFEstimate2, PlotRotated  (scripts) extra check figures, switched off

Used by the cat script only:
  FilterAndGetVelocityAcceleration   low-pass filter of the data, velocity, acceleration
  FilterVector            low-pass Butterworth filter of one signal, forward and backward
  FindSuppDurations       starts and ends of the stances from a stance flag

Used by UniteToward2Sides3wCats only:
  formatStabTable         formatting of the united tables

Not part of the analysis:
  MakeReducedMouseInput   (script) makes the files of Data\Input\Mice from the full
                          recordings (see part 1): for each mouse the trials listed in UsedBlocksMouse
                          and the variables that GaitEvensTM_Mice7 reads. The files keep
                          the structure and the frame numbers of the full files, so the
                          same script reads either. Run it again only if the list of used
                          trials changes (the list is in both scripts); the trials that
                          are not in the files can not be chosen with uTrial.

Each script and each function used by both animals starts with a header that says what
it reads or takes, what it returns, and what it does.

8. DIFFERENCES BETWEEN THE MOUSE AND THE CAT CALCULATION
--------------------------------------------------------
The calculation is the same for both animals, except:
  - units of the input: positions in cm for mice and in mm for cats; the tables are in mm
    for both;
  - paw contacts: found from the paw position for mice, read from the stance flags of
    the data file for cats;
  - hip height: for mice the hip above the lowest toe position during right-hind stance,
    for cats the hip above the ground (the ground level is 0 in the cat data);
  - CoP range and minimum of a cycle: for mice the frames with CoP = 0 are left out, for
    cats all frames of the cycle are used;
  - saved tables: for mice only the table without the cycles of negative margin of
    stability, for cats also the table with all cycles;
  - names: limbs are HR, HL, FR, FL in the mouse data and RH, LH, RF, LF in the cat data;
    in the stability table both animals have the columns Trial and Block (range); in the
    right-hindlimb table the mice have Block (trial) and SubBlock (range), the cats have
    Block (range).
