# Set the default time format
set_time_format -unit ns -decimal_places 3

# Create shorthand names for clocks
set MAIN_CLOCK [get_clocks {u_baseline_top|u_shell_subsys|u_clks_and_rsts|u_clks_and_rsts|u_sys_pll|iopll_0_outclk0}]

# Board HPS 100 MHz reference (async to FPGA IOPLL)
create_clock -name hps_ext_100m_clk -period 10.000 [get_ports {hps_ext_100m_clk_clk}]

# Cut async HPS↔FPGA transfers (setup: lsp_sys_free_clk, removal: eosc1_boot_clk, plus HPS refclk).
set_clock_groups -asynchronous -group $MAIN_CLOCK -group [get_clocks {lsp_sys_free_clk eosc1_boot_clk hps_ext_100m_clk}]

# JTAG TCK is async to all other clocks; JTAG UART and SLD debug fabric synchronize internally.
set_clock_groups -asynchronous -group [get_clocks {cfgip_jtag_tck}]

# Human-speed GPIO: mark constrained without a virtual clock.
# A5E ddrless uses MAIN_CLOCK_virt + set_input/output_delay; on this design that
# creates ~16 ns hold fails (virtual clock latency 0 vs IOPLL clock path latency).
set_false_path -from [get_ports {fpga_user_push_buttons[*]}]
set_false_path -from [get_ports {fpga_user_switches[*]}]
set_false_path -to   [get_ports {fpga_user_leds[*]}]

# Use -no_synchronizer for the following intra-clock false paths
set_false_path -no_synchronizer -from [get_registers {*|u_clks_and_rsts|u_clks_and_rsts|fpga_reset_n_sync|dreg[1]}] -to [get_registers {*u_fabric_subsys|rst_controller|alt_rst_sync_uq1|altera_reset_synchronizer_int_chain[1]}]

# HPS ff_macro_p2c periphery-to-core hyper-registers (fixed silicon path); pending IP SDC fix
set_false_path -hold -to [get_registers {*|hps_720_520_component|ccu_gen.f2soc_core_gen.f2soc_rdyl_gen.*_ff_inst|in_data_reg*}]

# DDR5 memory pins are timed by the hard EMIF PHY/calibration, not core STA
set_false_path -from [get_ports {emif_ddr5_0_mem_*}]
set_false_path -to   [get_ports {emif_ddr5_0_mem_*}]
