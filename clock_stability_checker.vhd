library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity clock_stability_checker is
  Port ( 
    ref_clk : in STD_LOGIC;  -- 156.25 MHz
    target_clk : in STD_LOGIC;  -- 156.25 MHz
    reset : in STD_LOGIC;
    stable_out : out STD_LOGIC
  );
end clock_stability_checker;

architecture behavioral of clock_stability_checker is
  -- Functions for Gray code conversion
  function bin_to_gray(b : unsigned) return unsigned is
    variable g : unsigned(b'range);
  begin
    g := b xor shift_right(b, 1);
    return g;
  end function;

  function gray_to_bin(g : unsigned) return unsigned is
    variable b : unsigned(g'range);
  begin
    b(g'high) := g(g'high);
    for i in g'high-1 downto 0 loop
      b(i) := b(i+1) xor g(i);
    end loop;
    return b;
  end function;

  -- Ref domain signals
  signal ref_count : unsigned(10 downto 0) := (others => '0');  -- For 2000 cycles (1000 on, 1000 off)
  signal enable_pulse : STD_LOGIC := '0';  -- 1000-cycle high pulse

  -- Sync enable to target domain
  signal enable_sync1 : STD_LOGIC := '0';
  signal enable_sync2 : STD_LOGIC := '0';  -- Double-sampled

  -- Target domain signals
  signal target_count : unsigned(10 downto 0) := (others => '0');
  signal gray_count : unsigned(10 downto 0) := (others => '0');

  -- Sync gray count back to ref domain
  signal gray_sync1 : unsigned(10 downto 0) := (others => '0');
  signal gray_sync2 : unsigned(10 downto 0) := (others => '0');

  constant PULSE_WIDTH : integer := 1000;  -- On and off periods
  constant MIN_COUNT : integer := 980;  -- Tolerance for async uncertainty/jitter
  constant MAX_COUNT : integer := 1020;
begin
  -- Ref domain: Generate periodic enable pulse and sync/check gray count
  process(ref_clk)
  begin
    if rising_edge(ref_clk) then
      if reset = '1' then
        ref_count <= (others => '0');
        enable_pulse <= '0';
        gray_sync1 <= (others => '0');
        gray_sync2 <= (others => '0');
        stable_out <= '0';
      else
        ref_count <= ref_count + 1;
        if ref_count < PULSE_WIDTH then
          enable_pulse <= '1';
        else
          enable_pulse <= '0';
        end if;
        
        gray_sync1 <= gray_count;
        gray_sync2 <= gray_sync1;
        
        if ref_count = PULSE_WIDTH - 1 and enable_pulse = '1' then
          if gray_to_bin(gray_sync2) >= MIN_COUNT and gray_to_bin(gray_sync2) <= MAX_COUNT then
            stable_out <= '1';
          else
            stable_out <= '0';
          end if;
        end if;       
          
        if ref_count = 2 * PULSE_WIDTH - 1 then
          ref_count <= (others => '0');
          -- Sync gray count from target domain and check decoded value
        end if;
      end if;
    end if;
  end process;

  -- Target domain: Sync enable, count during pulse, and convert to gray
  process(target_clk)
  begin
    if rising_edge(target_clk) then
      if reset = '1' then
        enable_sync1 <= '0';
        enable_sync2 <= '0';
        target_count <= (others => '0');
        gray_count <= (others => '0');
      else
        enable_sync1 <= enable_pulse;  -- First sync
        enable_sync2 <= enable_sync1;  -- Double sync
        if enable_sync2 = '1' then
          target_count <= target_count + 1;
        elsif enable_sync1 = '0' and enable_sync2 = '0' then  -- Reset on falling edge settled
          target_count <= (others => '0');
        end if;
        gray_count <= bin_to_gray(target_count);
      end if;
    end if;
  end process;
end behavioral;