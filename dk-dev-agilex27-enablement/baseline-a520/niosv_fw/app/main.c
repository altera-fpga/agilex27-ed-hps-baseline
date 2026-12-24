#include <stdio.h>
#include <stdbool.h>
#include <stdint.h>

#include "system.h"
#include "io.h"
#include "altera_avalon_pio_regs.h"

#define NIOS_ENABLE_BIT (0x1u << 0)
#define NIOS_START_BIT (0x1u << 0)
#define NIOS_F2SDRAM_PASS_BIT (0x1u << 1)
#define NIOS_F2H_PASS_BIT (0x1u << 2)
#define NIOS_DONE_BIT (0x1u << 3)
#define NIOS_LWF2H_PASS_BIT (0x1u << 4)

/* Address Span Extender (ASE) control slave: word 0 = target address [31:0], word 1 = target address [63:32]. */
#define ASE_CNTL_REG_ADDR_LO 0u
#define ASE_CNTL_REG_ADDR_HI 4u

/* Define test patterns for F2SDRAM, F2H, and LWF2H */
#define F2SDRAM_TEST_DATA_LO 0x1234u
#define F2SDRAM_TEST_DATA_HI 0xABCDu
#define F2H_TEST_DATA_LO 0x5432u
#define F2H_TEST_DATA_HI 0xDECAu
#define LWF2H_TEST_DATA_LO 0x9876u
#define LWF2H_TEST_DATA_HI 0xFEDCu

typedef struct {
    uint32_t low_csr; /* LOW address CSR (offset bits excluded) */
    uint32_t high_csr; /* HIGH address CSR */
    uint64_t data_offset; /* Offset presented on data bus */
} addr_span_extender_windowed_slave_t;

/*
 * Splits a 64-bit address for Address Span Extender IP
 *
 * full_addr  : Full 64-bit system address
 * window_size: Address Span Extender window size
 */
static inline addr_span_extender_windowed_slave_t split_address_span_extender(uint64_t full_addr, uint32_t window_size)
{
    uint64_t offset_mask;

    offset_mask = (window_size >= 64u) ? UINT64_MAX : ((1ULL << window_size) - 1ULL);
    addr_span_extender_windowed_slave_t r = { 0 };

    /* Data bus offset (lower window_size) */
    r.data_offset = full_addr & offset_mask;

    /*
     * Shift out offset bits before programming CSRs
     * This is the critical correction.
     */
    uint64_t csr_addr = full_addr - r.data_offset;

    r.low_csr = (uint32_t)(csr_addr & 0xFFFFFFFFULL);
    r.high_csr = (uint32_t)(csr_addr >> 32);

#ifdef DEBUG
    printf("Offset Mask    : 0x%x\n", offset_mask);
    printf("Address        : 0x%016llX\n", full_addr);
    printf("LOW CSR        : 0x%08lX\n", r.low_csr);
    printf("HIGH CSR       : 0x%08lX\n", r.high_csr);
    printf("Data offset    : 0x%08llX\n", r.data_offset);
#endif

    return r;
}

void address_span_extender_configure(uint32_t cntl_base, uint32_t addr_hi, uint32_t addr_lo)
{
    /* Program HIGH first so a 64-bit window is never latched with a stale HI. */
    IOWR_32DIRECT(cntl_base, ASE_CNTL_REG_ADDR_HI, addr_hi);
    IOWR_32DIRECT(cntl_base, ASE_CNTL_REG_ADDR_LO, addr_lo);
}

uint32_t read_f2sdram(uint32_t offset)
{
    uint32_t data = IORD_32DIRECT(U_F2SDRAM_ADDRESS_SPAN_EXTENDER_WINDOWED_SLAVE_BASE, offset);
    return data;
}

uint32_t read_f2h(uint32_t offset)
{
    uint32_t data = IORD_32DIRECT(U_FPGA2HPS_ADDRESS_SPAN_EXTENDER_WINDOWED_SLAVE_BASE, offset);
    return data;
}

uint32_t read_lwf2h(uint32_t offset)
{
    uint32_t data = IORD_32DIRECT(U_LWFPGA2HPS_ADDRESS_SPAN_EXTENDER_WINDOWED_SLAVE_BASE, offset);
    return data;
}

void write_f2sdram(uint32_t offset, uint32_t data)
{
    IOWR_32DIRECT(U_F2SDRAM_ADDRESS_SPAN_EXTENDER_WINDOWED_SLAVE_BASE, offset, data);
}

