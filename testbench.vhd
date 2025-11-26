library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity testbench is
end testbench;

architecture rtl of testbench is

    signal clk : std_logic := '0';
    signal rst : std_logic := '0';
    signal gt_refclk_p : std_logic_vector(0 to 0) := (others => '0');
    signal gt_refclk_n : std_logic_vector(0 to 0) := (others => '0');

    signal dut_gt_rxp_in_0 : std_logic;
    signal dut_gt_rxn_in_0 : std_logic;
    signal dut_gt_txp_out_0 : std_logic;
    signal dut_gt_txn_out_0 : std_logic;

    signal tester_gt_rxp_in_0 : std_logic;
    signal tester_gt_rxn_in_0 : std_logic;
    signal tester_gt_txp_out_0 : std_logic;
    signal tester_gt_txn_out_0 : std_logic;

    signal dut_stat_rx_status_0 : std_logic;
    signal dut_stat_rx_hi_ber_0 : std_logic;
    signal dut_stat_rx_block_lock_0 : std_logic;
    signal dut_stat_tx_local_fault_0 : std_logic;

    signal tester_stat_rx_status_0 : std_logic;
    signal tester_stat_rx_hi_ber_0 : std_logic;
    signal tester_stat_rx_block_lock_0 : std_logic;
    signal tester_stat_tx_local_fault_0 : std_logic;

begin

    clk <= not clk after 3.2 ns;
    gt_refclk_p(0) <= not gt_refclk_p(0) after 3.2 ns;
    gt_refclk_n(0) <= not gt_refclk_p(0);

    process begin
        rst <= '1';
        wait for 100 ns;
        rst <= '0';
        wait;
    end process;

    dut_inst : entity work.ethernet_core
        port map (
            clk => clk,
            rst => rst,
            gt_refclk_p => gt_refclk_p,
            gt_refclk_n => gt_refclk_n,
            gt_rxp_in_0 => dut_gt_rxp_in_0,
            gt_rxn_in_0 => dut_gt_rxn_in_0,
            gt_txp_out_0 => dut_gt_txp_out_0,
            gt_txn_out_0 => dut_gt_txn_out_0,
            stat_rx_status_0 => dut_stat_rx_status_0,
            stat_rx_hi_ber_0 => dut_stat_rx_hi_ber_0,
            stat_rx_block_lock_0 => dut_stat_rx_block_lock_0,
            stat_tx_local_fault_0 => dut_stat_tx_local_fault_0
        );

    tester_inst : entity work.ethernet_tester
        port map (
            clk => clk,
            rst => rst,
            gt_refclk_p => gt_refclk_p,
            gt_refclk_n => gt_refclk_n,
            gt_rxp_in_0 => tester_gt_rxp_in_0,
            gt_rxn_in_0 => tester_gt_rxn_in_0,
            gt_txp_out_0 => tester_gt_txp_out_0,
            gt_txn_out_0 => tester_gt_txn_out_0,
            stat_rx_status_0 => tester_stat_rx_status_0,
            stat_rx_hi_ber_0 => tester_stat_rx_hi_ber_0,
            stat_rx_block_lock_0 => tester_stat_rx_block_lock_0,
            stat_tx_local_fault_0 => tester_stat_tx_local_fault_0
        );

    dut_gt_rxp_in_0 <= tester_gt_txp_out_0;
    dut_gt_rxn_in_0 <= tester_gt_txn_out_0;
    tester_gt_rxp_in_0 <= dut_gt_txp_out_0;
    tester_gt_rxn_in_0 <= dut_gt_txn_out_0;

end rtl;