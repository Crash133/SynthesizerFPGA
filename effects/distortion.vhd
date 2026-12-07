-- Distorcao (overdrive): amplifica o sinal e o "esmaga" ao se aproximar do fundo de escala.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.wave_pkg.all;

entity distortion is
	generic (
		DRIVE_SHIFT : integer range 0 to 6 := 3;  -- ganho = 2^DRIVE_SHIFT
		OUT_SHIFT   : integer range 0 to 2 := 1); -- saida dividida por 2^OUT_SHIFT
	port (
		clk    : in  std_logic;
		enable : in  std_logic;
		x_in   : in  std_logic_vector(AUDIO_BITS - 1 downto 0);
		y_out  : out std_logic_vector(AUDIO_BITS - 1 downto 0)
    );
end entity;

architecture behavioural of distortion is
	constant W  : integer := AUDIO_BITS;
	constant LW : integer := W + DRIVE_SHIFT + 1;     -- largura com folga: o ganho nao estoura
	
	signal y_r : signed(W - 1 downto 0) := (others => '0');
begin
	process(clk)
		constant HALF : signed(LW - 1 downto 0) := to_signed(2 ** (W - 2), LW);        -- metade da escala cheia
		constant MAXV : signed(LW - 1 downto 0) := to_signed(2 ** (W - 1) - 1, LW);    -- escala cheia
		variable u, a, o : signed(LW - 1 downto 0);
	begin
		if rising_edge(clk) then
			u := shift_left(resize(signed(x_in), LW), DRIVE_SHIFT);
			a := abs(u);
			if a > HALF then
				a := HALF + shift_right(a - HALF, 2);
			end if;
			
			if a > MAXV then
				a := MAXV;
			end if;
			
			if u < 0 then
				o := -a;
			else
				o := a;
			end if;
			
			if enable = '1' then
				y_r <= resize(shift_right(o, OUT_SHIFT), W);
			else
				y_r <= signed(x_in);
			end if;
		end if;
	end process;
	
	y_out <= std_logic_vector(y_r);
end architecture;