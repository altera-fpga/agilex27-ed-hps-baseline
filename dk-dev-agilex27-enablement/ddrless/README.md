# HPS DDR-Less System Example Design with HPS Expansion Board for Agilex 27 Development Kit

HPS DDR-Less System Example Design for the Agilex 27 Development Kit with Out of Box Experience (OOBE) daughter card, which is also known as the HPS Enablement Expansion Board.

## Description

This DDR-Less example is the FPGA design for the Agilex 27 Development Kit with the OOBE daughter card. It is based on the baseline FPGA design for that board. The HPS memory-facing interfaces are disabled, and the HPS EMIF connection is not enabled, so the design has no external DRAM interface.

This delivery is the FPGA design only. HPS software builds and Simics are not included at this time.

The HPS IP enables dual Arm Cortex-A520 cores and dual Arm Cortex-A720 cores. The boot core selection is Arm Cortex-A520 core 0.

The fabric contains 256 KB of FPGA on-chip memory, a system ID, and PIO IP for the DIP switches, push buttons, and LEDs.

## Project Details

- **Family**: Agilex 27
- **Quartus Version**: 27.1eap
- **Development Kit**: Agilex 27 Development Kit (OOBE / HPS Enablement Expansion Board)
- **Device Part**: A27F031BN24AEFXR0
- **Category**: HPS
- **Source**: Quartus Prime Pro
- **URL**: TBD
- **Design Package**: dk-dev-agilex27-enablement-ddrless.zip
- **Documentations**: TBD

## Documentations

- **Title**: HPS DDR-Less System Example Design User Guide: Agilex 27 Development Kit
  **URL**: TBD

## Software projects
None

## Design overview
![Block Diagram DDR-Less design overview](images/ddrless.png)

## Hard Processor System (HPS)

The HPS IP is part of the FPGA design. Memory-facing interfaces are disabled (`mem_iface_en` is false) and the Config QHIP EMIF connection is disabled (`ENABLE_EMIF_CONNECT` is false).

The HPS pin mux and Config QHIP settings in this design are provided for reference and may change for production silicon and board bring-up.

## Bridges

Bridges move data between the FPGA fabric and HPS logic.

| Bridge | Use Case |
| :-- | :-- |
| LWHPS2FPGA | Access FPGA peripheral control and status registers from the HPS. |
| HPS2FPGA | Move data from HPS logic to the FPGA fabric, including the FPGA on-chip memory. |

