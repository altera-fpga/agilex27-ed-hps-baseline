# Overview of FreeRTOS

This FreeRTOS example boots a single Arm Cortex-A520 core on the Agilex 27 HPS
and prints a hello-world line on UART0. It is meant to build out of the box and
run in Simics. There is no SMP or heterogeneous SMP build, and there is no
board flash programming step.

The application sources live in this design. The build fetches the SoC FPGA
FreeRTOS port at the `feat/km-simics` hello-world commit and Arm Trusted
Firmware for Agilex 27.

```
.
├── hello-world
│   ├── build.sh
│   ├── CMakeLists.txt
│   ├── hello_world.c
│   └── README.md
└── README.md
```

## Prerequisite

Git must be able to clone these public Altera repositories:

- [`altera-fpga/freertos-socfpga`](https://github.com/altera-fpga/freertos-socfpga) (commit `83889e74`)
- [`altera-fpga/arm-trusted-firmware`](https://github.com/altera-fpga/arm-trusted-firmware) (`socfpga_v2.15.1`, commit `5d8f68d`)

`build.sh` downloads the Arm GNU toolchain (AArch64 ELF, 14.3) on the first
run. Simics with the `agilex27-universal` target is required to run the image.
A bitstream is not required: BL2, the FIP, and the FreeRTOS ELF are loaded
directly into the Simics model.

## Hello World

Follow [hello-world/README.md](hello-world/README.md) to build the example and
boot it in Simics.
