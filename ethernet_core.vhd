library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity ethernet_core is
    port (
        clk : in std_logic; --156.25MHz
        rst : in std_logic;
        
        --GTH I/O
        gt_refclk_p : in STD_LOGIC_VECTOR ( 0 to 0 ); --156.25MHz 
        gt_refclk_n : in STD_LOGIC_VECTOR ( 0 to 0 ); --156.25MHz 

        gt_rxp_in_0 : in STD_LOGIC;   --10G-KR Input
        gt_rxn_in_0 : in STD_LOGIC;   --10G-KR Input
        gt_txp_out_0 : out STD_LOGIC; --10G-KR Output
        gt_txn_out_0 : out STD_LOGIC; --10G-KR Output
 
         --Status           
        stat_rx_status_0 : out STD_LOGIC; --Indicates the link status
        stat_rx_hi_ber_0 : out STD_LOGIC; --When set to 1, the BER is too high as defined by the 802.3. 
        stat_rx_block_lock_0 : out STD_LOGIC; --A value of 1 indicates the corresponding lane has achieved a block lock
        stat_tx_local_fault_0 : out STD_LOGIC -- A value of 1 indicates the transmit encoder state machine is in the TX_INIT state.

    );
end entity ethernet_core;

architecture rtl of ethernet_core is

component eth_mac_10g_fifo is
        generic  (
            ENABLE_PADDING : integer := 1;
            ENABLE_DIC : integer := 1;
            MIN_FRAME_LENGTH : integer := 64;
            TX_FIFO_DEPTH : integer := 4096;
            TX_FRAME_FIFO : integer := 1;
            RX_FIFO_DEPTH : integer := 4096;
            RX_FRAME_FIFO : integer := 1;
            PTP_TS_ENABLE : integer := 0
        );
    port (
        rx_clk : in std_logic;
        rx_rst : in std_logic;
        tx_clk : in std_logic;
        tx_rst : in std_logic;
        logic_clk : in std_logic;
        logic_rst : in std_logic;
        ptp_sample_clk : in std_logic;

        tx_axis_tdata : in std_logic_vector(63 downto 0);
        tx_axis_tkeep : in std_logic_vector(7 downto 0);
        tx_axis_tvalid : in std_logic;
        tx_axis_tready : out std_logic;
        tx_axis_tlast : in std_logic;
        tx_axis_tuser : in std_logic_vector(0 downto 0);

        m_axis_tx_ptp_ts_96 : out std_logic_vector(95 downto 0);
        m_axis_tx_ptp_ts_tag : out std_logic_vector(15 downto 0);
        m_axis_tx_ptp_ts_valid : out std_logic;
        m_axis_tx_ptp_ts_ready : in std_logic;

        rx_axis_tdata : out std_logic_vector(63 downto 0);
        rx_axis_tkeep : out std_logic_vector(7 downto 0);
        rx_axis_tvalid : out std_logic;
        rx_axis_tready : in std_logic;
        rx_axis_tlast : out std_logic;
        rx_axis_tuser : out std_logic_vector(0 downto 0);

        xgmii_rxd : in std_logic_vector(63 downto 0);
        xgmii_rxc : in std_logic_vector(7 downto 0);
        xgmii_txd : out std_logic_vector(63 downto 0);
        xgmii_txc : out std_logic_vector(7 downto 0);

        tx_error_underflow : out std_logic;
        tx_fifo_overflow : out std_logic;
        tx_fifo_bad_frame : out std_logic;
        tx_fifo_good_frame : out std_logic;
        rx_error_bad_frame : out std_logic;
        rx_error_bad_fcs : out std_logic;
        rx_fifo_overflow : out std_logic;
        rx_fifo_bad_frame : out std_logic;
        rx_fifo_good_frame : out std_logic;

        ptp_ts_96 : in std_logic_vector(95 downto 0);
        ptp_ts_step : in std_logic;

        cfg_ifg : in std_logic_vector(7 downto 0);
        cfg_tx_enable : in std_logic;
        cfg_rx_enable : in std_logic
    );