Fabric peripherals on the lightweight HPS-to-FPGA (LWHPS2FPGA) bridge use bridge base `0x0800_0000` plus the peripheral offset (see [Peripherals](#peripherals)).

### Notes for LWHPS2FPGA address offset

On Agilex 27, LWHPS2FPGA traffic is decoded by `hps_rnoc_init` before it reaches the fabric. The LWHPS2FPGA interface sits before that decoder, so simulation and an HPS initiator see the same address map.

| Rule | Type | Window | Destination |
|------|------|--------|-------------|
| RULE0 | `RNOC_SDM` | 32 MB @ `0x0000_0000` | SDM / config (`r0s0`) |
| RULE1 | `RNOC_STACKED` | 16 MB @ `0x0800_0000` | FPGA fabric (`r1s0` → `lwhps2fpga_bridge`) |
| RULE2 | `RNOC_STACKED` | 16 MB @ `0x0D00_0000` | FPGA fabric (`r1s0` → `lwhps2fpga_bridge`) |

Fabric CSR targets in this design reside at **`0x0800_0000` + peripheral offset**, for example sysid at `0x0801_0000`. Addresses in the `0x0000_0000` window are routed to the SDM.

### Notes for HPS2FPGA address offset

On Agilex 27, HPS2FPGA traffic is decoded by `hps_mnoc_init` before it reaches the fabric. This initiator carries a single identity rule, so it does not relocate the address:

| Rule | Type | Window | Target offset | Destination |
|------|------|--------|---------------|-------------|
| RULE0 | `SINGLE_TARGET` | 256 GB @ `0x0000_0000` | `0x0` | FPGA fabric (`r0s0` → `fpga_mnoc_tgt` → `hps2fpga_bridge`) |

RULE1–RULE7 are disabled (`AT_RULE*_ENBL = "false"`). The window base and the target offset are both `0`, so an address presented to `hps_mnoc_init` appears unchanged on the fabric-facing `hps2fpga_bridge` interface, truncated to 40 bits.

Fabric targets on this bridge reside at the **fabric offset with no bridge base added**. The 256 KB FPGA on-chip memory is located at `0x0000_0000`. On LWHPS2FPGA, `0x0000_0000` is the SDM window and fabric access uses the `0x0800_0000` base.

### Notes for HPS2FPGA (H2F) data width

The H2F path uses different data widths on the HPS-facing and fabric-facing sides:

| Side | Width | Notes |
|------|-------|--------|
| HPS / SoC (manager BFM) | 256-bit | Full beat = 32 bytes; narrow beat = 16 bytes (128-bit) |
| FPGA fabric bridge | 512-bit | Fabric-side `hps2fpga_bridge` data/strobe |

An internal NoC stage converts between 256-bit and 512-bit (`NARROW_PACKING_EN`). This conversion adds latency and represents an intentional tradeoff among power, timing, and fabric standardization rather than a defect.

For simulation, drive and check transfers at the **256-bit** HPS-facing width. Driving or checking 512-bit transfers from the manager BFM is not valid.

## Fabric Subsystem

The fabric subsystem instantiates the HPS2FPGA and LWHPS2FPGA bridges, 256 KB of on-chip memory, a system ID, and PIO for the user LEDs, push buttons, and DIP switches.

### Peripherals

Offsets are on the peripheral bridge behind LWHPS2FPGA. From the HPS side, add bridge base `0x0800_0000`.

| Peripheral | Address Offset | Size (bytes) | Attribute |
| :-- | :-- | :-- | :-- |
| sysid | 0x0001_0000 | 8 | Unique system ID |
| led_pio | 0x0001_0080 | 16 | LED outputs |
| button_pio | 0x0001_0060 | 16 | Push button inputs |
| dipsw_pio | 0x0001_0070 | 16 | DIP switch inputs |

The 256 KB on-chip memory sits on HPS2FPGA at fabric offset `0x0000_0000`.

#### Notes

- This revision uses four user DIP switch inputs, four user push-button inputs, and four LED outputs on the FPGA pins of the Agilex 27 Development Kit OOBE design. These counts may change in later board or pinout revisions.
- The lower three LED bits are available to logic in the fabric. The most significant bit drives a heartbeat LED in the design top module. It blinks after the FPGA is configured.
- Example HPS address: sysid at `0x0801_0000`.

## Hardware build

Compile the design from **this design directory** with Quartus available on `PATH`:

```bash
make build
```

Alternatively, open `top.qpf` in Quartus Prime and compile the project.

In this project, `make build` runs the full Quartus compilation (synthesis, place-and-route, and timing analysis), but skips the Assembler and Power Analyzer (`USE_ELAB_ONLY_FLOW := 0` and `USE_ASM_AND_POW_FLOW := 0` in `project_config.mk`). No programming bitstream (SOF) or core RBF is generated; the `.sof` and `.core.rbf` files in `output_files/` are empty placeholders.

## Simulation

A testbench is provided in the `sim/` folder.

1. **Prepare simulation fileset and scripts** — From this design directory, run:

```bash
make prep
```

Generates the simulation fileset and scripts for the testbench. Not needed if `make build` has already been run.

2. **Run the simulation** — from the `sim/` directory, run the script for the required simulator:

For VCS (3-step) simulator,

```bash
./runvcs.sh
```

For QuestaSim and Questa FE simulator,

```bash
./runquesta.sh
```

For Xcelium simulator,

```bash
./runxcelium.sh
```

To run preparation and the default VCS flow in one step from this design directory:

```bash
make sim
```

## Known limitations

- This delivery is the FPGA design. HPS software stacks and Simics are not included.
- The Assembler and Power Analyzer are disabled (`USE_ASM_AND_POW_FLOW := 0` in `project_config.mk`). `make build` completes place-and-route and timing analysis but does not generate a programming bitstream (SOF) or core RBF.
- HPS memory-facing interfaces and the EMIF connection are disabled. There is no external DRAM in this design.
- The HPS pin mux and Config QHIP settings are reference values and may change for production silicon and board bring-up.
- Config QHIP reports unconnected-input warnings for valid write-only and read-only usage.
