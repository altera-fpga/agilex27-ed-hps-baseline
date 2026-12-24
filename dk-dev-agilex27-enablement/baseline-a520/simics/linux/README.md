# Simics HPS Linux Boot for Agilex27 Development Kit

## Description

The `runsimics.sh` script is used to set up and launch a Simics simulation of HPS Linux boot on the Agilex27 development kit. It takes a boot mode (`sdmmc`, `emmc`, or `backdoor`) and a path to the software binaries, updates the corresponding Simics scenario with those image paths, deploys the `agilex27-universal` Simics project if not already deployed, and starts the simulation. Use `./runsimics.sh clean` to remove generated Simics project files.

## Instructions

1. Build the software images from `baseline-a520`:

   ```bash
   # Yocto Linux (SD)
   make software-yocto_linux_sd-build-sw

   # Yocto Linux (eMMC)
   make software-yocto_linux_emmc-build-sw

   # Docker Linux (SD)
   make software-docker_linux_sd-build-sw

   # Roll-your-own Linux (SD)
   make software-ryo_linux_sd-build-sw software-ryo_linux_sd-install-sw
   ```

   Deployed binaries:

   - Yocto SD: `software/yocto_linux/build/tmp/deploy/images/agilex27/`
   - Yocto eMMC: `software/yocto_linux_emmc/build/tmp/deploy/images/agilex27/`
   - Docker SD: `software/docker_linux/build/tmp/deploy/images/agilex27/`
   - RYO SD: `install/artifacts/software/ryo_linux/`

   Required binaries by Simics boot mode:

   - **sdmmc** / **emmc**
     - `u-boot-spl-dtb.bin`
     - `gsrd-console-image-agilex27.rootfs.wic`
       (for **sdmmc**, `runsimics.sh` also accepts `sdcard.img` when the WIC is absent)
   - **backdoor**
     - `u-boot-spl-dtb.bin`
     - `u-boot.itb`
     - `Image`
     - `socfpga_agilex27_socdk.dtb`
     - `console-image-minimal-agilex27.rootfs.cpio.gz.u-boot`

   Build and image details are in
   [software/yocto_linux/README.md](../../software/yocto_linux/README.md)
   [software/yocto_linux_emmc/README.md](../../software/yocto_linux_emmc/README.md)
   [software/docker_linux/README.md](../../software/docker_linux/README.md)
   [software/ryo_linux/README.md](../../software/ryo_linux/README.md)

2. Start Simics from `simics/linux`:

   ```bash
   cd simics/linux

   # SDMMC boot (Yocto SD, Docker SD, or RYO SD binaries)
   ./runsimics.sh sdmmc ../../software/yocto_linux/build/tmp/deploy/images/agilex27/
   # or
   ./runsimics.sh sdmmc ../../software/docker_linux/build/tmp/deploy/images/agilex27/
   # or
   ./runsimics.sh sdmmc ../../install/artifacts/software/ryo_linux/

   # eMMC boot
   ./runsimics.sh emmc ../../software/yocto_linux_emmc/build/tmp/deploy/images/agilex27/

   # Backdoor boot (from a Yocto SD or eMMC deploy directory)
   ./runsimics.sh backdoor ../../software/yocto_linux/build/tmp/deploy/images/agilex27/
   ```

3. Type `run` at the Simics prompt.

When `login:` occurs on UART0 enter `root` to login to Linux
