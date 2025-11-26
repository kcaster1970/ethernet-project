library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity gtwizard_ultrascale_10g_with_pcs_pma is
  Port ( 
  
    --GTH I/O
    gt_refclk_p : in STD_LOGIC_VECTOR ( 0 to 0 ); --156.25MHz 
    gt_refclk_n : in STD_LOGIC_VECTOR ( 0 to 0 ); --156.25MHz 

    gt_rxp_in_0 : in STD_LOGIC;   --10G-KR Input
    gt_rxn_in_0 : in STD_LOGIC;   --10G-KR Input
    gt_txp_out_0 : out STD_LOGIC; --10G-KR Output
    gt_txn_out_0 : out STD_LOGIC; --10G-KR Output
    
    --MAC I/O
    user_tx_reset_0 : out STD_LOGIC; --Reset for User Logic
    tx_mii_clk_0 : out STD_LOGIC; --Clock for User Logic
    tx_mii_d_0 : in STD_LOGIC_VECTOR ( 63 downto 0 ); --Transmit XGMII/25GMII Data bus.
    tx_mii_c_0 : in STD_LOGIC_VECTOR ( 7 downto 0 ); --Transmit XGMII/25GMII Control bus.

    user_rx_reset_0 : out STD_LOGIC; --RX reset output for the user logic. 
    rx_mii_clk_0 : out STD_LOGIC; --Clock for User Logic, This is the reference clock for RX PCS stats. 156.25MHz 
    rx_mii_d_0 : out STD_LOGIC_VECTOR ( 63 downto 0 ); --Receive XGMII/25GMII Data bus.
    rx_mii_c_0 : out STD_LOGIC_VECTOR ( 7 downto 0 ); --Receie XGMII/25GMII Control bus.

    stat_rx_status_0 : out STD_LOGIC; --Indicates the link status
    stat_rx_hi_ber_0 : out STD_LOGIC; --When set to 1, the BER is too high as defined by the 802.3. 
    stat_rx_block_lock_0 : out STD_LOGIC; --A value of 1 indicates the corresponding lane has achieved a block lock
    stat_tx_local_fault_0 : out STD_LOGIC; -- A value of 1 indicates the transmit encoder state machine is in the TX_INIT state.

    reset_dclk : in STD_LOGIC; --Reset for the core. 
    dclk : in STD_LOGIC --This must be a free running input clock

  );
end gtwizard_ultrascale_10g_with_pcs_pma;

