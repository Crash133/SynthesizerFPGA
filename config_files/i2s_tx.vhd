library ieee;
use ieee.std_logic_1164.all;

entity i2s_tx is
	generic (WIDTH : integer range 16 to 24 := 24);
	port (
		clk          : in  std_logic;		-- 50 MHz
		bclk         : in  std_logic;		-- AUD_BCLK
		lrck         : in  std_logic;		-- AUD_DACLRCK
		dat_l        : in  std_logic_vector(WIDTH - 1 downto 0);
		dat_r        : in  std_logic_vector(WIDTH - 1 downto 0);
		frame_strobe : out std_logic;
		sdata        : out std_logic);	-- AUD_DACDAT
end entity;

architecture behavioural of i2s_tx is
	signal bclk_m, bclk_s, bclk_p : std_logic := '0';
	signal lrck_m, lrck_s, lrck_r : std_logic := '0';
	signal shift : std_logic_vector(WIDTH - 1 downto 0) := (others => '0');
	signal reg_r : std_logic_vector(WIDTH - 1 downto 0) := (others => '0');
	signal cnt   : integer range 0 to WIDTH := 0;
	signal load  : std_logic := '0';
	signal sd    : std_logic := '0';
begin
	process(clk)
		variable rising, falling : boolean;
	begin
		if rising_edge(clk) then
			-- sincronizadores
			bclk_m <= bclk;   
			bclk_s <= bclk_m;   
			bclk_p <= bclk_s;
			lrck_m <= lrck;   
			lrck_s <= lrck_m;
			frame_strobe <= '0';
			
			rising  := (bclk_s = '1' and bclk_p = '0');
			falling := (bclk_s = '0' and bclk_p = '1');
			if rising then
				-- LRCK so muda perto da borda de descida, entao e estavel aqui.
				lrck_r <= lrck_s;
				if lrck_s /= lrck_r then
					load <= '1';
					if lrck_s = '0' then          -- comeca canal esquerdo
						shift <= dat_l;
						reg_r <= dat_r;           -- trava o direito junto com o esquerdo
					else                          -- comeca canal direito
						shift        <= reg_r;
						frame_strobe <= '1';      -- pede a proxima amostra
					end if;
				end if;
				
				elsif falling then
					if load = '1' then                -- MSB
						sd    <= shift(WIDTH - 1);
						shift <= shift(WIDTH - 2 downto 0) & '0';
						cnt   <= 1;
						load  <= '0';
					elsif cnt >= 1 and cnt < WIDTH then   -- demais bits
						sd    <= shift(WIDTH - 1);
						shift <= shift(WIDTH - 2 downto 0) & '0';
						cnt   <= cnt + 1;
					else
						sd <= '0';
					end if;
				end if;
			end if;
	end process;
	
	sdata <= sd;

end architecture;