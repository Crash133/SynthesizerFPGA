library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.wave_pkg.all;
use work.poly_pkg.all;

entity mixer is
	generic (SHIFT : integer range 0 to 3 := 2);
	port (
		clk    : in  std_logic;
		strobe : in  std_logic;                                  -- 1 pulso por amostra
		voices : in  sample_arr_t;
		mix    : out std_logic_vector(AUDIO_BITS - 1 downto 0));
end entity;

architecture behavioural of mixer is
	constant ACC_W : integer := AUDIO_BITS + 3;
	constant MAXV  : signed(ACC_W - 1 downto 0) := to_signed(2 ** (AUDIO_BITS - 1) - 1, ACC_W);
	constant MINV  : signed(ACC_W - 1 downto 0) := to_signed(-(2 ** (AUDIO_BITS - 1)), ACC_W);
	
	signal st1, st2 : std_logic := '0';                    -- strobe atrasado de 1 e 2 ciclos
	signal acc      : signed(ACC_W - 1 downto 0) := (others => '0');
	signal idx      : integer range 0 to N_VOICES := N_VOICES;   -- N_VOICES = parado
	signal mix_r    : signed(AUDIO_BITS - 1 downto 0) := (others => '0');

begin
	process(clk)
		variable total : signed(ACC_W - 1 downto 0);
	begin
		if rising_edge(clk) then
			-- as vozes levam 2 ciclos depois do strobe para ter a amostra nova pronta
			st1 <= strobe;
			st2 <= st1;
            
			if st2 = '1' then
				acc <= (others => '0');
				idx <= 0;
			elsif idx < N_VOICES then
				total := acc + resize(signed(voices(idx)), ACC_W);
				acc   <= total;
				idx   <= idx + 1;
				if idx = N_VOICES - 1 then
					-- ultima voz somada: escala e satura
					total := shift_right(total, SHIFT);
					if total > MAXV then
						mix_r <= MAXV(AUDIO_BITS - 1 downto 0);
					elsif total < MINV then
						mix_r <= MINV(AUDIO_BITS - 1 downto 0);
					else
						mix_r <= total(AUDIO_BITS - 1 downto 0);
					end if;
				end if;
			end if;
		end if;
	end process;

	mix <= std_logic_vector(mix_r);
end architecture;