end component;

    -- Components
    component eth_axis_rx is
        generic (
            DATA_WIDTH : integer := 64
        );
        port (
            clk : in std_logic;
            rst : in std_logic;

            s_axis_tdata : in std_logic_vector(63 downto 0);
            s_axis_tkeep : in std_logic_vector(7 downto 0);
            s_axis_tvalid : in std_logic;
            s_axis_tready : out std_logic;
            s_axis_tlast : in std_logic;
            s_axis_tuser : in std_logic;

            m_eth_hdr_valid : out std_logic;
            m_eth_hdr_ready : in std_logic;
            m_eth_dest_mac : out std_logic_vector(47 downto 0);
            m_eth_src_mac : out std_logic_vector(47 downto 0);
            m_eth_type : out std_logic_vector(15 downto 0);
            m_eth_payload_axis_tdata : out std_logic_vector(63 downto 0);
            m_eth_payload_axis_tkeep : out std_logic_vector(7 downto 0);
            m_eth_payload_axis_tvalid : out std_logic;
            m_eth_payload_axis_tready : in std_logic;
            m_eth_payload_axis_tlast : out std_logic;
            m_eth_payload_axis_tuser : out std_logic;

            busy : out std_logic;
            error_header_early_termination : out std_logic
        );
    end component;

    component eth_axis_tx is
        generic (
            DATA_WIDTH : integer := 64
        );
        port (
            clk : in std_logic;
            rst : in std_logic;

            s_eth_hdr_valid : in std_logic;
            s_eth_hdr_ready : out std_logic;
            s_eth_dest_mac : in std_logic_vector(47 downto 0);
            s_eth_src_mac : in std_logic_vector(47 downto 0);
            s_eth_type : in std_logic_vector(15 downto 0);
            s_eth_payload_axis_tdata : in std_logic_vector(63 downto 0);
            s_eth_payload_axis_tkeep : in std_logic_vector(7 downto 0);
            s_eth_payload_axis_tvalid : in std_logic;
            s_eth_payload_axis_tready : out std_logic;
            s_eth_payload_axis_tlast : in std_logic;
            s_eth_payload_axis_tuser : in std_logic;

            m_axis_tdata : out std_logic_vector(63 downto 0);
            m_axis_tkeep : out std_logic_vector(7 downto 0);
            m_axis_tvalid : out std_logic;
            m_axis_tready : in std_logic;
            m_axis_tlast : out std_logic;
            m_axis_tuser : out std_logic;

            busy : out std_logic
        );
    end component;

    component udp_complete_64 is
        port (
            clk : in std_logic;
            rst : in std_logic;

            s_eth_hdr_valid : in std_logic;
            s_eth_hdr_ready : out std_logic;
            s_eth_dest_mac : in std_logic_vector(47 downto 0);
            s_eth_src_mac : in std_logic_vector(47 downto 0);
            s_eth_type : in std_logic_vector(15 downto 0);
            s_eth_payload_axis_tdata : in std_logic_vector(63 downto 0);
            s_eth_payload_axis_tkeep : in std_logic_vector(7 downto 0);
            s_eth_payload_axis_tvalid : in std_logic;
            s_eth_payload_axis_tready : out std_logic;
            s_eth_payload_axis_tlast : in std_logic;
            s_eth_payload_axis_tuser : in std_logic;

            m_eth_hdr_valid : out std_logic;
            m_eth_hdr_ready : in std_logic;
            m_eth_dest_mac : out std_logic_vector(47 downto 0);
            m_eth_src_mac : out std_logic_vector(47 downto 0);
            m_eth_type : out std_logic_vector(15 downto 0);
            m_eth_payload_axis_tdata : out std_logic_vector(63 downto 0);
            m_eth_payload_axis_tkeep : out std_logic_vector(7 downto 0);
            m_eth_payload_axis_tvalid : out std_logic;
            m_eth_payload_axis_tready : in std_logic;
            m_eth_payload_axis_tlast : out std_logic;
            m_eth_payload_axis_tuser : out std_logic;

            s_ip_hdr_valid : in std_logic;
            s_ip_hdr_ready : out std_logic;
            s_ip_dscp : in std_logic_vector(5 downto 0);
            s_ip_ecn : in std_logic_vector(1 downto 0);
            s_ip_length : in std_logic_vector(15 downto 0);
            s_ip_ttl : in std_logic_vector(7 downto 0);
            s_ip_protocol : in std_logic_vector(7 downto 0);
            s_ip_source_ip : in std_logic_vector(31 downto 0);
            s_ip_dest_ip : in std_logic_vector(31 downto 0);
            s_ip_payload_axis_tdata : in std_logic_vector(63 downto 0);
            s_ip_payload_axis_tkeep : in std_logic_vector(7 downto 0);
            s_ip_payload_axis_tvalid : in std_logic;
            s_ip_payload_axis_tready : out std_logic;
            s_ip_payload_axis_tlast : in std_logic;
            s_ip_payload_axis_tuser : in std_logic;

            m_ip_hdr_valid : out std_logic;
            m_ip_hdr_ready : in std_logic;
            m_ip_eth_dest_mac : out std_logic_vector(47 downto 0);
            m_ip_eth_src_mac : out std_logic_vector(47 downto 0);
            m_ip_eth_type : out std_logic_vector(15 downto 0);
            m_ip_version : out std_logic_vector(3 downto 0);
            m_ip_ihl : out std_logic_vector(3 downto 0);
            m_ip_dscp : out std_logic_vector(5 downto 0);
            m_ip_ecn : out std_logic_vector(1 downto 0);
            m_ip_length : out std_logic_vector(15 downto 0);
            m_ip_identification : out std_logic_vector(15 downto 0);
            m_ip_flags : out std_logic_vector(2 downto 0);
            m_ip_fragment_offset : out std_logic_vector(12 downto 0);
            m_ip_ttl : out std_logic_vector(7 downto 0);
            m_ip_protocol : out std_logic_vector(7 downto 0);
            m_ip_header_checksum : out std_logic_vector(15 downto 0);
            m_ip_source_ip : out std_logic_vector(31 downto 0);
            m_ip_dest_ip : out std_logic_vector(31 downto 0);
            m_ip_payload_axis_tdata : out std_logic_vector(63 downto 0);
            m_ip_payload_axis_tkeep : out std_logic_vector(7 downto 0);
            m_ip_payload_axis_tvalid : out std_logic;
            m_ip_payload_axis_tready : in std_logic;
            m_ip_payload_axis_tlast : out std_logic;
            m_ip_payload_axis_tuser : out std_logic;

            s_udp_hdr_valid : in std_logic;
            s_udp_hdr_ready : out std_logic;
            s_udp_ip_dscp : in std_logic_vector(5 downto 0);
            s_udp_ip_ecn : in std_logic_vector(1 downto 0);
            s_udp_ip_ttl : in std_logic_vector(7 downto 0);
            s_udp_ip_source_ip : in std_logic_vector(31 downto 0);
            s_udp_ip_dest_ip : in std_logic_vector(31 downto 0);
            s_udp_source_port : in std_logic_vector(15 downto 0);
            s_udp_dest_port : in std_logic_vector(15 downto 0);
            s_udp_length : in std_logic_vector(15 downto 0);
            s_udp_checksum : in std_logic_vector(15 downto 0);
            s_udp_payload_axis_tdata : in std_logic_vector(63 downto 0);
            s_udp_payload_axis_tkeep : in std_logic_vector(7 downto 0);
            s_udp_payload_axis_tvalid : in std_logic;
            s_udp_payload_axis_tready : out std_logic;
            s_udp_payload_axis_tlast : in std_logic;
            s_udp_payload_axis_tuser : in std_logic;

            m_udp_hdr_valid : out std_logic;
            m_udp_hdr_ready : in std_logic;
            m_udp_eth_dest_mac : out std_logic_vector(47 downto 0);
            m_udp_eth_src_mac : out std_logic_vector(47 downto 0);
            m_udp_eth_type : out std_logic_vector(15 downto 0);
            m_udp_ip_version : out std_logic_vector(3 downto 0);
            m_udp_ip_ihl : out std_logic_vector(3 downto 0);
            m_udp_ip_dscp : out std_logic_vector(5 downto 0);
            m_udp_ip_ecn : out std_logic_vector(1 downto 0);
            m_udp_ip_length : out std_logic_vector(15 downto 0);
            m_udp_ip_identification : out std_logic_vector(15 downto 0);
            m_udp_ip_flags : out std_logic_vector(2 downto 0);
            m_udp_ip_fragment_offset : out std_logic_vector(12 downto 0);
            m_udp_ip_ttl : out std_logic_vector(7 downto 0);
            m_udp_ip_protocol : out std_logic_vector(7 downto 0);
            m_udp_ip_header_checksum : out std_logic_vector(15 downto 0);
            m_udp_ip_source_ip : out std_logic_vector(31 downto 0);
            m_udp_ip_dest_ip : out std_logic_vector(31 downto 0);
            m_udp_source_port : out std_logic_vector(15 downto 0);
            m_udp_dest_port : out std_logic_vector(15 downto 0);
            m_udp_length : out std_logic_vector(15 downto 0);
            m_udp_checksum : out std_logic_vector(15 downto 0);
            m_udp_payload_axis_tdata : out std_logic_vector(63 downto 0);
            m_udp_payload_axis_tkeep : out std_logic_vector(7 downto 0);
            m_udp_payload_axis_tvalid : out std_logic;
            m_udp_payload_axis_tready : in std_logic;
            m_udp_payload_axis_tlast : out std_logic;
            m_udp_payload_axis_tuser : out std_logic;

            ip_rx_busy : out std_logic;
            ip_tx_busy : out std_logic;
            udp_rx_busy : out std_logic;
            udp_tx_busy : out std_logic;
            ip_rx_error_header_early_termination : out std_logic;
            ip_rx_error_payload_early_termination : out std_logic;
            ip_rx_error_invalid_header : out std_logic;
            ip_rx_error_invalid_checksum : out std_logic;
            ip_tx_error_payload_early_termination : out std_logic;
            ip_tx_error_arp_failed : out std_logic;
            udp_rx_error_header_early_termination : out std_logic;
            udp_rx_error_payload_early_termination : out std_logic;
            udp_tx_error_payload_early_termination : out std_logic;

            local_mac : in std_logic_vector(47 downto 0);
            local_ip : in std_logic_vector(31 downto 0);
            gateway_ip : in std_logic_vector(31 downto 0);
            subnet_mask : in std_logic_vector(31 downto 0);
            clear_arp_cache : in std_logic
        );
    end component;

    component axis_fifo is
            generic (
                    DEPTH : integer := 8192;
                    DATA_WIDTH : integer := 64;
                    KEEP_ENABLE : integer := 1;
                    KEEP_WIDTH : integer := 8;
                    ID_ENABLE : integer := 0;
                    DEST_ENABLE : integer := 0;
                    USER_ENABLE : integer := 1;
                    USER_WIDTH : integer := 1;
                    FRAME_FIFO : integer := 0
            );
            port (
                    clk : in std_logic;
                    rst : in std_logic;

                    s_axis_tdata : in std_logic_vector(63 downto 0);
                    s_axis_tkeep : in std_logic_vector(7 downto 0);
                    s_axis_tvalid : in std_logic;
                    s_axis_tready : out std_logic;
                    s_axis_tlast : in std_logic;
                    s_axis_tid : in std_logic_vector(7 downto 0);
                    s_axis_tdest : in std_logic_vector(7 downto 0);
                    s_axis_tuser : in std_logic;

                    m_axis_tdata : out std_logic_vector(63 downto 0);
                    m_axis_tkeep : out std_logic_vector(7 downto 0);
                    m_axis_tvalid : out std_logic;
                    m_axis_tready : in std_logic;
                    m_axis_tlast : out std_logic;
                    m_axis_tid : out std_logic_vector(7 downto 0);
                    m_axis_tdest : out std_logic_vector(7 downto 0);
                    m_axis_tuser : out std_logic;
        
                    pause_req : in std_logic;
                    pause_ack : out std_logic;

                    status_depth : out std_logic_vector(13 downto 0);
                    status_depth_commit : out std_logic_vector(13 downto 0);
                    status_overflow : out std_logic;
                    status_bad_frame : out std_logic;
                    status_good_frame : out std_logic
            );
    end component;
    
    component gtwizard_ultrascale_10g_with_pcs_pma is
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
    end component;

    -- Constants
    constant local_mac : std_logic_vector(47 downto 0) := x"020000000000";
    constant local_ip : std_logic_vector(31 downto 0) := x"C0A80180"; --192.168.1.128
    constant gateway_ip : std_logic_vector(31 downto 0) := x"C0A80101"; --192.168.1.1
    constant subnet_mask : std_logic_vector(31 downto 0) := x"FFFFFF00"; --255.255.255.00

    -- Signals
    signal mac_rx_axis_tdata : std_logic_vector(63 downto 0);
    signal mac_rx_axis_tkeep : std_logic_vector(7 downto 0);
    signal mac_rx_axis_tvalid : std_logic;
    signal mac_rx_axis_tready : std_logic;
    signal mac_rx_axis_tlast : std_logic;
    signal mac_rx_axis_tuser : std_logic_vector(0 downto 0);

    signal mac_tx_axis_tdata : std_logic_vector(63 downto 0);
    signal mac_tx_axis_tkeep : std_logic_vector(7 downto 0);
    signal mac_tx_axis_tvalid : std_logic;
    signal mac_tx_axis_tready : std_logic;
    signal mac_tx_axis_tlast : std_logic;
    signal mac_tx_axis_tuser : std_logic_vector(0 downto 0);

    signal rx_axis_tdata : std_logic_vector(63 downto 0);
    signal rx_axis_tkeep : std_logic_vector(7 downto 0);
    signal rx_axis_tvalid : std_logic;
    signal rx_axis_tready : std_logic;
    signal rx_axis_tlast : std_logic;
    signal rx_axis_tuser : std_logic;

    signal tx_axis_tdata : std_logic_vector(63 downto 0);
    signal tx_axis_tkeep : std_logic_vector(7 downto 0);
    signal tx_axis_tvalid : std_logic;
    signal tx_axis_tready : std_logic;
    signal tx_axis_tlast : std_logic;
    signal tx_axis_tuser : std_logic;

    signal rx_eth_hdr_ready : std_logic;
    signal rx_eth_hdr_valid : std_logic;
    signal rx_eth_dest_mac : std_logic_vector(47 downto 0);
    signal rx_eth_src_mac : std_logic_vector(47 downto 0);
    signal rx_eth_type : std_logic_vector(15 downto 0);
    signal rx_eth_payload_axis_tdata : std_logic_vector(63 downto 0);
    signal rx_eth_payload_axis_tkeep : std_logic_vector(7 downto 0);
    signal rx_eth_payload_axis_tvalid : std_logic;
    signal rx_eth_payload_axis_tready : std_logic;
    signal rx_eth_payload_axis_tlast : std_logic;
    signal rx_eth_payload_axis_tuser : std_logic;

    signal tx_eth_hdr_ready : std_logic;
    signal tx_eth_hdr_valid : std_logic;
    signal tx_eth_dest_mac : std_logic_vector(47 downto 0);
    signal tx_eth_src_mac : std_logic_vector(47 downto 0);
    signal tx_eth_type : std_logic_vector(15 downto 0);
    signal tx_eth_payload_axis_tdata : std_logic_vector(63 downto 0);
    signal tx_eth_payload_axis_tkeep : std_logic_vector(7 downto 0);
    signal tx_eth_payload_axis_tvalid : std_logic;
    signal tx_eth_payload_axis_tready : std_logic;
    signal tx_eth_payload_axis_tlast : std_logic;
    signal tx_eth_payload_axis_tuser : std_logic;

    signal rx_ip_hdr_valid : std_logic;
    signal rx_ip_hdr_ready : std_logic;
    signal rx_ip_eth_dest_mac : std_logic_vector(47 downto 0);
    signal rx_ip_eth_src_mac : std_logic_vector(47 downto 0);
    signal rx_ip_eth_type : std_logic_vector(15 downto 0);
    signal rx_ip_version : std_logic_vector(3 downto 0);
    signal rx_ip_ihl : std_logic_vector(3 downto 0);
    signal rx_ip_dscp : std_logic_vector(5 downto 0);
    signal rx_ip_ecn : std_logic_vector(1 downto 0);
    signal rx_ip_length : std_logic_vector(15 downto 0);
    signal rx_ip_identification : std_logic_vector(15 downto 0);
    signal rx_ip_flags : std_logic_vector(2 downto 0);
    signal rx_ip_fragment_offset : std_logic_vector(12 downto 0);
    signal rx_ip_ttl : std_logic_vector(7 downto 0);
    signal rx_ip_protocol : std_logic_vector(7 downto 0);
    signal rx_ip_header_checksum : std_logic_vector(15 downto 0);
    signal rx_ip_source_ip : std_logic_vector(31 downto 0);
    signal rx_ip_dest_ip : std_logic_vector(31 downto 0);
    signal rx_ip_payload_axis_tdata : std_logic_vector(63 downto 0);
    signal rx_ip_payload_axis_tkeep : std_logic_vector(7 downto 0);
    signal rx_ip_payload_axis_tvalid : std_logic;
    signal rx_ip_payload_axis_tready : std_logic;
    signal rx_ip_payload_axis_tlast : std_logic;
    signal rx_ip_payload_axis_tuser : std_logic;

    signal tx_ip_hdr_valid : std_logic;
    signal tx_ip_hdr_ready : std_logic;
    signal tx_ip_dscp : std_logic_vector(5 downto 0);
    signal tx_ip_ecn : std_logic_vector(1 downto 0);
    signal tx_ip_length : std_logic_vector(15 downto 0);
    signal tx_ip_ttl : std_logic_vector(7 downto 0);
    signal tx_ip_protocol : std_logic_vector(7 downto 0);
    signal tx_ip_source_ip : std_logic_vector(31 downto 0);
    signal tx_ip_dest_ip : std_logic_vector(31 downto 0);
    signal tx_ip_payload_axis_tdata : std_logic_vector(63 downto 0);
    signal tx_ip_payload_axis_tkeep : std_logic_vector(7 downto 0);
    signal tx_ip_payload_axis_tvalid : std_logic;
    signal tx_ip_payload_axis_tready : std_logic;
    signal tx_ip_payload_axis_tlast : std_logic;
    signal tx_ip_payload_axis_tuser : std_logic;

    signal rx_udp_hdr_valid : std_logic;
    signal rx_udp_hdr_ready : std_logic;
    signal rx_udp_eth_dest_mac : std_logic_vector(47 downto 0);
    signal rx_udp_eth_src_mac : std_logic_vector(47 downto 0);
    signal rx_udp_eth_type : std_logic_vector(15 downto 0);
    signal rx_udp_ip_version : std_logic_vector(3 downto 0);
    signal rx_udp_ip_ihl : std_logic_vector(3 downto 0);
    signal rx_udp_ip_dscp : std_logic_vector(5 downto 0);
    signal rx_udp_ip_ecn : std_logic_vector(1 downto 0);
    signal rx_udp_ip_length : std_logic_vector(15 downto 0);
    signal rx_udp_ip_identification : std_logic_vector(15 downto 0);
    signal rx_udp_ip_flags : std_logic_vector(2 downto 0);
    signal rx_udp_ip_fragment_offset : std_logic_vector(12 downto 0);
    signal rx_udp_ip_ttl : std_logic_vector(7 downto 0);
    signal rx_udp_ip_protocol : std_logic_vector(7 downto 0);
    signal rx_udp_ip_header_checksum : std_logic_vector(15 downto 0);
    signal rx_udp_ip_source_ip : std_logic_vector(31 downto 0);
    signal rx_udp_ip_dest_ip : std_logic_vector(31 downto 0);
    signal rx_udp_source_port : std_logic_vector(15 downto 0);
    signal rx_udp_dest_port : std_logic_vector(15 downto 0);
    signal rx_udp_length : std_logic_vector(15 downto 0);
    signal rx_udp_checksum : std_logic_vector(15 downto 0);
    signal rx_udp_payload_axis_tdata : std_logic_vector(63 downto 0);
    signal rx_udp_payload_axis_tkeep : std_logic_vector(7 downto 0);
    signal rx_udp_payload_axis_tvalid : std_logic;
    signal rx_udp_payload_axis_tready : std_logic;
    signal rx_udp_payload_axis_tlast : std_logic;
    signal rx_udp_payload_axis_tuser : std_logic;

    signal tx_udp_hdr_valid : std_logic;
    signal tx_udp_hdr_ready : std_logic;
    signal tx_udp_ip_dscp : std_logic_vector(5 downto 0);
    signal tx_udp_ip_ecn : std_logic_vector(1 downto 0);
    signal tx_udp_ip_ttl : std_logic_vector(7 downto 0);
    signal tx_udp_ip_source_ip : std_logic_vector(31 downto 0);
    signal tx_udp_ip_dest_ip : std_logic_vector(31 downto 0);
    signal tx_udp_source_port : std_logic_vector(15 downto 0);
    signal tx_udp_dest_port : std_logic_vector(15 downto 0);
    signal tx_udp_length : std_logic_vector(15 downto 0);
    signal tx_udp_checksum : std_logic_vector(15 downto 0);
    signal tx_udp_payload_axis_tdata : std_logic_vector(63 downto 0);
    signal tx_udp_payload_axis_tkeep : std_logic_vector(7 downto 0);
    signal tx_udp_payload_axis_tvalid : std_logic;
    signal tx_udp_payload_axis_tready : std_logic;
    signal tx_udp_payload_axis_tlast : std_logic;
    signal tx_udp_payload_axis_tuser : std_logic;

    signal rx_fifo_udp_payload_axis_tdata : std_logic_vector(63 downto 0);
    signal rx_fifo_udp_payload_axis_tkeep : std_logic_vector(7 downto 0);
    signal rx_fifo_udp_payload_axis_tvalid : std_logic;
    signal rx_fifo_udp_payload_axis_tready : std_logic;
    signal rx_fifo_udp_payload_axis_tlast : std_logic;
    signal rx_fifo_udp_payload_axis_tuser : std_logic;

    signal tx_fifo_udp_payload_axis_tdata : std_logic_vector(63 downto 0);
    signal tx_fifo_udp_payload_axis_tkeep : std_logic_vector(7 downto 0);
    signal tx_fifo_udp_payload_axis_tvalid : std_logic;
    signal tx_fifo_udp_payload_axis_tready : std_logic;
    signal tx_fifo_udp_payload_axis_tlast : std_logic;
    signal tx_fifo_udp_payload_axis_tuser : std_logic;

    signal mac_rx_tdest : std_logic_vector(1 downto 0);
    signal tx_tdest : std_logic_vector(1 downto 0);
    signal gig_rx_tdest : std_logic_vector(1 downto 0);

    signal match_cond : std_logic;
    signal no_match : std_logic;
    signal match_cond_reg : std_logic := '0';
    signal no_match_reg : std_logic := '0';
    
    --MAC I/O
    signal user_tx_reset_0 :  STD_LOGIC; --Reset for User Logic -> qsfp_tx_rst_1
    signal tx_mii_clk_0 :  STD_LOGIC; --Clock for User Logic -> qsfp_tx_clk_1
    signal tx_mii_d_0 :  STD_LOGIC_VECTOR ( 63 downto 0 ); --Transmit XGMII/25GMII Data bus. -> qsfp_txd_1
    signal tx_mii_c_0 :  STD_LOGIC_VECTOR ( 7 downto 0 ); --Transmit XGMII/25GMII Control bus. -> qsfp_txc_1

    signal user_rx_reset_0 :  STD_LOGIC; --RX reset output for the user logic. -> qsfp_rx_rst_1 
    signal rx_mii_clk_0 :  STD_LOGIC; --Clock for User Logic, This is the reference clock for RX PCS stats. 156.25MHz ->  qsfp_rx_clk_1
    signal rx_mii_d_0 :  STD_LOGIC_VECTOR ( 63 downto 0 ); --Receive XGMII/25GMII Data bus. -> qsfp_rxd_1
    signal rx_mii_c_0 :  STD_LOGIC_VECTOR ( 7 downto 0 ); --Receie XGMII/25GMII Control bus. -> qsfp_rxc_1


      

