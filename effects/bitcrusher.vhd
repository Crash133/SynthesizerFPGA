-- Altera o som de duas maneiras, por redução de bits e por redução na taxa de amostragem.
--	1 - 24 bits -> som padrão; 8 bits -> som sujo;
-- 2 - Usa o DIV para "segurar" as amostras => 4 -> 12 kHz
-- 24 bits e DIV = 1 deixa o efeito "transparente"

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.wave_pkg.all;

entity bitcrusher is
	generic (
		KEEP_BITS : integer range 1 to 24 := 6;
		DIV       : integer range 1 to 16 := 4);
	port (
		clk    : in  std_logic;
		strobe : in  std_logic;
		enable : in  std_logic;
		x_in   : in  std_logic_vector(AUDIO_BITS - 1 downto 0);
		y_out  : out std_logic_vector(AUDIO_BITS - 1 downto 0));
end entity;

architecture behavioural of bitcrusher is
	constant W : integer := AUDIO_BITS;
	constant MASK : signed(W - 1 downto 0) := shift_left(to_signed(-1, W), W - KEEP_BITS);

	signal cnt  : integer range 0 to DIV - 1 := 0;
	signal hold : signed(W - 1 downto 0) := (others => '0');
	signal y_r  : signed(W - 1 downto 0) := (others => '0');
begin
	process(clk)
	begin
		if rising_edge(clk) then
			if strobe = '1' then
				if cnt = DIV - 1 then
					cnt  <= 0;
					hold <= signed(x_in) and MASK;
				else
					cnt <= cnt + 1;
				end if;
			end if;
				if enable = '1' then
					y_r <= hold;
				else
					y_r <= signed(x_in);
				end if;
		end if;
	end process;

	y_out <= std_logic_vector(y_r);
end architecture;