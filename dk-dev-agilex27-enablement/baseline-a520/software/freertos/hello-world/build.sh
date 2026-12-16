#!/bin/bash
set -euo pipefail

###############################################################################
# Configuration
###############################################################################
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_FOLDER="$(realpath "$SCRIPT_DIR/../../..")"
FREERTOS_TOP_FOLDER="$PROJECT_FOLDER/software/freertos"
HELLO_WORLD_FOLDER="$FREERTOS_TOP_FOLDER/hello-world"

CMAKE_COMMAND="${CMAKE_COMMAND:-cmake}"
ARM_TOOLCHAIN="${ARM_TOOLCHAIN:-arm-gnu-toolchain-14.3.rel1-x86_64-aarch64-none-elf}"
ARM_TOOLCHAIN_BIN="$FREERTOS_TOP_FOLDER/$ARM_TOOLCHAIN/bin"

# Agilex 27 ATF with OSPI boot. BL31 jumps to FreeRTOS at PRELOADED_BL33_BASE,
# which is taken from the entry point of the built FreeRTOS ELF. BL2 reads the
# FIP from DDR at PLAT_XSPI_DATA_BASE (0xB0000000), which the Simics script
# preloads.
ATF_GIT_REPOSITORY="${ATF_GIT_REPOSITORY:-https://github.com/altera-fpga/arm-trusted-firmware.git}"
ATF_GIT_TAG="${ATF_GIT_TAG:-5d8f68d7f6b3bf59fb93a68504b0c014aced57a6}"
ATF_GIT_BRANCH="${ATF_GIT_BRANCH:-socfpga_v2.15.1}"
PRELOADED_BL33_BASE="${PRELOADED_BL33_BASE:-}"

BUILD_FOLDER="$HELLO_WORLD_FOLDER/build"
ATF_DIR="$BUILD_FOLDER/atf"
SIMICS_BINARIES_DIR="$BUILD_FOLDER/simics_binaries"
ELF_FILE="$BUILD_FOLDER/freertos_hello_world.elf"
BIN_FILE="$BUILD_FOLDER/freertos_hello_world.bin"

###############################################################################
# ARM GNU toolchain
###############################################################################
GET_ARM_TOOLCHAIN_DONE="$FREERTOS_TOP_FOLDER/get-arm-toolchain.done"

if [ ! -x "$ARM_TOOLCHAIN_BIN/aarch64-none-elf-gcc" ]; then
    echo ">>> Downloading ARM toolchain $ARM_TOOLCHAIN"
    cd "$FREERTOS_TOP_FOLDER"
    wget -O "${ARM_TOOLCHAIN}.tar.xz" "https://developer.arm.com/-/media/Files/downloads/gnu/14.3.rel1/binrel/${ARM_TOOLCHAIN}.tar.xz"
    tar -xf "${ARM_TOOLCHAIN}.tar.xz"
    rm -f "${ARM_TOOLCHAIN}.tar.xz"
    touch "$GET_ARM_TOOLCHAIN_DONE"
fi

if [ ! -x "$ARM_TOOLCHAIN_BIN/aarch64-none-elf-gcc" ]; then
    echo "ERROR: ARM toolchain not found at $ARM_TOOLCHAIN_BIN"
    exit 1
fi

export PATH="$(realpath "$ARM_TOOLCHAIN_BIN"):$PATH"

# cmake may be missing from PATH, or present but unable to start: the
# /usr/intel cmake packages need libcrypto.so.1.1, which the Ubuntu 22 CI
# runners do not have. Fall back to the cmake bundled with Quartus.
if ! "$CMAKE_COMMAND" --version >/dev/null 2>&1 && [ -n "${QUARTUS_ROOTDIR:-}" ]; then
    QUARTUS_CMAKE="$QUARTUS_ROOTDIR/../riscfree/build_tools/cmake/bin/cmake"
    if [ -x "$QUARTUS_CMAKE" ]; then
        CMAKE_COMMAND="$(realpath "$QUARTUS_CMAKE")"
    fi
fi
if ! "$CMAKE_COMMAND" --version >/dev/null 2>&1; then
    echo "ERROR: no working cmake found. Install cmake 3.15 or newer, or set CMAKE_COMMAND."
    exit 1