architecture behavioral of gtwizard_ultrascale_10g_with_pcs_pma is  

  signal gt_refclk_out :  STD_LOGIC_VECTOR ( 0 to 0 ); --copy of gt_refclk_p/n
  signal gt_refclk_out_i :  STD_LOGIC; --copy of gt_refclk_p/n
  signal tx_reset_0 :  STD_LOGIC; --Reset for the TX circuits. This signal is active-High (1 = reset) and must be held High until clk is stable. The core handles synchronizing the tx_reset input to the appropriate clock domains within the core.
  signal rx_reset_0 :  STD_LOGIC; --Reset input for the RX MII interface.
  signal rx_core_clk_0 :  STD_LOGIC; --When FIFO is not included, it must be driven by rx_clk_out.
  --signal rxrecclkout_0 :  STD_LOGIC; --RX recovered clock output from GT
  signal rx_clk_out_0 :  STD_LOGIC; --Clock for User Logic, This is the reference clock for RX PCS stats. 156.25MHz 
  --signal gt_loopback_in_0 : STD_LOGIC_VECTOR ( 2 downto 0 ); --GT loopback input signal. - Not supported in UltraScale FPGAs
      -- 000: Normal operation (No Loopback)
      -- 001: Near-End PCS Loopback - Loops the transmit data back to the receiver at the PCS level (requires RX elastic buffer enabled and RX_XCLK_SEL set to RXDES; GTRXRESET needed after entering/exiting Near-End PMA mode)
      -- 010: Near-End PMA Loopback - Loops data at the PMA level, closer to the serial interface (requires GTRXRESET after entering/exiting)
      -- 011: Reserved (do not use)
      -- 100: Far-End PMA Loopback - Loops data from the remote transceiver's PMA back (requires same reference clock, TX buffer enabled, TX_XCLK_SEL set to TXOUT, and GTTXRESET after entering/exiting)
      -- 101: Reserved (do not use)
      -- 110: Far-End PCS Loopback - Loops at the remote PCS level (requires same reference clock and no gearbox usage)
   signal gtwiz_reset_tx_datapath_0 :  STD_LOGIC; --gt_tx_reset signal from the user.
   signal gtwiz_reset_rx_datapath_0 :  STD_LOGIC; --gt_rx_reset signal from the user.
   signal gtpowergood_out_0 :  STD_LOGIC; --power-good indicator for the transceiver, asserting High (logic '1') to confirm that the transceiver's analog power supplies are stable and within operational limits, allowing safe configuration and operation 
   --signal txoutclksel_in_0 :  STD_LOGIC_VECTOR ( 2 downto 0 ); --Set to "101" This port is used to select the clock source for the gtwizard TX output clock. 
   --signal rxoutclksel_in_0 :  STD_LOGIC_VECTOR ( 2 downto 0 ); --Set to "101" This port is used to select the clock source for the gtwizard RX output clock. 
   signal qpllreset_in_0 :  STD_LOGIC; --active-High asynchronous reset signal specifically for the Quad Phase-Locked Loop (QPLL) within the Gigabit Transceiver (GT) block.
   signal ctl_rx_wdt_disable_0 :  STD_LOGIC; --Logic '0' (default/recommended): Enables the RX watchdog timer. Logic '1': Disables the RX watchdog timer. Addresses issue with receiver not always locking correctly
  
  component ethernet_10G_PCS_PMA is
    Port ( 
        gt_rxp_in_0 : in STD_LOGIC;
        gt_rxn_in_0 : in STD_LOGIC;
        gt_txp_out_0 : out STD_LOGIC;
        gt_txn_out_0 : out STD_LOGIC;
        tx_mii_clk_0 : out STD_LOGIC;
        rx_core_clk_0 : in STD_LOGIC;
        rx_clk_out_0 : out STD_LOGIC;
        gt_loopback_in_0 : in STD_LOGIC_VECTOR ( 2 downto 0 );
        rx_reset_0 : in STD_LOGIC;
        user_rx_reset_0 : out STD_LOGIC;
        rxrecclkout_0 : out STD_LOGIC;
        rx_mii_d_0 : out STD_LOGIC_VECTOR ( 63 downto 0 );
        rx_mii_c_0 : out STD_LOGIC_VECTOR ( 7 downto 0 );
        ctl_rx_test_pattern_0 : in STD_LOGIC;
        ctl_rx_test_pattern_enable_0 : in STD_LOGIC;
        ctl_rx_data_pattern_select_0 : in STD_LOGIC;
        ctl_rx_prbs31_test_pattern_enable_0 : in STD_LOGIC;
        stat_rx_block_lock_0 : out STD_LOGIC;
        stat_rx_framing_err_valid_0 : out STD_LOGIC;
        stat_rx_framing_err_0 : out STD_LOGIC;
        stat_rx_hi_ber_0 : out STD_LOGIC;
        stat_rx_valid_ctrl_code_0 : out STD_LOGIC;
        stat_rx_bad_code_0 : out STD_LOGIC;
        stat_rx_bad_code_valid_0 : out STD_LOGIC;
        stat_rx_error_valid_0 : out STD_LOGIC;
        stat_rx_error_0 : out STD_LOGIC_VECTOR ( 7 downto 0 );
        stat_rx_fifo_error_0 : out STD_LOGIC;
        stat_rx_local_fault_0 : out STD_LOGIC;
        stat_rx_status_0 : out STD_LOGIC;
        tx_reset_0 : in STD_LOGIC;
        user_tx_reset_0 : out STD_LOGIC;
        tx_mii_d_0 : in STD_LOGIC_VECTOR ( 63 downto 0 );
        tx_mii_c_0 : in STD_LOGIC_VECTOR ( 7 downto 0 );
        ctl_tx_test_pattern_0 : in STD_LOGIC;
        ctl_tx_test_pattern_enable_0 : in STD_LOGIC;
        ctl_tx_test_pattern_select_0 : in STD_LOGIC;
        ctl_tx_data_pattern_select_0 : in STD_LOGIC;
        ctl_tx_test_pattern_seed_a_0 : in STD_LOGIC_VECTOR ( 57 downto 0 );
        ctl_tx_test_pattern_seed_b_0 : in STD_LOGIC_VECTOR ( 57 downto 0 );
        ctl_tx_prbs31_test_pattern_enable_0 : in STD_LOGIC;
        stat_tx_local_fault_0 : out STD_LOGIC;
        gtwiz_reset_tx_datapath_0 : in STD_LOGIC;
        gtwiz_reset_rx_datapath_0 : in STD_LOGIC;
        gtpowergood_out_0 : out STD_LOGIC;
        txoutclksel_in_0 : in STD_LOGIC_VECTOR ( 2 downto 0 );
        rxoutclksel_in_0 : in STD_LOGIC_VECTOR ( 2 downto 0 );
        gt_refclk_p : in STD_LOGIC_VECTOR ( 0 to 0 );
        gt_refclk_n : in STD_LOGIC_VECTOR ( 0 to 0 );
        gt_refclk_out : out STD_LOGIC_VECTOR ( 0 to 0 );
        qpllreset_in_0 : in STD_LOGIC;
        ctl_rx_wdt_disable_0 : in STD_LOGIC;
        sys_reset : in STD_LOGIC;
        dclk : in STD_LOGIC
    );
  end component;

  component gt_reset_controller is
    Port (
        dclk : in STD_LOGIC; --Free-running DRP clock (e.g., 75 MHz) for reset sequencing and stability checking. Must be stable before configuration.
        gt_refclk_out : in STD_LOGIC; --Single-ended reference clock output from the IP for stability monitoring.
        sys_reset : in STD_LOGIC; --Active-High master system reset to initiate full sequencing.
        tx_reset_0 : out STD_LOGIC; --Active-High user TX reset request (asserts TX datapath reset).
        rx_reset_0 : out STD_LOGIC; --Active-High user RX reset request (asserts RX datapath reset).
        gtpowergood_out_0 : in STD_LOGIC; --Power-good indicator from the IP; sequencing starts only after this asserts High.
        qpllreset_in_0 : out STD_LOGIC; --QPLL reset output to the IP (pulsed during sequencing).
        gtwiz_reset_tx_datapath_0 : out STD_LOGIC; --TX datapath reset output to the IP.
        gtwiz_reset_rx_datapath_0 : out STD_LOGIC --RX datapath reset output to the IP.
    );
  end component;
  

  --stat_rx_framing_err_valid_0 : out STD_LOGIC; --Valid indicator for stat_rx_framing_err. A value of 1 means the framing error count is valid.
  --stat_rx_framing_err_0 : out STD_LOGIC; --Increment value for number of bad sync header bits detected. Valid only when stat_rx_framing_err_valid_0 = 1.
  --stat_rx_valid_ctrl_code_0 : out STD_LOGIC; --Indicates that a valid control code block was received by the PCS.
  --stat_rx_bad_code_0 : out STD_LOGIC; --Increment counter for 64B/66B code violations (invalid block or incorrect sequence). Valid only when stat_rx_bad_code_valid_0 = 1.
  --stat_rx_bad_code_valid_0 : out STD_LOGIC;--Valid indicator for stat_rx_bad_code. A value of 1 confirms the bad code count is valid.
  --stat_rx_error_valid_0 : out STD_LOGIC;--Valid indicator for stat_rx_error. A value of 1 means the error count is valid.
  --stat_rx_error_0 : out STD_LOGIC_VECTOR ( 7 downto 0 );--Pulsed for one clock cycle when a test pattern mismatch occurs (when ctl_rx_test_pattern is enabled). Indicates number of mismatches.
  --stat_rx_fifo_error_0 : out STD_LOGIC;--Asserted (1) when the receive clock compensation FIFO experiences underflow or overflow due to PPM difference > ±200 ppm. Requires reset to recover.
  --stat_rx_local_fault_0 : out STD_LOGIC;--Level-sensitive. A value of 1 indicates the RX decoder state machine is in RX_INIT state, signaling local fault at receive side.

  --ctl_rx_test_pattern_0 : in STD_LOGIC; --Enables scrambled idle test pattern reception in the RX core. Takes third precedence in test pattern enable hierarchy.
  --ctl_rx_test_pattern_enable_0 : in STD_LOGIC; --Enables test mode in RX core. A value of 1 activates test pattern processing. Corresponds to MDIO register bit 3.42.2. Takes second precedence.
  --ctl_rx_data_pattern_select_0 : in STD_LOGIC; --Selects data pattern type for test mode in RX. Corresponds to MDIO register bit 3.42.0.
  --ctl_rx_prbs31_test_pattern_enable_0 : in STD_LOGIC; --nables PRBS31 test pattern in RX core. Corresponds to MDIO register bit 3.42.5. Takes first (highest) precedence.

  --ctl_tx_test_pattern_0 : in STD_LOGIC; --Enables scrambled idle test pattern generation in TX core. A value of 1 activates test mode. Corresponds to MDIO register bit 3.42.7. Takes third precedence.
  --ctl_tx_test_pattern_enable_0 : in STD_LOGIC; --Enables test pattern generation in TX core. A value of 1 activates test mode. Corresponds to MDIO register bit 3.42.3. Takes second precedence.
  --ctl_tx_test_pattern_select_0 : in STD_LOGIC; --Selects type of test pattern for TX. Corresponds to MDIO register bit 3.42.1.
  --ctl_tx_data_pattern_select_0 : in STD_LOGIC; --Selects data pattern for TX test mode. Corresponds to MDIO register bit 3.42.0.
  --ctl_tx_test_pattern_seed_a_0 : in STD_LOGIC_VECTOR ( 57 downto 0 );--Primary seed value for TX test pattern generator. Corresponds to MDIO registers 3.34 to 3.37.
  --ctl_tx_test_pattern_seed_b_0 : in STD_LOGIC_VECTOR ( 57 downto 0 );--Secondary seed value for TX test pattern generator. Corresponds to MDIO registers 3.38 to 3.41.
  --ctl_tx_prbs31_test_pattern_enable_0 : in STD_LOGIC --Enables PRBS31 test pattern generation in TX core. Corresponds to MDIO register bit 3.42.4. Takes first precedence.


  begin  
  
    rx_core_clk_0 <= rx_clk_out_0;
    rx_mii_clk_0 <= rx_clk_out_0;
    gt_refclk_out_i <= gt_refclk_out(0);
  
    u_reset_ctrl : gt_reset_controller
    port map ( 
        dclk => dclk,
        gt_refclk_out => gt_refclk_out_i,
        sys_reset => reset_dclk,
        tx_reset_0 => tx_reset_0,
        rx_reset_0 => rx_reset_0,
        gtpowergood_out_0 => gtpowergood_out_0,
        qpllreset_in_0 => qpllreset_in_0,
        gtwiz_reset_tx_datapath_0 => gtwiz_reset_tx_datapath_0,
        gtwiz_reset_rx_datapath_0 => gtwiz_reset_rx_datapath_0
    );

    u_pcs : ethernet_10G_PCS_PMA
    port map ( 
        gt_rxp_in_0 => gt_rxp_in_0,
        gt_rxn_in_0 => gt_rxn_in_0,
        gt_txp_out_0 => gt_txp_out_0,
        gt_txn_out_0 => gt_txn_out_0,
        tx_mii_clk_0 => tx_mii_clk_0,
        rx_core_clk_0 => rx_core_clk_0,
        rx_clk_out_0 => rx_clk_out_0,
        gt_loopback_in_0 => "000",
        rx_reset_0 => rx_reset_0,
        user_rx_reset_0 => user_rx_reset_0,
        rxrecclkout_0 => open,
        rx_mii_d_0 => rx_mii_d_0,
        rx_mii_c_0 => rx_mii_c_0,
        ctl_rx_test_pattern_0 => '0',
        ctl_rx_test_pattern_enable_0 => '0',
        ctl_rx_data_pattern_select_0 => '0',
        ctl_rx_prbs31_test_pattern_enable_0 => '0',
        stat_rx_block_lock_0 => stat_rx_block_lock_0,
        stat_rx_framing_err_valid_0 => open,
        stat_rx_framing_err_0 => open,
        stat_rx_hi_ber_0 => stat_rx_hi_ber_0,
        stat_rx_valid_ctrl_code_0 => open,
        stat_rx_bad_code_0 => open,
        stat_rx_bad_code_valid_0 => open,
        stat_rx_error_valid_0 => open,
        stat_rx_error_0 => open,
        stat_rx_fifo_error_0 => open,
        stat_rx_local_fault_0 => open,
        stat_rx_status_0 => stat_rx_status_0,
        tx_reset_0 => tx_reset_0,
        user_tx_reset_0 => user_tx_reset_0,
        tx_mii_d_0 => tx_mii_d_0,
        tx_mii_c_0 => tx_mii_c_0,
        ctl_tx_test_pattern_0 => '0',
        ctl_tx_test_pattern_enable_0 => '0',
        ctl_tx_test_pattern_select_0 => '0',
        ctl_tx_data_pattern_select_0 => '0',
        ctl_tx_test_pattern_seed_a_0 => (others => '0'),
        ctl_tx_test_pattern_seed_b_0 => (others => '0'),
        ctl_tx_prbs31_test_pattern_enable_0 => '0',
        stat_tx_local_fault_0 => stat_tx_local_fault_0,
        gtwiz_reset_tx_datapath_0 => gtwiz_reset_tx_datapath_0,
        gtwiz_reset_rx_datapath_0 => gtwiz_reset_rx_datapath_0,
        gtpowergood_out_0 => gtpowergood_out_0,
        txoutclksel_in_0 => "101",
        rxoutclksel_in_0 => "101",
        gt_refclk_p => gt_refclk_p,
        gt_refclk_n => gt_refclk_n,
        gt_refclk_out => gt_refclk_out,
        qpllreset_in_0 => qpllreset_in_0,
        ctl_rx_wdt_disable_0 => '0',
        sys_reset => reset_dclk,
        dclk => dclk
    );
    
    end behavioral;
