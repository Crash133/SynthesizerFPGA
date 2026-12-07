library ieee;
use ieee.std_logic_1164.all;

entity fx_toggle is
	generic (
		DEBOUNCE_CLKS : integer := 1_000_000); -- 20 ms a 50 MHz
	port (
		clk   : in  std_logic;
		btn_n : in  std_logic;
		state : out std_logic);
end entity;

architecture behavioural of fx_toggle is
	signal m, s   : std_logic := '1'; -- sincronizador
	signal stable : std_logic := '1';
	signal cnt    : integer range 0 to DEBOUNCE_CLKS := 0;
	signal st_r   : std_logic := '0';
begin
	process(clk)
	begin
		if rising_edge(clk) then
			m <= btn_n;
			s <= m;
			if s /= stable then
         -- a entrada difere do valor aceito: conta quanto tempo isso dura
				if cnt = DEBOUNCE_CLKS then
					cnt <= 0;
					stable <= s;
					if s = '0' then
						st_r <= not st_r;
					end if;
				else
					cnt <= cnt + 1;
				end if;
			else
				cnt <= 0;
			end if;
		end if;
	end process;
	
	state <= st_r;
end architecture;