fi
echo ">>> Using $("$CMAKE_COMMAND" --version | head -1) ($CMAKE_COMMAND)"

echo "==========================================================================="
echo " Building: FreeRTOS Hello World (single core, Simics)"
echo "==========================================================================="

mkdir -p "$BUILD_FOLDER"
cd "$BUILD_FOLDER"
"$CMAKE_COMMAND" "$HELLO_WORLD_FOLDER" -G "Unix Makefiles" -DCMAKE_BUILD_TYPE=Release
"$CMAKE_COMMAND" --build "$BUILD_FOLDER" --target freertos_hello_world.elf -j"$(nproc)"

if [ ! -f "$ELF_FILE" ] || [ ! -f "$BIN_FILE" ]; then
    echo "ERROR: FreeRTOS hello world image was not produced in $BUILD_FOLDER"
    exit 1
fi

ELF_ENTRY="$(aarch64-none-elf-readelf -h "$ELF_FILE" | awk '/Entry point address/ {print $4}')"
if [ -z "$ELF_ENTRY" ]; then
    echo "ERROR: could not read the entry point of $ELF_FILE"
    exit 1
fi
if [ -n "$PRELOADED_BL33_BASE" ] && [ $((PRELOADED_BL33_BASE)) -ne $((ELF_ENTRY)) ]; then
    echo "ERROR: PRELOADED_BL33_BASE=$PRELOADED_BL33_BASE does not match the FreeRTOS entry point $ELF_ENTRY"
    exit 1
fi
PRELOADED_BL33_BASE="$ELF_ENTRY"
echo ">>> BL33 entry point (FreeRTOS ELF): $PRELOADED_BL33_BASE"

###############################################################################
# Arm Trusted Firmware (BL2 + BL31) and FIP
###############################################################################
if [ ! -d "$ATF_DIR/.git" ]; then
    echo ">>> Cloning ATF $ATF_GIT_TAG"
    git clone --branch "$ATF_GIT_BRANCH" "$ATF_GIT_REPOSITORY" "$ATF_DIR"
fi
git -C "$ATF_DIR" checkout --detach "$ATF_GIT_TAG"

echo ">>> Building ATF BL2, BL31, and fiptool (PLAT=agilex27, OSPI)"
make -C "$ATF_DIR" PLAT=agilex27 clean
ARCH=arm64 CROSS_COMPILE=aarch64-none-elf- make -C "$ATF_DIR" \
    PLAT=agilex27 \
    SOCFPGA_BOOT_SOURCE_OSPI=1 \
    bl2 bl31 \
    PRELOADED_BL33_BASE="$PRELOADED_BL33_BASE" \
    -j"$(nproc)"
make -C "$ATF_DIR" fiptool

ATF_BUILD_DIR="$ATF_DIR/build/agilex27/release"
if [ ! -f "$ATF_BUILD_DIR/bl2.bin" ] || [ ! -f "$ATF_BUILD_DIR/bl31.bin" ]; then
    echo "ERROR: ATF binaries not found in $ATF_BUILD_DIR"
    exit 1
fi

mkdir -p "$SIMICS_BINARIES_DIR"
cp -f "$ATF_BUILD_DIR/bl2.bin" "$SIMICS_BINARIES_DIR/bl2.bin"
cp -f "$ATF_BUILD_DIR/bl31.bin" "$SIMICS_BINARIES_DIR/bl31.bin"
cp -f "$ELF_FILE" "$SIMICS_BINARIES_DIR/freertos_hello_world.elf"
cp -f "$BIN_FILE" "$SIMICS_BINARIES_DIR/freertos_hello_world.bin"

echo ">>> Generating fip.bin"
"$ATF_DIR/tools/fiptool/fiptool" create \
    --soc-fw "$SIMICS_BINARIES_DIR/bl31.bin" \
    --nt-fw "$SIMICS_BINARIES_DIR/freertos_hello_world.bin" \
    "$SIMICS_BINARIES_DIR/fip.bin"

echo ">>> FreeRTOS Hello World Simics images:"
ls -l "$SIMICS_BINARIES_DIR"
echo ""
echo "Run them from simics/freertos:"
echo "  ./runsimics.sh $SIMICS_BINARIES_DIR"
echo "  run"
