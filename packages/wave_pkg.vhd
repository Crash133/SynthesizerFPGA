-- wave_sel : "000" seno | "001" quadrada | "010" serra up | "011" serra down | "100" triangular
-- outras combinacoes = silencio
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package wave_pkg is
	constant AUDIO_BITS: integer := 24;
	constant LUT_SIZE : integer := 256; -- 8 bits de fase
	subtype sample_t is signed(AUDIO_BITS - 1 downto 0);
	type lut_t is array (0 to LUT_SIZE - 1) of sample_t;

	constant AMP : integer := ((2 ** (AUDIO_BITS - 1) - 1) / 10) * 9; -- amplitude de pico
	constant SINE, SQUARE, SAWUP, SAWDOWN, TRIANGLE: lut_t;	
	
	function wave_sample(sel : std_logic_vector(2 downto 0);
								idx : integer range 0 to LUT_SIZE - 1) return sample_t;
end package;


library ieee;
use ieee.numeric_std.all;
use ieee.math_real.all;

package body wave_pkg is
	--SINE
	function init_sine return lut_t is
		variable t : lut_t;
	begin
		for i in 0 to LUT_SIZE - 1 loop
			t(i) := to_signed(integer(round(sin(2.0 * MATH_PI * real(i) / 256.0) * real(AMP))), AUDIO_BITS);
		end loop;
		return t;
	end function;
	
	--SQUARE
	function init_square return lut_t is
		variable t : lut_t;
	begin
		for i in 0 to LUT_SIZE - 1 loop
			if i < 128 then
				t(i) := to_signed(AMP * 3 / 5, AUDIO_BITS);
			else
				t(i) := to_signed(-AMP * 3 / 5, AUDIO_BITS);
			end if;
		end loop;
		return t;
	end function;
	
	--SAW UP
	function init_sawup return lut_t is
		variable t : lut_t;
	begin
        for i in 0 to LUT_SIZE - 1 loop
            t(i) := to_signed((((2 * i - 255) * AMP) / 255) * 3 / 5, AUDIO_BITS);
        end loop;
        return t;
    end function;

	--SAW DOWN (provavelmente sera removida, não muda quase nada comparado a outra)
	function init_sawdown return lut_t is
		variable t : lut_t;
	begin
		for i in 0 to LUT_SIZE - 1 loop
			t(i) := to_signed((((255 - 2 * i) * AMP) / 255) * 3 / 5, AUDIO_BITS);
		end loop;
		return t;
	end function;

	--TRIANGLE
	function init_tri return lut_t is
		variable t : lut_t;
		variable j : integer;
	begin
		for i in 0 to LUT_SIZE - 1 loop
			if i < 128 then
				j := i;
			else
				j := 255 - i;
			end if;
			t(i) := to_signed(((2 * j - 127) * AMP) / 127, AUDIO_BITS);
		end loop;
		return t;
	end function;

	constant SINE     : lut_t := init_sine;
	constant SQUARE   : lut_t := init_square;
	constant SAWUP    : lut_t := init_sawup;
	constant SAWDOWN  : lut_t := init_sawdown;
	constant TRIANGLE : lut_t := init_tri;

	function wave_sample(sel : std_logic_vector(2 downto 0);
								idx : integer range 0 to LUT_SIZE - 1) return sample_t is
	begin
		case sel is
			when "000"  => return SINE(idx);
			when "001"  => return SQUARE(idx);
			when "010"  => return SAWUP(idx);
			when "011"  => return SAWDOWN(idx);
			when "100"  => return TRIANGLE(idx);
			when others => return to_signed(0, AUDIO_BITS);
		end case;
	end function;
end package body;