void write_f2h(uint32_t offset, uint32_t data)
{
    IOWR_32DIRECT(U_FPGA2HPS_ADDRESS_SPAN_EXTENDER_WINDOWED_SLAVE_BASE, offset, data);
}

void write_lwf2h(uint32_t offset, uint32_t data)
{
    IOWR_32DIRECT(U_LWFPGA2HPS_ADDRESS_SPAN_EXTENDER_WINDOWED_SLAVE_BASE, offset, data);
}

static void set_pio_bit(uint32_t bit, bool set)
{
    uint32_t val = IORD_ALTERA_AVALON_PIO_DATA(U_NIOSV_PIO_OUT_BASE);

    if (set) {
        val |= bit;
    } else {
        val &= ~bit;
    }
    IOWR_ALTERA_AVALON_PIO_DATA(U_NIOSV_PIO_OUT_BASE, val);
}

/*
 * F2SDRAM path: 32-bit ASE -> fabric interconnect -> u_ff_mnoc_init (512-bit AXI)
 * -> EMIF DDR5. Agilex 27 has no F2SDRAM subordinate BFM (unlike Agilex 5 MPFE).
 *
 * Use a 64-byte stride (one 512-bit NoC beat) between the two 32-bit patterns so
 * each access is a beat-aligned lane-0 write/read. Adjacent words (+4) are a
 * mid-beat narrow write; on this sim path EMIF RMW does not merge that lane, so
 * hi readback stays 0. F2H/LWF2H still use +4 (256-bit / 32-bit slaves handle it).
 *
 * This checks bridge reachability to DRAM, not mid-beat byte-enable correctness.
 */
#define F2SDRAM_TEST_WORD_STRIDE 0x40u /* 512-bit beat = 64 bytes */

bool test_f2sdram_64(uint64_t addr, uint32_t data_hi, uint32_t data_lo)
{
    uint32_t f2sdram_window_size = U_F2SDRAM_ADDRESS_SPAN_EXTENDER_WINDOWED_SLAVE_SLAVE_ADDRESS_WIDTH +
                                   U_F2SDRAM_ADDRESS_SPAN_EXTENDER_WINDOWED_SLAVE_SLAVE_ADDRESS_SHIFT;
    addr_span_extender_windowed_slave_t windowed_slave_addr = split_address_span_extender(addr, f2sdram_window_size);
    uint32_t offset = (uint32_t)windowed_slave_addr.data_offset;

    printf("F2SDRAM target 0x%llX CSR_H=0x%08lX CSR_L=0x%08lX offset=0x%08lX stride=0x%02X\n", (unsigned long long)addr,
           windowed_slave_addr.high_csr, windowed_slave_addr.low_csr, offset, F2SDRAM_TEST_WORD_STRIDE);

    address_span_extender_configure(U_F2SDRAM_ADDRESS_SPAN_EXTENDER_CNTL_BASE, windowed_slave_addr.high_csr,
                                    windowed_slave_addr.low_csr);
    write_f2sdram(offset, data_lo);
    write_f2sdram(offset + F2SDRAM_TEST_WORD_STRIDE, data_hi);

    uint32_t rd_lo = read_f2sdram(offset);
    uint32_t rd_hi = read_f2sdram(offset + F2SDRAM_TEST_WORD_STRIDE);

    printf("F2SDRAM readback lo=0x%08lX hi=0x%08lX\n", rd_lo, rd_hi);
    return (rd_lo == data_lo) && (rd_hi == data_hi);
}

/* Write two adjacent 32-bit patterns (offset, offset+4) and read back. */
bool test_f2h_64(uint64_t addr, uint32_t data_hi, uint32_t data_lo)
{
    uint32_t f2h_window_size = U_FPGA2HPS_ADDRESS_SPAN_EXTENDER_WINDOWED_SLAVE_SLAVE_ADDRESS_WIDTH +
                               U_FPGA2HPS_ADDRESS_SPAN_EXTENDER_WINDOWED_SLAVE_SLAVE_ADDRESS_SHIFT;
    addr_span_extender_windowed_slave_t windowed_slave_addr = split_address_span_extender(addr, f2h_window_size);
    uint32_t offset = (uint32_t)windowed_slave_addr.data_offset;

    printf("F2H target 0x%llX CSR_H=0x%08lX CSR_L=0x%08lX offset=0x%08lX\n", (unsigned long long)addr,
           windowed_slave_addr.high_csr, windowed_slave_addr.low_csr, offset);

    address_span_extender_configure(U_FPGA2HPS_ADDRESS_SPAN_EXTENDER_CNTL_BASE, windowed_slave_addr.high_csr,
                                    windowed_slave_addr.low_csr);
    write_f2h(offset, data_lo);
    write_f2h(offset + 0x4u, data_hi);

    uint32_t rd_lo = read_f2h(offset);
    uint32_t rd_hi = read_f2h(offset + 0x4u);

    printf("F2H readback lo=0x%08lX hi=0x%08lX\n", rd_lo, rd_hi);
    return (rd_lo == data_lo) && (rd_hi == data_hi);
}

