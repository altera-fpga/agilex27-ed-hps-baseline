`timescale 1 ps / 1 ps
//
`default_nettype none

module baseline_a520 (
    // User switches and LEDs
    output wire [4-1:0] fpga_user_leds,
    input  wire [4-1:0] fpga_user_switches,
    input  wire [4-1:0] fpga_user_push_buttons,

    // Memory Subsystem
    output wire [ 0:0] emif_ddr5_0_mem_ch0_mem_cs_n,
    output wire [12:0] emif_ddr5_0_mem_ch0_mem_ca,
    inout  wire [31:0] emif_ddr5_0_mem_ch0_mem_dq,
    inout  wire [ 3:0] emif_ddr5_0_mem_ch0_mem_dqs_t,
    inout  wire [ 3:0] emif_ddr5_0_mem_ch0_mem_dqs_c,
    input  wire        emif_ddr5_0_mem_ch0_mem_alert_n,
    output wire [ 0:0] emif_ddr5_0_mem_ck_ch0_mem_ck_t,
    output wire [ 0:0] emif_ddr5_0_mem_ck_ch0_mem_ck_c,
    output wire        emif_ddr5_0_mem_reset_n_mem_reset_n,
    input  wire        emif_ddr5_0_mem_ref_clk_clk,

    //
    //HPS
    // HPS IO60 Peripherals
    input  wire hps_io_emac0_emac0_pps0,
    output wire hps_io_emac0_emac0_ppstrig0,
    input  wire hps_io_emac0_emac0_tx_clk,
    input  wire hps_io_emac0_emac0_tx_ctl,
    output wire hps_io_emac0_emac0_rx_clk,
    output wire hps_io_emac0_emac0_rx_ctl,
    input  wire hps_io_emac0_emac0_txd0,
    input  wire hps_io_emac0_emac0_txd1,
    output wire hps_io_emac0_emac0_rxd0,
    output wire hps_io_emac0_emac0_rxd1,
    input  wire hps_io_emac0_emac0_txd2,
    input  wire hps_io_emac0_emac0_txd3,
    output wire hps_io_emac0_emac0_rxd2,
    output wire hps_io_emac0_emac0_rxd3,
    inout  wire hps_io_gpioh1_gpioh1_io4,
    inout  wire hps_io_gpioh1_gpioh1_io14,
    inout  wire hps_io_gpioh1_gpioh1_io15,
    inout  wire hps_io_gpioh1_gpioh1_io16,
    inout  wire hps_io_gpioh1_gpioh1_io17,
    inout  wire hps_io_gpioh1_gpioh1_io20,
    inout  wire hps_io_i2c1_i2c1_sda,
    inout  wire hps_io_i2c1_i2c1_scl,
    inout  wire hps_io_i3c1_i3c1_sda,
    inout  wire hps_io_i3c1_i3c1_scl,
    input  wire hps_io_i3c1_i3c1_sda_pullup_en,
    output wire hps_io_jtag_jtag_tck,
    output wire hps_io_jtag_jtag_tms,
    input  wire hps_io_jtag_jtag_tdo,
    output wire hps_io_jtag_jtag_tdi,
    inout  wire hps_io_mdio0_mdio0_mdio,
    input  wire hps_io_mdio0_mdio0_mdc,
    inout  wire hps_io_sdemmc1_sdemmc1_data0,
    inout  wire hps_io_sdemmc1_sdemmc1_data1,
    input  wire hps_io_sdemmc1_sdemmc1_clk,
    inout  wire hps_io_sdemmc1_sdemmc1_data2,
    inout  wire hps_io_sdemmc1_sdemmc1_data3,
    inout  wire hps_io_sdemmc1_sdemmc1_cmd,
    input  wire hps_io_spim0_spim0_clk,
    input  wire hps_io_spim0_spim0_mosi,
    output wire hps_io_spim0_spim0_miso,
    input  wire hps_io_spim0_spim0_ss0_n,
    input  wire hps_io_uart0_uart0_tx,
    output wire hps_io_uart0_uart0_rx,
    output wire hps_io_usb31_usb31_clk,
    input  wire hps_io_usb31_usb31_stp,
    output wire hps_io_usb31_usb31_dir,
    inout  wire hps_io_usb31_usb31_data0,
    inout  wire hps_io_usb31_usb31_data1,
    output wire hps_io_usb31_usb31_nxt,
    inout  wire hps_io_usb31_usb31_data2,
    inout  wire hps_io_usb31_usb31_data3,
    inout  wire hps_io_usb31_usb31_data4,
    inout  wire hps_io_usb31_usb31_data5,
    inout  wire hps_io_usb31_usb31_data6,
    inout  wire hps_io_usb31_usb31_data7,
    input  wire hps_io_usb31phy_usb31phy_vbus_ctrl,
    output wire hps_io_usb31phy_usb31phy_usb31_id,
    output wire hps_io_usb31phy_usb31phy_vbus_det,
    output wire hps_io_usb31phy_usb31phy_over_curr,
    input  wire hps_io_usb31phy_usb31phy_usb2_rst_n,
    input  wire hps_reset_in_reset,
    input  wire hps_ext_100m_clk_clk,

    // HPS fabric peripherials
    input  wire usb_pipe3_phy_ref_pad_clk_m,
    input  wire usb_pipe3_phy_ref_pad_clk_p,
    input  wire usb_pipe3_phy_resref_bidir_in,
    input  wire usb_pipe3_phy_rx_m,
    input  wire usb_pipe3_phy_rx_p,
    output wire usb_pipe3_phy_resref_bidir_out,
    output wire usb_pipe3_phy_tx_m,
    output wire usb_pipe3_phy_tx_p,

    input wire emac_ptp_ref_clk_clk,

    // sdm io
    output wire sdmio_1_jtag_tdo_out,
    input  wire sdmio_2_jtag_tck_in,
    input  wire sdmio_3_jtag_tdi_in,
    input  wire sdmio_4_jtag_tms_in,
    input  wire sdmio_6_ref_refclk_in,

    // External FPGA Reset
    input wire fpga_reset_n
);
    // Constants
    localparam LED_PIO_WIDTH = 32;
    localparam DIPSW_PIO_WIDTH = 32;
    localparam BUTTONS_PIO_WIDTH = 32;

    // Clock and Reset
    wire sys_clk_100;
    wire sys_clk_100_reset_n;
    // use osc clock from config qhip as fpga clock.
    wire pll_refclk_100;

    wire [31:0] niosv_pio_in;
    // Set this bit to enable the NiosV firmware. Disabled by default.
    wire nios_enable = 1'b0;
    assign niosv_pio_in = {31'b0, nios_enable};

    wire [31:0] niosv_pio_out;
    wire nios_start;
    wire nios_done;
    wire nios_f2sdram_pass;
    wire nios_f2h_pass;
    wire nios_lwf2h_pass;
    assign nios_start = niosv_pio_out[0];
    assign nios_f2sdram_pass = niosv_pio_out[1];
    assign nios_f2h_pass = niosv_pio_out[2];
    assign nios_done = niosv_pio_out[3];
    assign nios_lwf2h_pass = niosv_pio_out[4];

    // Debounce logic to clean out push button glitches within 1ms
    wire [BUTTONS_PIO_WIDTH-1:0] fpga_debounced_buttons;
    wire [BUTTONS_PIO_WIDTH-1:0] fpga_push_buttons;
    assign fpga_push_buttons = {
        {BUTTONS_PIO_WIDTH - $size(fpga_user_push_buttons) {1'b0}}, fpga_user_push_buttons
    };

    debounce #(
        .WIDTH        (32),
        .POLARITY     ("LOW"),
        .TIMEOUT      (10000),  // at 100MHz this is a debounce time of 1ms
        .TIMEOUT_WIDTH(32)      // ceil(log2(TIMEOUT))
    ) debounce_inst (
        .clk     (sys_clk_100),
        .reset_n (sys_clk_100_reset_n),
        .data_in (fpga_push_buttons),
        .data_out(fpga_debounced_buttons)
    );

    // Assign DIPSW I/O
    wire [DIPSW_PIO_WIDTH-1:0] fpga_switches;
    assign fpga_switches = {
        {DIPSW_PIO_WIDTH - $size(fpga_user_switches) {1'b0}}, fpga_user_switches
    };

    // Create a heartbeat counter
    reg [22:0] heartbeat_count;
    always @(posedge sys_clk_100) begin
        if (!sys_clk_100_reset_n) begin
            heartbeat_count <= '0;
        end else begin
            heartbeat_count <= heartbeat_count + 23'd1;
        end
    end

    // Create a heartbeat LED
    wire heartbeat_led;
    assign heartbeat_led = heartbeat_count[22];

    // LED PIO
    wire [LED_PIO_WIDTH-1:0] fpga_leds;

    // Drive the USER PIN LEDs to be the HPS LED outputs
    // in addition to the heartbeat LED
    assign fpga_user_leds = {heartbeat_led, fpga_leds[2:0]};

    // Tie off all fabric to HPS interrupts
    wire [31:0] fpga2hps_interrupts;
    assign fpga2hps_interrupts = '0;

    // Directly loop reset request signal to the reset acknowledge signals.
    logic h2f_warm_reset_handshake_reset_ack;
    logic h2f_warm_reset_handshake_reset_req;

    assign h2f_warm_reset_handshake_reset_ack = h2f_warm_reset_handshake_reset_req;

    // Baseline-A520 system top module
    baseline_top u_baseline_top (
        // Board PLL reference clock
        .fpga_clk_100_clk      (pll_refclk_100),
        .o_osc_100mhz_clk_clk  (pll_refclk_100),
        // External FPGA reset
        .fpga_reset_n_reset_n  (fpga_reset_n),
        // System clock and reset to FPGA
        .system_clk_clk        (sys_clk_100),
        .system_reset_n_reset_n(sys_clk_100_reset_n),

        // LEDs, Push Buttons and DIP Switches IOs
        .external_leds_export        (fpga_leds),
        .external_switches_export    (fpga_switches),
        .external_push_buttons_export(fpga_debounced_buttons),

        // Memory Subsystem
        .emif_ddr5_0_mem_ch0_mem_cs_n       (emif_ddr5_0_mem_ch0_mem_cs_n),
        .emif_ddr5_0_mem_ch0_mem_ca         (emif_ddr5_0_mem_ch0_mem_ca),
        .emif_ddr5_0_mem_ch0_mem_dq         (emif_ddr5_0_mem_ch0_mem_dq),
        .emif_ddr5_0_mem_ch0_mem_dqs_t      (emif_ddr5_0_mem_ch0_mem_dqs_t),
        .emif_ddr5_0_mem_ch0_mem_dqs_c      (emif_ddr5_0_mem_ch0_mem_dqs_c),
        .emif_ddr5_0_mem_ch0_mem_alert_n    (emif_ddr5_0_mem_ch0_mem_alert_n),
        .emif_ddr5_0_mem_ck_ch0_mem_ck_t    (emif_ddr5_0_mem_ck_ch0_mem_ck_t),
        .emif_ddr5_0_mem_ck_ch0_mem_ck_c    (emif_ddr5_0_mem_ck_ch0_mem_ck_c),
        .emif_ddr5_0_mem_reset_n_mem_reset_n(emif_ddr5_0_mem_reset_n_mem_reset_n),
        .emif_ddr5_0_mem_ref_clk_clk        (emif_ddr5_0_mem_ref_clk_clk),

        //
        //HPS
        .h2f_warm_reset_handshake_reset_req (h2f_warm_reset_handshake_reset_req),
        .h2f_warm_reset_handshake_reset_ack (h2f_warm_reset_handshake_reset_ack),
        .usb_pipe3_phy_ref_pad_clk_m        (usb_pipe3_phy_ref_pad_clk_m),
        .usb_pipe3_phy_ref_pad_clk_p        (usb_pipe3_phy_ref_pad_clk_p),
        .usb_pipe3_phy_resref_bidir_in      (usb_pipe3_phy_resref_bidir_in),
        .usb_pipe3_phy_rx_m                 (usb_pipe3_phy_rx_m),
        .usb_pipe3_phy_rx_p                 (usb_pipe3_phy_rx_p),
        .usb_pipe3_phy_resref_bidir_out     (usb_pipe3_phy_resref_bidir_out),
        .usb_pipe3_phy_tx_m                 (usb_pipe3_phy_tx_m),
        .usb_pipe3_phy_tx_p                 (usb_pipe3_phy_tx_p),
        .emac_ptp_ref_clk_clk               (emac_ptp_ref_clk_clk),
        .hps_io_emac0_emac0_pps0            (hps_io_emac0_emac0_pps0),
        .hps_io_emac0_emac0_ppstrig0        (hps_io_emac0_emac0_ppstrig0),
        .hps_io_emac0_emac0_tx_clk          (hps_io_emac0_emac0_tx_clk),
        .hps_io_emac0_emac0_tx_ctl          (hps_io_emac0_emac0_tx_ctl),
        .hps_io_emac0_emac0_rx_clk          (hps_io_emac0_emac0_rx_clk),
        .hps_io_emac0_emac0_rx_ctl          (hps_io_emac0_emac0_rx_ctl),
        .hps_io_emac0_emac0_txd0            (hps_io_emac0_emac0_txd0),
        .hps_io_emac0_emac0_txd1            (hps_io_emac0_emac0_txd1),
        .hps_io_emac0_emac0_rxd0            (hps_io_emac0_emac0_rxd0),
        .hps_io_emac0_emac0_rxd1            (hps_io_emac0_emac0_rxd1),
        .hps_io_emac0_emac0_txd2            (hps_io_emac0_emac0_txd2),
        .hps_io_emac0_emac0_txd3            (hps_io_emac0_emac0_txd3),
        .hps_io_emac0_emac0_rxd2            (hps_io_emac0_emac0_rxd2),
        .hps_io_emac0_emac0_rxd3            (hps_io_emac0_emac0_rxd3),
        .hps_io_gpioh1_gpioh1_io4           (hps_io_gpioh1_gpioh1_io4),
        .hps_io_gpioh1_gpioh1_io14          (hps_io_gpioh1_gpioh1_io14),
        .hps_io_gpioh1_gpioh1_io15          (hps_io_gpioh1_gpioh1_io15),
        .hps_io_gpioh1_gpioh1_io16          (hps_io_gpioh1_gpioh1_io16),
        .hps_io_gpioh1_gpioh1_io17          (hps_io_gpioh1_gpioh1_io17),
        .hps_io_gpioh1_gpioh1_io20          (hps_io_gpioh1_gpioh1_io20),
        .hps_io_i2c1_i2c1_sda               (hps_io_i2c1_i2c1_sda),
        .hps_io_i2c1_i2c1_scl               (hps_io_i2c1_i2c1_scl),
        .hps_io_i3c1_i3c1_sda               (hps_io_i3c1_i3c1_sda),
        .hps_io_i3c1_i3c1_scl               (hps_io_i3c1_i3c1_scl),
        .hps_io_i3c1_i3c1_sda_pullup_en     (hps_io_i3c1_i3c1_sda_pullup_en),
        .hps_io_jtag_jtag_tck               (hps_io_jtag_jtag_tck),
        .hps_io_jtag_jtag_tms               (hps_io_jtag_jtag_tms),
        .hps_io_jtag_jtag_tdo               (hps_io_jtag_jtag_tdo),
        .hps_io_jtag_jtag_tdi               (hps_io_jtag_jtag_tdi),
        .hps_io_mdio0_mdio0_mdio            (hps_io_mdio0_mdio0_mdio),
        .hps_io_mdio0_mdio0_mdc             (hps_io_mdio0_mdio0_mdc),
        .hps_io_sdemmc1_sdemmc1_data0       (hps_io_sdemmc1_sdemmc1_data0),
        .hps_io_sdemmc1_sdemmc1_data1       (hps_io_sdemmc1_sdemmc1_data1),
        .hps_io_sdemmc1_sdemmc1_clk         (hps_io_sdemmc1_sdemmc1_clk),
        .hps_io_sdemmc1_sdemmc1_data2       (hps_io_sdemmc1_sdemmc1_data2),
        .hps_io_sdemmc1_sdemmc1_data3       (hps_io_sdemmc1_sdemmc1_data3),
        .hps_io_sdemmc1_sdemmc1_cmd         (hps_io_sdemmc1_sdemmc1_cmd),
        .hps_io_spim0_spim0_clk             (hps_io_spim0_spim0_clk),
        .hps_io_spim0_spim0_mosi            (hps_io_spim0_spim0_mosi),
        .hps_io_spim0_spim0_miso            (hps_io_spim0_spim0_miso),
        .hps_io_spim0_spim0_ss0_n           (hps_io_spim0_spim0_ss0_n),
        .hps_io_uart0_uart0_tx              (hps_io_uart0_uart0_tx),
        .hps_io_uart0_uart0_rx              (hps_io_uart0_uart0_rx),
        .hps_io_usb31_usb31_clk             (hps_io_usb31_usb31_clk),
        .hps_io_usb31_usb31_stp             (hps_io_usb31_usb31_stp),
        .hps_io_usb31_usb31_dir             (hps_io_usb31_usb31_dir),
        .hps_io_usb31_usb31_data0           (hps_io_usb31_usb31_data0),
        .hps_io_usb31_usb31_data1           (hps_io_usb31_usb31_data1),
        .hps_io_usb31_usb31_nxt             (hps_io_usb31_usb31_nxt),
        .hps_io_usb31_usb31_data2           (hps_io_usb31_usb31_data2),
        .hps_io_usb31_usb31_data3           (hps_io_usb31_usb31_data3),
        .hps_io_usb31_usb31_data4           (hps_io_usb31_usb31_data4),
        .hps_io_usb31_usb31_data5           (hps_io_usb31_usb31_data5),
        .hps_io_usb31_usb31_data6           (hps_io_usb31_usb31_data6),
        .hps_io_usb31_usb31_data7           (hps_io_usb31_usb31_data7),
        .hps_io_usb31phy_usb31phy_vbus_ctrl (hps_io_usb31phy_usb31phy_vbus_ctrl),
        .hps_io_usb31phy_usb31phy_usb31_id  (hps_io_usb31phy_usb31phy_usb31_id),
        .hps_io_usb31phy_usb31phy_vbus_det  (hps_io_usb31phy_usb31phy_vbus_det),
        .hps_io_usb31phy_usb31phy_over_curr (hps_io_usb31phy_usb31phy_over_curr),
        .hps_io_usb31phy_usb31phy_usb2_rst_n(hps_io_usb31phy_usb31phy_usb2_rst_n),
        .hps_reset_in_reset                 (hps_reset_in_reset),
        .hps_ext_100m_clk_clk               (hps_ext_100m_clk_clk),

        // Interrupts
        .f2h_interrupt_irq1_irq(fpga2hps_interrupts),

        // Config QHIP
        .sdmio_1_jtag_tdo_out (sdmio_1_jtag_tdo_out),
        .sdmio_2_jtag_tck_in  (sdmio_2_jtag_tck_in),
        .sdmio_3_jtag_tdi_in  (sdmio_3_jtag_tdi_in),
        .sdmio_4_jtag_tms_in  (sdmio_4_jtag_tms_in),
        .sdmio_6_ref_refclk_in(sdmio_6_ref_refclk_in),

        // NiosV subsys PIO
        .niosv_pio_in_export (niosv_pio_in),
        .niosv_pio_out_export(niosv_pio_out)
    );

endmodule
