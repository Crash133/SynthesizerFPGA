library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.note_pkg.all;
use work.poly_pkg.all;

package lcd_pkg is
	function lcd_char(
		c    : integer range 0 to 31;
		gate : std_logic_vector(N_VOICES - 1 downto 0);
		keys : key_arr_t;
		octs : oct_arr_t) return std_logic_vector;
end package;

package body lcd_pkg is
	type letter_t is array (0 to N_KEYS - 1) of character;
	type sharp_t  is array (0 to N_KEYS - 1) of boolean;
	--                                 C   C#  D   D#  E   F   F#  G   G#  A   A#  B   C'
	constant LETTER   : letter_t := ('C','C','D','D','E','F','F','G','G','A','A','B','C');
	constant IS_SHARP : sharp_t  := (false,true,false,true,false,false,true,false,true,false,true,false,false);

	function lcd_char(
		c    : integer range 0 to 31;
		gate : std_logic_vector(N_VOICES - 1 downto 0);
		keys : key_arr_t;
		octs : oct_arr_t) return std_logic_vector is
			variable slot   : integer range 0 to 7;     -- qual voz esta nesta posicao
			variable within : integer range 0 to 3;     -- posicao dentro do slot de 4 caracteres
			variable k      : integer range 0 to N_KEYS - 1;
			variable o      : integer range 0 to 9;     -- numero da oitava exibido
			variable ch     : character;
	begin
		slot   := (c / 16) * 4 + (c mod 16) / 4;
		within := c mod 4;
		k      := keys(slot);
		o      := 3 + octs(slot);
		if k = N_KEYS - 1 then          -- C' fica na oitava seguinte
			o := o + 1;
		end if;
		
		ch := ' ';
		if gate(slot) = '1' then
			case within is
				when 0 =>
					ch := LETTER(k);
				when 1 =>
					if IS_SHARP(k) then
						ch := '#';
					else
						ch := character'val(48 + o);
					end if;
				when 2 =>
					if IS_SHARP(k) then
						ch := character'val(48 + o);
					end if;
				when others =>
					null;
			end case;
		end if;
		
		return std_logic_vector(to_unsigned(character'pos(ch), 8));
	end function;
end package body;