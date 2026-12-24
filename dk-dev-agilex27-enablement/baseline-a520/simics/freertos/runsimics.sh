#!/bin/bash

set -eo pipefail

# ============================
# Usage check
# ============================
COMMAND="${1:-}"

if [[ -z "$COMMAND" ]]; then
    echo "Usage: $0 clean"
    echo "       $0 <binaries_path>"
    exit 1
fi

# ============================
# Paths: scenarios live under this script dir; Simics project deploys one level up
# ============================
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SIMICS_PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# ============================
# Clean command
# ============================
if [[ "$COMMAND" == "clean" ]]; then
    echo "[INFO] Cleaning Simics project files in $SIMICS_PROJECT_DIR ..."
    
    # Remove project files from the shared Simics project directory
    (
        cd "$SIMICS_PROJECT_DIR" || { echo "[ERROR] Cannot cd to Simics project dir: $SIMICS_PROJECT_DIR"; exit 1; }

        rm -rf \
            .modcache \
            .project-properties \
            CMakeLists.txt \
            GNUmakefile \
            bin \
            cmake-wrapper.mk \
            compiler.mk \
            config.mk \
            documentation \
            gui-requirements.txt \
            linux64 \
            modules \
            requirements.txt \
            simics \
            simics-riscfree \
            targets \
            binaries
    )
    echo "[INFO] Cleanup complete."
    exit 0
fi

BINARIES_PATH="$COMMAND"

if [[ ! -d "$BINARIES_PATH" ]]; then
    echo "[ERROR] Binaries path '$BINARIES_PATH' does not exist or is not a directory"
    exit 1
fi

if [[ "$BINARIES_PATH" != /* ]]; then
    BINARIES_PATH="$(readlink -f "$BINARIES_PATH")"
fi
echo "[INFO] Binaries path: $BINARIES_PATH"

BOOTDIR="boot"
SIMICS_SCENARIO="$BOOTDIR/boot-agilex27-freertos.simics"

BL2_FILE="$BINARIES_PATH/bl2.bin"
FIP_FILE="$BINARIES_PATH/fip.bin"
ELF_FILE="$BINARIES_PATH/freertos_hello_world.elf"

echo "[INFO] Simics scenario: $SIMICS_SCENARIO"
echo "[INFO] BL2 file: $BL2_FILE"
echo "[INFO] FIP file: $FIP_FILE"
echo "[INFO] FreeRTOS ELF: $ELF_FILE"

if [[ -f "$BL2_FILE" && -f "$FIP_FILE" && -f "$ELF_FILE" && -f "$SIMICS_SCENARIO" ]]; then
    echo "[INFO] Updating Simics script: $SIMICS_SCENARIO"
    sed -i \
        -e "s|^\$hps_apu_fsbl_image_filename *= *\"[^\"]*\"|\$hps_apu_fsbl_image_filename = \"$BL2_FILE\"|" \
        -e "s|^\$fip_image_filename *= *\"[^\"]*\"|\$fip_image_filename = \"$FIP_FILE\"|" \
        -e "s|^\$freertos_elf_filename *= *\"[^\"]*\"|\$freertos_elf_filename = \"$ELF_FILE\"|" \
        "$SIMICS_SCENARIO"
    echo "[INFO] Simics script updated successfully."
else
    echo "[ERROR] Missing one or more required files:"
    [[ ! -f "$SIMICS_SCENARIO" ]] && echo "  - Simics scenario: $SIMICS_SCENARIO"
    [[ ! -f "$BL2_FILE" ]] && echo "  - BL2 file: $BL2_FILE"
    [[ ! -f "$FIP_FILE" ]] && echo "  - FIP file: $FIP_FILE"
    [[ ! -f "$ELF_FILE" ]] && echo "  - FreeRTOS ELF: $ELF_FILE"
    exit 1
fi

# ============================
# Deploy & Build Simics project (shared under simics/)
# ============================
echo "[INFO] Checking for existing Simics project in $SIMICS_PROJECT_DIR ..."
SIMICS_TARGET="targets/agilex27-universal/agilex27-universal.simics"
SIMICS_BINARY="./simics"

(
    cd "$SIMICS_PROJECT_DIR" || { echo "[ERROR] Cannot cd to Simics project dir: $SIMICS_PROJECT_DIR"; exit 1; }

    if find modules -type f \( -name "Makefile" -o -name "*.py" \) | grep -q . && [[ -f "$SIMICS_TARGET" && -f "$SIMICS_BINARY" ]]; then
        echo "[INFO] Existing Simics project and binary detected. Skipping deploy and build."
    else
        echo "[INFO] Simics project or binary missing. Deploying and building..."
        simics_intelfpga_cli --deploy agilex27-universal
        make
    fi

    # ============================
    # Launch simulation
    # ============================
    echo "[INFO] Starting Simics simulation with scenario $SCRIPT_DIR/$SIMICS_SCENARIO ..."
    read -r -a SIMICS_EXTRA_ARGS <<< "${SIMICS_ARGS:-}"
    ./simics "${SIMICS_EXTRA_ARGS[@]}" "$SCRIPT_DIR/$SIMICS_SCENARIO"
)
