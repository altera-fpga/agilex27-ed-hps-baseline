# FreeRTOS Hello World Example Design

This example runs FreeRTOS on one Arm Cortex-A520 core of the Agilex 27 HPS in
Simics. UART0 prints `hello world` about twice a second, together with the
task index and the core MPIDR.

SMP and heterogeneous SMP are turned off. One task runs on boot core 0.

Boot sequence in Simics:

1. BL2 starts at the reset vector.
2. BL2 reads the Firmware Image Package from DDR at `0xB0000000`.
3. BL31 starts FreeRTOS at `0x80080000` (`PRELOADED_BL33_BASE`). `build.sh` takes
   this address from the entry point of the FreeRTOS ELF.

## Build

From the `baseline-a520` directory:

```bash
make software-freertos-build-sw
```

That target runs `software/freertos/hello-world/build.sh`. The images are
written to `software/freertos/hello-world/build/simics_binaries/`:

| File | Role |
|------|------|
| `bl2.bin` | FSBL loaded as the HPS reset image |
| `bl31.bin` | BL31 copied into `fip.bin` |
| `fip.bin` | BL31 plus the FreeRTOS binary, preloaded at `0xB0000000` |
| `freertos_hello_world.elf` | FreeRTOS ELF, loaded at its link address |
| `freertos_hello_world.bin` | FreeRTOS binary packed into the FIP |

Install those images for regression:

```bash
make software-freertos-install-sw
```

Remove the build tree with `make software-freertos-clean-sw`.

## Run in Simics

From `baseline-a520`:

```bash
cd simics/freertos
./runsimics.sh ../../software/freertos/hello-world/build/simics_binaries
```

At the Simics prompt:

```
run
```

UART0 should print lines like:

```
hello world 0, physical_core_id: 0x000
```

`./runsimics.sh clean` removes the generated Simics project files in
`simics/freertos`.

The regression test under `not_shipped/regtest/simics/km/simics_freertos_hello_world`
uses the same launcher. It waits for
`hello world 0, physical_core_id: 0x000` on UART0 and then exits.
