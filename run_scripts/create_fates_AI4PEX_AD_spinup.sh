#!/bin/bash

export COMPSET='1850_DATM%TRENDY25_CLM60%FATES_SICE_SOCN_SROF_SGLC_SWAV_SESP'
export RES=f19_g17   #"ne16pg3_tn14"   # "f45_f45_mg37" # ne16pg3_tn14, #f19_g17, ne30pg3_tn14, f45_f45_mg37, ne16pg3_tn14
export MACH='olivia'
export PROJECT='nn9188k'

export USER='jessica'
export workpath='/cluster/work/projects/nn9560k/jessica'

export TAG='noresm-fates_f19_ai4pex_AD-spinup_debug_write_1'
export CASEROOT=$workpath/AI4PEX_runs
export CIMEROOT=$workpath/noresm-ai4pex/CTSM/cime/scripts

cd ${CIMEROOT}

export CIME_HASH=`git log -n 1 --pretty=%h`
export NorESM_CTSM_HASH=`(cd ../..;git log -n 1 --pretty=%h)`
echo $PWD
export FATES_HASH=`(cd src/fates;git log -n 1 --pretty=%h)`
export GIT_HASH=N${NorESM_CTSM_HASH}-F${FATES_HASH}	
export CASE_NAME=${CASEROOT}/${TAG}.`date +"%Y-%m-%d"`


# REMOVE EXISTING CASE DIRECTORY IF PRESENT 
rm -rf ${CASE_NAME}

# CREATE THE CASE
./create_newcase --case=${CASE_NAME} --res=${RES} --compset=${COMPSET} --mach=${MACH} --project=${PROJECT} --run-unsupported --pecount L

cd ${CASE_NAME}

# 
./xmlchange DIN_LOC_ROOT_CLMFORC=/cluster/work/projects/nn9560k/inputdata/jessica/inputs
./xmlchange STOP_N=1
./xmlchange STOP_OPTION=nyears
./xmlchange REST_N=1
./xmlchange REST_OPTION=nyears
./xmlchange RESUBMIT=0
./xmlchange DEBUG=TRUE

./xmlchange RUN_STARTDATE=0001-01-01
./xmlchange CLM_ACCELERATED_SPINUP=on
./xmlchange CLM_FORCE_COLDSTART=on
./xmlchange CLM_CO2_TYPE=constant 
./xmlchange CCSM_CO2_PPMV=276.59
./xmlchange DATM_YR_ALIGN=1
./xmlchange DATM_YR_START=1901
./xmlchange DATM_YR_END=1920
./xmlchange DATM_PRESAERO=clim_1850


# turn on megan for NCSrevise runs
./xmlchange CLM_BLDNML_OPTS="-bgc fates -megan"

# For real runs
./xmlchange --subgroup case.run JOB_WALLCLOCK_TIME=24:00:00
./xmlchange --subgroup case.st_archive JOB_WALLCLOCK_TIME=00:30:00

# For debugging
#./xmlchange JOB_WALLCLOCK_TIME=00:59:00
#./xmlchange JOB_QUEUE=devel
#./xmlchange NTASKS=128
 
./xmlchange RUNDIR=${CASE_NAME}/run
./xmlchange EXEROOT=${CASE_NAME}/bld

# note with land use on we don't need the surface datafile but not
# specifying it leads to an error because the default file for
# this grid doesn't exist. 

cat >>  user_nl_clm <<EOF
fsurdat='/cluster/work/projects/nn9560k/inputdata/lnd/clm2/surfdata_esmf/ctsm5.3.0/surfdata_1.9x2.5_hist_2000_16pfts_c240908.nc'
fates_paramfile='/cluster/home/jessica/AI4PEX/param_files/fates_params_ai4pex.nc'
use_fates_sp=.false.
use_fates_nocomp=.true.
use_fates_fixed_biogeog=.true.
fates_stomatal_model='medlyn2011'
fates_radiation_model = 'twostream'
fates_leafresp_model = 'ryan1991'
use_fates_luh=.true.
use_fates_lupft=.true.
fates_harvest_mode='luhdata_area'
use_fates_potentialveg=.false.
fluh_timeseries='/cluster/work/projects/nn9560k/jessica/ai4pex-lufiles/trendy_lu_files_2degs/LUH2_states_transitions_management.timeseries_1.9x2.5_hist_steadystate_1700_2025-07-23_cdf5.nc'
flandusepftdat='/cluster/work/projects/nn9560k/jessica/ai4pex-lufiles/trendy_lu_files_2degs/fates_landuse_pft_map_to_surfdata_1.9x2.5_250723_cdf5.nc'
fates_spitfire_mode=4
fates_lu_transition_logic=1
hist_empty_htapes=.true.
hist_fincl1='FCO2', 'FATES_SECONDARY_AREA_ANTHRO_AP','FATES_SECONDARY_AREA_AP','FATES_PRIMARY_AREA_AP','FATES_NPP_LU','FATES_GPP_LU',
'FATES_VEGC_PF', 'FATES_VEGC_LU', 'FATES_LAI', 'FATES_GPP_PF'
EOF


#cat >> user_nl_datm <<EOF
#taxmode = "cycle", "cycle", "cycle"
#EOF

./case.setup
./case.build
./case.submit
