#!/usr/bin/env bash
set -eo pipefail

# Determine the path to the bash script
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Toplevel design directory
DESIGN_ROOT_DIR="$(realpath $SCRIPT_DIR/..)"

# Toplevel sim script generation
SIM_SCRIPT_GEN_DIR=$DESIGN_ROOT_DIR/sim_setup_ddrless

# +define+QUARTUS_SIMICS keeps the HPS model's built-in H2F/LWH2F stimulus off
# so ddrless_tb.sv can drive those managers.

if [ ! -f synopsys_sim.setup ]; then

cp $SIM_SCRIPT_GEN_DIR/synopsys/vcsmx/synopsys_sim.setup .

fi

# TOP-LEVEL TEMPLATE - BEGIN
#
# QSYS_SIMDIR is used in the Quartus-generated IP simulation script to
# construct paths to the files required to simulate the IP in your Quartus
# project. By default, the IP script assumes that you are launching the
# simulator from the IP script location. If launching from another
# location, set QSYS_SIMDIR to the output directory you specified when you
# generated the IP script, relative to the directory from which you launch
# the simulator. In this case, you must also copy the generated library
# setup "synopsys_sim.setup" into the location from which you launch the
# simulator, or incorporate into any existing library setup.
#
# Run Quartus-generated IP simulation script once to compile Quartus EDA
# simulation libraries and Quartus-generated IP simulation files, and copy
# any ROM/RAM initialization files to the simulation directory.
#
# - If necessary, specify any compilation options:
#   USER_DEFINED_COMPILE_OPTIONS
#   USER_DEFINED_VHDL_COMPILE_OPTIONS applied to vhdl compiler
#   USER_DEFINED_VERILOG_COMPILE_OPTIONS applied to verilog compiler
#
# nextgen_km6_hsio_ncrypt.sv declares ports of SystemVerilog 'interconnect'
# nettype, which vlogan rejects with Error-[UTFP] unless -sv_interconnect (an LCA
# feature, hence -lca) is given. It cannot go in USER_DEFINED_VERILOG_COMPILE_OPTIONS
# because vcsmx_setup.sh applies that to altera_primitives.v too, which is compiled
# in plain Verilog mode and rejects the flag with Error-[SVSO]. Shadowing vlogan
# scopes it to the one file that needs it; bash resolves functions before $PATH,
# including inside the sourced setup script.
vlogan() {
  local arg
  for arg in "$@"; do
    if [[ "$arg" == *nextgen_km6_hsio_ncrypt.sv ]]; then
      command vlogan -sv_interconnect -lca "$@"
      return
    fi
  done
  command vlogan "$@"
}

# Changelist 8819413 raised noc_abs_model_mnoc_tgt to NUM_PORTS=64 but still
# instantiates mnoc_abs_model_tgt_arbiter with its default NUM_PORTS=32
# (5-bit port). The model builds the AXI id as ID_WIDTH + clog2(64), so the
# arbiter writes the port one bit lower than it reads it back, and a B/R for
# port N returns on port N/2. km_rnoc_tgt.sv instantiates this same module,
# and Platform Designer copies it into every MNoC and RNoC target. LWF2H
# enters hps_rnoc_tgt on port 1, so its response comes out on port 0.
# RNoC initiators are unaffected: their arbiter already defaults to 64.
# Pass the model's NUM_PORTS through. Drop the IP compile stamp when any
# copy changes so the already-built target libraries are rebuilt.
while IFS= read -r TGT_ABS_MODEL; do
  if grep -q 'mnoc_abs_model_tgt_arbiter tgt_arbiter (' "$TGT_ABS_MODEL" \
     && ! grep -q 'mnoc_abs_model_tgt_arbiter #(.NUM_PORTS(NUM_PORTS)) tgt_arbiter' "$TGT_ABS_MODEL"; then
    echo "INFO: patching ${TGT_ABS_MODEL}"
    echo "INFO: mnoc_abs_model_tgt_arbiter #(.NUM_PORTS(NUM_PORTS)) so B/R return on the requesting port"
    sed -i 's/mnoc_abs_model_tgt_arbiter tgt_arbiter (/mnoc_abs_model_tgt_arbiter #(.NUM_PORTS(NUM_PORTS)) tgt_arbiter (/' \
      "$TGT_ABS_MODEL"
    rm -f "$SCRIPT_DIR/vcs_libs_comp.done"
  fi
done < <(find "$DESIGN_ROOT_DIR/gen" -type f -path '*/sim/noc_abs_model_mnoc_tgt.sv')

if [ ! -f vcs_libs_comp.done ]; then
source $SIM_SCRIPT_GEN_DIR/synopsys/vcsmx/vcsmx_setup.sh \
SKIP_ELAB=1 \
SKIP_SIM=1 \
USER_DEFINED_VERILOG_COMPILE_OPTIONS="+define+QUARTUS_SIMICS" \
QSYS_SIMDIR=$SIM_SCRIPT_GEN_DIR

touch vcs_libs_comp.done
fi

#
# Compile all design files and testbench files, including the top level.
# (These are all the files required for simulation other than the files
# compiled by the IP script)
#
vlogan -sverilog $DESIGN_ROOT_DIR/src/debounce.sv
vlogan -sverilog $QUARTUS_ROOTDIR/../ip/altera/primitives/altera_std_synchronizer/altera_std_synchronizer.v
vlogan -sverilog $DESIGN_ROOT_DIR/src/clocks_and_resets.sv
vlogan -sverilog $DESIGN_ROOT_DIR/ddrless.sv
vlogan -sverilog $DESIGN_ROOT_DIR/sim/hps_h2f_pkg.sv
vlogan -sverilog $DESIGN_ROOT_DIR/sim/hps_h2f_lw_pkg.sv
vlogan -sverilog $DESIGN_ROOT_DIR/sim/bridges_clk_rst.sv
vlogan -sverilog $DESIGN_ROOT_DIR/sim/ddrless_tb.sv

#
# TOP_LEVEL_NAME is used in this script to set the top-level simulation or
# testbench module/entity name.
#
# Run the IP script again to elaborate and simulate the top level:
# - Specify TOP_LEVEL_NAME and USER_DEFINED_ELAB_OPTIONS.
# - Override the default USER_DEFINED_SIM_OPTIONS. For example, to run
#   until $finish(), set to an empty string: USER_DEFINED_SIM_OPTIONS="".
#

USER_DEFINED_ELAB_OPTIONS="\"\
  -full64 \
  -timescale=1ns/1ns \
  -sverilog -sv_interconnect \
  +vpi -debug_access+r+w+nomemcbk +vcs+lic+wait \""

source $SIM_SCRIPT_GEN_DIR/synopsys/vcsmx/vcsmx_setup.sh \
SKIP_FILE_COPY=1 \
SKIP_DEV_COM=1 \
SKIP_COM=1 \
TOP_LEVEL_NAME="'-top testbench'" \
QSYS_SIMDIR=$SIM_SCRIPT_GEN_DIR \
USER_DEFINED_ELAB_OPTIONS="$USER_DEFINED_ELAB_OPTIONS" \
USER_DEFINED_SIM_OPTIONS="'-l transcript'"
#
# TOP-LEVEL TEMPLATE - END



# Check simulation results for errors
if [ -f transcript ]; then
    if grep -qiE "(FAIL|Error:|Fatal)" transcript; then
        echo "ERROR: Simulation failed! Check transcript for details."
        grep -iE "(FAIL|Error:|Fatal)" transcript
        exit 1
    else
        echo "Simulation completed successfully."
        exit 0
    fi
else
    echo "ERROR: Transcript file not found!"
    exit 1
fi

