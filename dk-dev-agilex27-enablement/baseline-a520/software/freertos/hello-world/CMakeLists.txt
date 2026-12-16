cmake_minimum_required(VERSION 3.15...3.28)

# Single-core Agilex 27 Simics hello world. SMP and HSMP stay off.
# SOC=AGILEX5 selects the A520 boot-core tune in the FreeRTOS port. The
# feat/km-simics port retargets the HPS drivers at the Agilex 27 Simics map.
set(SMP "OFF" CACHE STRING "SMP is not used by this example" FORCE)
set(HSMP "OFF" CACHE STRING "HSMP is not used by this example" FORCE)
set(SOC "AGILEX5" CACHE STRING "SoC selector used by the FreeRTOS port" FORCE)
set(CORE "A55" CACHE STRING "Boot core" FORCE)
set(CORE_COUNT "1" CACHE STRING "Number of cores to allocate stacks for" FORCE)

# The port's socfpga_build.cmake requires SOF_PATH at configure time.
# This Simics example never programs a bitstream, so the path is unused.
set(SOF_PATH "${CMAKE_CURRENT_LIST_DIR}/hello_world.c" CACHE FILEPATH "Unused SOF path required by the FreeRTOS port cmake" FORCE)

set(FREERTOS_FATFS n)
set(FREERTOS_USB n)
set(FREERTOS_TCPIP n)
set(FREERTOS_LIBRSU n)
set(FREERTOS_LIBFCS n)

set(FREERTOS_GIT_REPOSITORY
    "https://github.com/altera-fpga/freertos-socfpga"
    CACHE STRING "FreeRTOS port repository")
set(FREERTOS_GIT_TAG
    "83889e74bdf6c313de15cc6f9cf9733437d94515"
    CACHE STRING "feat/km-simics hello-world commit")

include(FetchContent)
FetchContent_Declare(
    freertos
    GIT_REPOSITORY ${FREERTOS_GIT_REPOSITORY}
    GIT_TAG ${FREERTOS_GIT_TAG}
    GIT_SUBMODULES "FreeRTOS/Source"
)
FetchContent_MakeAvailable(freertos)

project(freertos_hello_world C CXX ASM)

set(LINKER_SCRIPT "${freertos_SOURCE_DIR}/lscript.ld")
include(${freertos_SOURCE_DIR}/tools/target_socfpga.cmake)

add_executable(${PROJECT_NAME}.elf)
generate_bin_file(${PROJECT_NAME}.elf)

target_link_libraries(${PROJECT_NAME}.elf
    PRIVATE freertos_socfpga
)

target_sources(${PROJECT_NAME}.elf
    PRIVATE hello_world.c
)

target_link_options(${PROJECT_NAME}.elf PRIVATE
    -T "${LINKER_SCRIPT}"
)