begin

    -- IP ports not used
    rx_ip_hdr_ready <= '1';
    rx_ip_payload_axis_tready <= '1';

    tx_ip_hdr_valid <= '0';
    tx_ip_dscp <= (others => '0');
    tx_ip_ecn <= (others => '0');
    tx_ip_length <= (others => '0');
    tx_ip_ttl <= (others => '0');
    tx_ip_protocol <= (others => '0');
    tx_ip_source_ip <= (others => '0');
    tx_ip_dest_ip <= (others => '0');
    tx_ip_payload_axis_tdata <= (others => '0');
    tx_ip_payload_axis_tkeep <= (others => '0');
    tx_ip_payload_axis_tvalid <= '0';
    tx_ip_payload_axis_tlast <= '0';
    tx_ip_payload_axis_tuser <= '0';

    -- Loop back UDP
    match_cond <= '1' when rx_udp_dest_port = x"04D2" else '0';
    no_match <= not match_cond;

    process (clk) is
    begin
        if rising_edge(clk) then
            if rst = '1' then
                match_cond_reg <= '0';
                no_match_reg <= '0';
            else
                if rx_udp_payload_axis_tvalid = '1' then
                    if ((match_cond_reg = '0' and no_match_reg = '0') or
                        (rx_udp_payload_axis_tvalid = '1' and rx_udp_payload_axis_tready = '1' and rx_udp_payload_axis_tlast = '1')) then
                        match_cond_reg <= match_cond;
                        no_match_reg <= no_match;
                    end if;
                else
                    match_cond_reg <= '0';
                    no_match_reg <= '0';
                end if;
            end if;
        end if;
    end process;

    tx_udp_hdr_valid <= rx_udp_hdr_valid and match_cond;
    rx_udp_hdr_ready <= (tx_eth_hdr_ready and match_cond) or no_match;
    tx_udp_ip_dscp <= (others => '0');
    tx_udp_ip_ecn <= (others => '0');
    tx_udp_ip_ttl <= x"40";
    tx_udp_ip_source_ip <= local_ip;
    tx_udp_ip_dest_ip <= rx_udp_ip_source_ip;
    tx_udp_source_port <= rx_udp_dest_port;
    tx_udp_dest_port <= rx_udp_source_port;
    tx_udp_length <= rx_udp_length;
    tx_udp_checksum <= (others => '0');

    tx_udp_payload_axis_tdata <= tx_fifo_udp_payload_axis_tdata;
    tx_udp_payload_axis_tkeep <= tx_fifo_udp_payload_axis_tkeep;
    tx_udp_payload_axis_tvalid <= tx_fifo_udp_payload_axis_tvalid;
    tx_fifo_udp_payload_axis_tready <= tx_udp_payload_axis_tready;
    tx_udp_payload_axis_tlast <= tx_fifo_udp_payload_axis_tlast;
    tx_udp_payload_axis_tuser <= tx_fifo_udp_payload_axis_tuser;

    rx_fifo_udp_payload_axis_tdata <= rx_udp_payload_axis_tdata;
    rx_fifo_udp_payload_axis_tkeep <= rx_udp_payload_axis_tkeep;
    rx_fifo_udp_payload_axis_tvalid <= rx_udp_payload_axis_tvalid and match_cond_reg;
    rx_udp_payload_axis_tready <= (rx_fifo_udp_payload_axis_tready and match_cond_reg) or no_match_reg;
    rx_fifo_udp_payload_axis_tlast <= rx_udp_payload_axis_tlast;
    rx_fifo_udp_payload_axis_tuser <= rx_udp_payload_axis_tuser;


    -- Instantiations
    eth_mac_10g_fifo_inst : eth_mac_10g_fifo
        generic map (
            ENABLE_PADDING => 1,
            ENABLE_DIC => 1,
            MIN_FRAME_LENGTH => 64,
            TX_FIFO_DEPTH => 4096,
            TX_FRAME_FIFO => 1,
            RX_FIFO_DEPTH => 4096,
            RX_FRAME_FIFO => 1,
            PTP_TS_ENABLE => 0
        )
        port map (
            rx_clk => rx_mii_clk_0, --input  wire                       rx_clk,
            rx_rst => user_rx_reset_0, --input  wire                       rx_rst,
            tx_clk => tx_mii_clk_0, --input  wire                       tx_clk,
            tx_rst => user_tx_reset_0, --input  wire                       tx_rst,
            logic_clk => clk, --input  wire                       logic_clk,
            logic_rst => rst, --input  wire                       logic_rst,
            ptp_sample_clk => '0', --input  wire                       ptp_sample_clk,

            tx_axis_tdata => mac_tx_axis_tdata, --input  wire [AXIS_DATA_WIDTH-1:0] tx_axis_tdata,
            tx_axis_tkeep => mac_tx_axis_tkeep, --input  wire [AXIS_KEEP_WIDTH-1:0] tx_axis_tkeep,
            tx_axis_tvalid => mac_tx_axis_tvalid, --input  wire                       tx_axis_tvalid,
            tx_axis_tready => mac_tx_axis_tready, --output wire                       tx_axis_tready,
            tx_axis_tlast => mac_tx_axis_tlast, --input  wire                       tx_axis_tlast,
            tx_axis_tuser => mac_tx_axis_tuser, --input  wire [TX_USER_WIDTH-1:0]   tx_axis_tuser,
            
            --Transmit timestamp output
            m_axis_tx_ptp_ts_96 => open, --output wire [PTP_TS_WIDTH-1:0]    m_axis_tx_ptp_ts_96,
            m_axis_tx_ptp_ts_tag => open, --output wire [PTP_TAG_WIDTH-1:0]   m_axis_tx_ptp_ts_tag,
            m_axis_tx_ptp_ts_valid => open, --output wire                       m_axis_tx_ptp_ts_valid,
            m_axis_tx_ptp_ts_ready => '1', --input  wire                       m_axis_tx_ptp_ts_ready,
           
            rx_axis_tdata => mac_rx_axis_tdata, --output wire [AXIS_DATA_WIDTH-1:0] rx_axis_tdata,
            rx_axis_tkeep => mac_rx_axis_tkeep, --output wire [AXIS_KEEP_WIDTH-1:0] rx_axis_tkeep,
            rx_axis_tvalid => mac_rx_axis_tvalid, --output wire                       rx_axis_tvalid,
            rx_axis_tready => mac_rx_axis_tready, --input  wire                       rx_axis_tready,
            rx_axis_tlast => mac_rx_axis_tlast, --output wire                       rx_axis_tlast,
            rx_axis_tuser => mac_rx_axis_tuser, --output wire [RX_USER_WIDTH-1:0]   rx_axis_tuser,

            xgmii_rxd => rx_mii_d_0, --input  wire [DATA_WIDTH-1:0]      xgmii_rxd,
            xgmii_rxc => rx_mii_c_0, --input  wire [CTRL_WIDTH-1:0]      xgmii_rxc,
            xgmii_txd => tx_mii_d_0, --output wire [DATA_WIDTH-1:0]      xgmii_txd,
            xgmii_txc => tx_mii_c_0, --output wire [CTRL_WIDTH-1:0]      xgmii_txc,

            tx_error_underflow => open, --output wire                       tx_error_underflow,
            tx_fifo_overflow => open, --output wire                       tx_fifo_overflow,
            tx_fifo_bad_frame => open, --output wire                       tx_fifo_bad_frame,
            tx_fifo_good_frame => open, --output wire                       tx_fifo_good_frame,
            rx_error_bad_frame => open, --output wire                       rx_error_bad_frame,
            rx_error_bad_fcs => open, -- output wire                       rx_error_bad_fcs,
            rx_fifo_overflow => open, --output wire                       rx_fifo_overflow,
            rx_fifo_bad_frame => open, --output wire                       rx_fifo_bad_frame,
            rx_fifo_good_frame => open, --output wire                       rx_fifo_good_frame,

            ptp_ts_96  => (others => '0'), --input  wire [PTP_TS_WIDTH-1:0]    ptp_ts_96,
            ptp_ts_step  => '0', --input  wire                       ptp_ts_step,

            cfg_ifg => x"0C", --input  wire [7:0]                 cfg_ifg,
            cfg_tx_enable => '1', --input  wire                       cfg_tx_enable,
            cfg_rx_enable => '1' --input  wire                       cfg_rx_enable
        );



    eth_axis_rx_inst : eth_axis_rx
        port map (
            clk => clk,
            rst => rst,

            s_axis_tdata => rx_axis_tdata,
            s_axis_tkeep => rx_axis_tkeep,
            s_axis_tvalid => rx_axis_tvalid,
            s_axis_tready => rx_axis_tready,
            s_axis_tlast => rx_axis_tlast,
            s_axis_tuser => rx_axis_tuser,

            m_eth_hdr_valid => rx_eth_hdr_valid,
            m_eth_hdr_ready => rx_eth_hdr_ready,
            m_eth_dest_mac => rx_eth_dest_mac,
            m_eth_src_mac => rx_eth_src_mac,
            m_eth_type => rx_eth_type,
            m_eth_payload_axis_tdata => rx_eth_payload_axis_tdata,
            m_eth_payload_axis_tkeep => rx_eth_payload_axis_tkeep,
            m_eth_payload_axis_tvalid => rx_eth_payload_axis_tvalid,
            m_eth_payload_axis_tready => rx_eth_payload_axis_tready,
            m_eth_payload_axis_tlast => rx_eth_payload_axis_tlast,
            m_eth_payload_axis_tuser => rx_eth_payload_axis_tuser,

            busy => open,
            error_header_early_termination => open
        );

    eth_axis_tx_inst : eth_axis_tx
        port map (
            clk => clk,
            rst => rst,

            s_eth_hdr_valid => tx_eth_hdr_valid,
            s_eth_hdr_ready => tx_eth_hdr_ready,
            s_eth_dest_mac => tx_eth_dest_mac,
            s_eth_src_mac => tx_eth_src_mac,
            s_eth_type => tx_eth_type,
            s_eth_payload_axis_tdata => tx_eth_payload_axis_tdata,
            s_eth_payload_axis_tkeep => tx_eth_payload_axis_tkeep,
            s_eth_payload_axis_tvalid => tx_eth_payload_axis_tvalid,
            s_eth_payload_axis_tready => tx_eth_payload_axis_tready,
            s_eth_payload_axis_tlast => tx_eth_payload_axis_tlast,
            s_eth_payload_axis_tuser => tx_eth_payload_axis_tuser,

            m_axis_tdata => tx_axis_tdata,
            m_axis_tkeep => tx_axis_tkeep,
            m_axis_tvalid => tx_axis_tvalid,
            m_axis_tready => tx_axis_tready,
            m_axis_tlast => tx_axis_tlast,
            m_axis_tuser => tx_axis_tuser,

            busy => open
        );

    udp_complete_inst : udp_complete_64
        port map (
            clk => clk,
            rst => rst,

            s_eth_hdr_valid => rx_eth_hdr_valid,
            s_eth_hdr_ready => rx_eth_hdr_ready,
            s_eth_dest_mac => rx_eth_dest_mac,
            s_eth_src_mac => rx_eth_src_mac,
            s_eth_type => rx_eth_type,
            s_eth_payload_axis_tdata => rx_eth_payload_axis_tdata,
            s_eth_payload_axis_tkeep => rx_eth_payload_axis_tkeep,
            s_eth_payload_axis_tvalid => rx_eth_payload_axis_tvalid,
            s_eth_payload_axis_tready => rx_eth_payload_axis_tready,
            s_eth_payload_axis_tlast => rx_eth_payload_axis_tlast,
            s_eth_payload_axis_tuser => rx_eth_payload_axis_tuser,

            m_eth_hdr_valid => tx_eth_hdr_valid,
            m_eth_hdr_ready => tx_eth_hdr_ready,
            m_eth_dest_mac => tx_eth_dest_mac,
            m_eth_src_mac => tx_eth_src_mac,
            m_eth_type => tx_eth_type,
            m_eth_payload_axis_tdata => tx_eth_payload_axis_tdata,
            m_eth_payload_axis_tkeep => tx_eth_payload_axis_tkeep,
            m_eth_payload_axis_tvalid => tx_eth_payload_axis_tvalid,
            m_eth_payload_axis_tready => tx_eth_payload_axis_tready,
            m_eth_payload_axis_tlast => tx_eth_payload_axis_tlast,
            m_eth_payload_axis_tuser => tx_eth_payload_axis_tuser,

            s_ip_hdr_valid => tx_ip_hdr_valid,
            s_ip_hdr_ready => tx_ip_hdr_ready,
            s_ip_dscp => tx_ip_dscp,
            s_ip_ecn => tx_ip_ecn,
            s_ip_length => tx_ip_length,
            s_ip_ttl => tx_ip_ttl,
            s_ip_protocol => tx_ip_protocol,
            s_ip_source_ip => tx_ip_source_ip,
            s_ip_dest_ip => tx_ip_dest_ip,
            s_ip_payload_axis_tdata => tx_ip_payload_axis_tdata,
            s_ip_payload_axis_tkeep => tx_ip_payload_axis_tkeep,
            s_ip_payload_axis_tvalid => tx_ip_payload_axis_tvalid,
            s_ip_payload_axis_tready => tx_ip_payload_axis_tready,
            s_ip_payload_axis_tlast => tx_ip_payload_axis_tlast,
            s_ip_payload_axis_tuser => tx_ip_payload_axis_tuser,

            m_ip_hdr_valid => rx_ip_hdr_valid,
            m_ip_hdr_ready => rx_ip_hdr_ready,
            m_ip_eth_dest_mac => rx_ip_eth_dest_mac,
            m_ip_eth_src_mac => rx_ip_eth_src_mac,
            m_ip_eth_type => rx_ip_eth_type,
            m_ip_version => rx_ip_version,
            m_ip_ihl => rx_ip_ihl,
            m_ip_dscp => rx_ip_dscp,
            m_ip_ecn => rx_ip_ecn,
            m_ip_length => rx_ip_length,
            m_ip_identification => rx_ip_identification,
            m_ip_flags => rx_ip_flags,
            m_ip_fragment_offset => rx_ip_fragment_offset,
            m_ip_ttl => rx_ip_ttl,
            m_ip_protocol => rx_ip_protocol,
            m_ip_header_checksum => rx_ip_header_checksum,
            m_ip_source_ip => rx_ip_source_ip,
            m_ip_dest_ip => rx_ip_dest_ip,
            m_ip_payload_axis_tdata => rx_ip_payload_axis_tdata,
            m_ip_payload_axis_tkeep => rx_ip_payload_axis_tkeep,
            m_ip_payload_axis_tvalid => rx_ip_payload_axis_tvalid,
            m_ip_payload_axis_tready => rx_ip_payload_axis_tready,
            m_ip_payload_axis_tlast => rx_ip_payload_axis_tlast,
            m_ip_payload_axis_tuser => rx_ip_payload_axis_tuser,

            s_udp_hdr_valid => tx_udp_hdr_valid,
            s_udp_hdr_ready => tx_udp_hdr_ready,
            s_udp_ip_dscp => tx_udp_ip_dscp,
            s_udp_ip_ecn => tx_udp_ip_ecn,
            s_udp_ip_ttl => tx_udp_ip_ttl,
            s_udp_ip_source_ip => tx_udp_ip_source_ip,
            s_udp_ip_dest_ip => tx_udp_ip_dest_ip,
            s_udp_source_port => tx_udp_source_port,
            s_udp_dest_port => tx_udp_dest_port,
            s_udp_length => tx_udp_length,
            s_udp_checksum => tx_udp_checksum,
            s_udp_payload_axis_tdata => tx_udp_payload_axis_tdata,
            s_udp_payload_axis_tkeep => tx_udp_payload_axis_tkeep,
            s_udp_payload_axis_tvalid => tx_udp_payload_axis_tvalid,
            s_udp_payload_axis_tready => tx_udp_payload_axis_tready,
            s_udp_payload_axis_tlast => tx_udp_payload_axis_tlast,
            s_udp_payload_axis_tuser => tx_udp_payload_axis_tuser,

            m_udp_hdr_valid => rx_udp_hdr_valid,
            m_udp_hdr_ready => rx_udp_hdr_ready,
            m_udp_eth_dest_mac => rx_udp_eth_dest_mac,
            m_udp_eth_src_mac => rx_udp_eth_src_mac,
            m_udp_eth_type => rx_udp_eth_type,
            m_udp_ip_version => rx_udp_ip_version,
            m_udp_ip_ihl => rx_udp_ip_ihl,
            m_udp_ip_dscp => rx_udp_ip_dscp,
            m_udp_ip_ecn => rx_udp_ip_ecn,
            m_udp_ip_length => rx_udp_ip_length,
            m_udp_ip_identification => rx_udp_ip_identification,
            m_udp_ip_flags => rx_udp_ip_flags,
            m_udp_ip_fragment_offset => rx_udp_ip_fragment_offset,
            m_udp_ip_ttl => rx_udp_ip_ttl,
            m_udp_ip_protocol => rx_udp_ip_protocol,
            m_udp_ip_header_checksum => rx_udp_ip_header_checksum,
            m_udp_ip_source_ip => rx_udp_ip_source_ip,
            m_udp_ip_dest_ip => rx_udp_ip_dest_ip,
            m_udp_source_port => rx_udp_source_port,
            m_udp_dest_port => rx_udp_dest_port,
            m_udp_length => rx_udp_length,
            m_udp_checksum => rx_udp_checksum,
            m_udp_payload_axis_tdata => rx_udp_payload_axis_tdata,
            m_udp_payload_axis_tkeep => rx_udp_payload_axis_tkeep,
            m_udp_payload_axis_tvalid => rx_udp_payload_axis_tvalid,
            m_udp_payload_axis_tready => rx_udp_payload_axis_tready,
            m_udp_payload_axis_tlast => rx_udp_payload_axis_tlast,
            m_udp_payload_axis_tuser => rx_udp_payload_axis_tuser,

            ip_rx_busy => open,
            ip_tx_busy => open,
            udp_rx_busy => open,
            udp_tx_busy => open,
            ip_rx_error_header_early_termination => open,
            ip_rx_error_payload_early_termination => open,
            ip_rx_error_invalid_header => open,
            ip_rx_error_invalid_checksum => open,
            ip_tx_error_payload_early_termination => open,
            ip_tx_error_arp_failed => open,
            udp_rx_error_header_early_termination => open,
            udp_rx_error_payload_early_termination => open,
            udp_tx_error_payload_early_termination => open,

            local_mac => local_mac,
            local_ip => local_ip,
            gateway_ip => gateway_ip,
            subnet_mask => subnet_mask,
            clear_arp_cache => '0'
        );

    udp_payload_fifo : axis_fifo
        generic map (
            DEPTH => 8192,
            DATA_WIDTH => 64,
            KEEP_ENABLE => 1,
            KEEP_WIDTH => 8,
            ID_ENABLE => 0,
            DEST_ENABLE => 0,
            USER_ENABLE => 1,
            USER_WIDTH => 1,
            FRAME_FIFO => 0
        )
            port map (
            clk => clk,
            rst => rst,

            s_axis_tdata => rx_fifo_udp_payload_axis_tdata,
            s_axis_tkeep => rx_fifo_udp_payload_axis_tkeep,
            s_axis_tvalid => rx_fifo_udp_payload_axis_tvalid,
            s_axis_tready => rx_fifo_udp_payload_axis_tready,
            s_axis_tlast => rx_fifo_udp_payload_axis_tlast,
            s_axis_tid => (others => '0'),
            s_axis_tdest => (others => '0'),
            s_axis_tuser => rx_fifo_udp_payload_axis_tuser,

            m_axis_tdata => tx_fifo_udp_payload_axis_tdata,
            m_axis_tkeep => tx_fifo_udp_payload_axis_tkeep,
            m_axis_tvalid => tx_fifo_udp_payload_axis_tvalid,
            m_axis_tready => tx_fifo_udp_payload_axis_tready,
            m_axis_tlast => tx_fifo_udp_payload_axis_tlast,
            m_axis_tid => open,
            m_axis_tdest => open,
            m_axis_tuser => tx_fifo_udp_payload_axis_tuser,

            pause_req => '0',
            pause_ack => open,

            status_depth => open,
            status_depth_commit => open,
            status_overflow => open,
            status_bad_frame => open,
            status_good_frame => open
        );
        
    pcs_pma_10g : gtwizard_ultrascale_10g_with_pcs_pma
        port map (
            --GTH I/O
            gt_refclk_p => gt_refclk_p,
            gt_refclk_n => gt_refclk_n,

            gt_rxp_in_0 => gt_rxp_in_0,
            gt_rxn_in_0 => gt_rxn_in_0,
            gt_txp_out_0 => gt_txp_out_0,
            gt_txn_out_0 => gt_txn_out_0,
    
            --MAC I/O
            user_tx_reset_0 => user_tx_reset_0,
            tx_mii_clk_0 => tx_mii_clk_0,
            tx_mii_d_0 => tx_mii_d_0,
            tx_mii_c_0 => tx_mii_c_0,

            user_rx_reset_0 => user_rx_reset_0,
            rx_mii_clk_0 => rx_mii_clk_0,
            rx_mii_d_0 => rx_mii_d_0,
            rx_mii_c_0 => rx_mii_c_0,

            stat_rx_status_0 => stat_rx_status_0,
            stat_rx_hi_ber_0 => stat_rx_hi_ber_0,
            stat_rx_block_lock_0 => stat_rx_block_lock_0,
            stat_tx_local_fault_0 => stat_tx_local_fault_0,

            reset_dclk => rst,
            dclk => clk
        );      

end architecture rtl;