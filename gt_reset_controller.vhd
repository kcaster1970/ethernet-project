library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity gt_reset_controller is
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
end gt_reset_controller;

architecture Behavioral of gt_reset_controller is

    
    signal refclk_stable : STD_LOGIC;

    type state_type is (INIT, WAIT_POWERGOOD, WAIT_STABLE, RESET_QPLL, WAIT_QPLL_LOCK, RESET_DATAPATH, WAIT_DATAPATH_DONE, NORMAL);
    signal state : state_type := INIT;

    signal counter : unsigned(15 downto 0) := (others => '0');
    signal qpllreset_int : STD_LOGIC := '1';
    signal tx_dp_reset_int : STD_LOGIC := '1';
    signal rx_dp_reset_int : STD_LOGIC := '1';

begin



    -- Instantiate clock stability checker for gt_refclk_out
    stability_checker_inst: entity work.clock_stability_checker
        Port map (
            ref_clk => dclk,
            reset => sys_reset,
            target_clk => gt_refclk_out,
            stable_out => refclk_stable
        );

    -- FSM for reset sequencing (clocked by dclk, async reset by sys_reset)
    process (dclk, sys_reset)
    begin
        if sys_reset = '1' then
            state <= INIT;
            counter <= (others => '0');
            qpllreset_int <= '1';
            tx_dp_reset_int <= '1';
            rx_dp_reset_int <= '1';
        elsif rising_edge(dclk) then
            case state is
                when INIT =>
                    qpllreset_int <= '1';
                    tx_dp_reset_int <= '1';
                    rx_dp_reset_int <= '1';
                    counter <= (others => '0');
                    if gtpowergood_out_0 = '1' then
                        state <= WAIT_STABLE;
                    end if;

                when WAIT_STABLE =>
                    if refclk_stable = '1' then
                        state <= RESET_QPLL;
                    end if;

                when RESET_QPLL =>
                    qpllreset_int <= '1';
                    counter <= counter + 1;
                    if counter = to_unsigned(16, 16) then  -- Short pulse (16 cycles)
                        qpllreset_int <= '0';
                        counter <= (others => '0');
                        state <= WAIT_QPLL_LOCK;
                    end if;

                when WAIT_QPLL_LOCK =>
                    counter <= counter + 1;
                    if counter = X"FFFF" then  -- Timeout for assumed lock (~0.87 ms at 75 MHz)
                        state <= RESET_DATAPATH;
                        counter <= (others => '0');
                    end if;

                when RESET_DATAPATH =>
                    tx_dp_reset_int <= '1';
                    rx_dp_reset_int <= '1';
                    counter <= counter + 1;
                    if counter = to_unsigned(16, 16) then  -- Short pulse
                        tx_dp_reset_int <= '0';
                        rx_dp_reset_int <= '0';
                        counter <= (others => '0');
                        state <= WAIT_DATAPATH_DONE;
                    end if;

                when WAIT_DATAPATH_DONE =>
                    counter <= counter + 1;
                    if counter = X"FFFF" then  -- Timeout for assumed completion
                        state <= NORMAL;
                    end if;

                when NORMAL =>
                    -- Handle user resets individually without full re-sequence
                    --tx_dp_reset_int <= gtwiz_reset_tx_datapath_0; 
                    --rx_dp_reset_int <= gtwiz_reset_rx_datapath_0;
                    -- Monitor for faults
                    if gtpowergood_out_0 = '0' or refclk_stable = '0' then
                        state <= INIT;
                    end if;

                when others =>
                    state <= INIT;
            end case;
        end if;
    end process;

    -- Assign outputs
    qpllreset_in_0 <= qpllreset_int;
    tx_reset_0 <= tx_dp_reset_int;
    rx_reset_0 <= rx_dp_reset_int;
    
    gtwiz_reset_tx_datapath_0 <= tx_dp_reset_int;
    gtwiz_reset_rx_datapath_0 <= rx_dp_reset_int;

end Behavioral;


--qpllreset_in_0
--The reset sequence for qpllreset_in_0 follows the GT standard protocol (UG576, Figures 2-18, 2-20, 2-25):
--Prerequisites: 
  --Ensure gtpowergood_out_0 is High (power stable, ~250 μs delay). 
  --Provide a stable reference clock (gt_refclk_p/n buffered to gt_refclk_out).
--Assert Pulse: 
  --Drive qpllreset_in_0 High for at least one reference clock cycle (e.g., 156.25 MHz → ~6.4 ns pulse).
--Deassert: 
  --Return to Low; this triggers the internal reset (duration set by QPLL0/1_INIT_CFG[9:0] attributes).
--Monitor Lock: 
  --Wait for QPLL0LOCK or QPLL1LOCK (exposed via GT outputs or IP status) to go High.
  --Proceed: Deassert datapath resets (gtwiz_reset_tx_datapath_0, gtwiz_reset_rx_datapath_0) and enable MII interfaces (tx_mii_d_0, rx_mii_d_0).

--In Ethernet PCS/PMA, integrate with IP resets:Hold tx_reset_0/rx_reset_0 High until QPLL lock.
--If lock fails, user_tx_reset_0/user_rx_reset_0 may assert automatically.