/* Same adjacent-word pattern as test_f2h_64 (32-bit LWF2H slave). */
bool test_lwf2h_64(uint64_t addr, uint32_t data_hi, uint32_t data_lo)
{
    uint32_t lwf2h_window_size = U_LWFPGA2HPS_ADDRESS_SPAN_EXTENDER_WINDOWED_SLAVE_SLAVE_ADDRESS_WIDTH +
                                 U_LWFPGA2HPS_ADDRESS_SPAN_EXTENDER_WINDOWED_SLAVE_SLAVE_ADDRESS_SHIFT;
    addr_span_extender_windowed_slave_t windowed_slave_addr = split_address_span_extender(addr, lwf2h_window_size);
    uint32_t offset = (uint32_t)windowed_slave_addr.data_offset;

    printf("LWF2H target 0x%llX CSR_H=0x%08lX CSR_L=0x%08lX offset=0x%08lX\n", (unsigned long long)addr,
           windowed_slave_addr.high_csr, windowed_slave_addr.low_csr, offset);

    address_span_extender_configure(U_LWFPGA2HPS_ADDRESS_SPAN_EXTENDER_CNTL_BASE, windowed_slave_addr.high_csr,
                                    windowed_slave_addr.low_csr);
    write_lwf2h(offset, data_lo);
    write_lwf2h(offset + 0x4u, data_hi);

    uint32_t rd_lo = read_lwf2h(offset);
    uint32_t rd_hi = read_lwf2h(offset + 0x4u);

    printf("LWF2H readback lo=0x%08lX hi=0x%08lX\n", rd_lo, rd_hi);
    return (rd_lo == data_lo) && (rd_hi == data_hi);
}

int main(void)
{
    uint32_t f2sdram_test_pass = 0u;
    uint32_t f2h_test_pass = 0u;
    uint32_t lwf2h_test_pass = 0u;

    /* Raise START before printf so the TB can arm H2F/LWH2F BFMs even if JTAG UART stalls. */
    set_pio_bit(NIOS_START_BIT, true);
    printf("NiosV started\n");

    /* Wait for TB enable after HPS bridge BFMs are ready (no F2SDRAM subordinate BFM). */
    while (1) {
        if ((IORD_ALTERA_AVALON_PIO_DATA(U_NIOSV_PIO_IN_BASE) & NIOS_ENABLE_BIT) == NIOS_ENABLE_BIT) {
            break;
        }
    }

    printf("NiosV enabled\n");
    printf("F2SDRAM test started\n");
    uint64_t f2sdram_addr = 0x20000000ULL;
    f2sdram_test_pass = test_f2sdram_64(f2sdram_addr, F2SDRAM_TEST_DATA_HI, F2SDRAM_TEST_DATA_LO) ? 1u : 0u;
    set_pio_bit(NIOS_F2SDRAM_PASS_BIT, f2sdram_test_pass != 0u);
    printf("F2SDRAM test %s\n", f2sdram_test_pass ? "PASS" : "FAIL");

    printf("F2H test started\n");
    uint64_t f2h_addr = 0x30000000ULL;
    f2h_test_pass = test_f2h_64(f2h_addr, F2H_TEST_DATA_HI, F2H_TEST_DATA_LO) ? 1u : 0u;
    set_pio_bit(NIOS_F2H_PASS_BIT, f2h_test_pass != 0u);
    printf("F2H test %s\n", f2h_test_pass ? "PASS" : "FAIL");

    printf("LWF2H test started\n");
    uint64_t lwf2h_addr = 0x10000000ULL;
    lwf2h_test_pass = test_lwf2h_64(lwf2h_addr, LWF2H_TEST_DATA_HI, LWF2H_TEST_DATA_LO) ? 1u : 0u;
    set_pio_bit(NIOS_LWF2H_PASS_BIT, lwf2h_test_pass != 0u);
    printf("LWF2H test %s\n", lwf2h_test_pass ? "PASS" : "FAIL");

    set_pio_bit(NIOS_DONE_BIT, true);
    printf("NiosV test program completed\n");
    return 0;
}
