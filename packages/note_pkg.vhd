-- f = phase_inc * 48000 / 2^32
-- phase_inc = f * 2^32 / 48000
-- 440.0 Hz = phase_inc * 48000 / 4.294.967.296
-- phase_inc = 440.0 * 4.294.967.296 / 48000
-- phase_inc = 440.0 * 89.478,48533333333 = constante
-- phase_inc para A4 = 39.370.533,54666667
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package note_pkg is
	constant N_KEYS : integer := 13;
	subtype phase_t is unsigned(31 downto 0);
	type phase_tab_t is array (0 to N_KEYS - 1) of phase_t;

	constant NOTE_BASE : phase_tab_t := (
		0 => to_unsigned(11704930, 32),		-- C3    130,81 Hz
		1 => to_unsigned(12400941, 32),		-- C#3   138,59 Hz
		2 => to_unsigned(13138339, 32),		-- D3    146,83 Hz
		3 => to_unsigned(13919586, 32),		-- D#3   155,56 Hz
		4 => to_unsigned(14747287, 32),		-- E3    164,81 Hz
		5 => to_unsigned(15624207, 32),		-- F3    174,61 Hz
		6 => to_unsigned(16553270, 32),		-- F#3   185,00 Hz
		7 => to_unsigned(17537579, 32),		-- G3    196,00 Hz
		8 => to_unsigned(18580418, 32),		-- G#3   207,65 Hz
		9 => to_unsigned(19685267, 32),		-- A3    220,00 Hz
		10 => to_unsigned(20855814, 32),		-- A#3   233,08 Hz
		11 => to_unsigned(22095965, 32),		-- B3    246,94 Hz
		12 => to_unsigned(23409859, 32));	-- C4    261,63 Hz

	function note_phase_inc(note : integer range 0 to N_KEYS - 1;
									oct  : integer range 0 to 3) return phase_t;
end package;

package body note_pkg is
	function note_phase_inc(note : integer range 0 to N_KEYS - 1;
									oct  : integer range 0 to 3) return phase_t is
	begin
		return shift_left(NOTE_BASE(note), oct);
	end function;
end package body;