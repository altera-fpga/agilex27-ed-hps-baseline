# Simics FreeRTOS Hello World for Agilex 27

## Description

`runsimics.sh` launches a Simics simulation that boots BL2, BL31, and the
single-core FreeRTOS hello-world application on the Agilex 27 HPS. Pass the
directory that contains `bl2.bin`, `fip.bin`, and `freertos_hello_world.elf`.
The script updates `boot/boot-agilex27-freertos.simics` with those paths,
deploys the `agilex27-universal` Simics project when it is not already
present, and starts the simulation.

`./runsimics.sh clean` removes the generated Simics project files.

## Instructions

1. Build the example. From `baseline-a520`:

   ```bash
   make software-freertos-build-sw
   ```

2. Start Simics:

   ```bash
   cd simics/freertos
   ./runsimics.sh ../../software/freertos/hello-world/build/simics_binaries
   ```

3. Type `run` at the Simics prompt.

UART0 prints `hello world 0, physical_core_id: 0x000` and repeats. Build and
image details are in
[software/freertos/hello-world/README.md](../../software/freertos/hello-world/README.md).
