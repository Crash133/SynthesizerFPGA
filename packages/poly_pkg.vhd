library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.note_pkg.all;
use work.wave_pkg.all;

package poly_pkg is

    constant N_VOICES : integer := 8;

    -- um phase_inc por voz
    type phase_arr_t  is array (0 to N_VOICES - 1) of phase_t;

    -- uma amostra de AUDIO_BITS bits por voz
    type sample_arr_t is array (0 to N_VOICES - 1) of std_logic_vector(AUDIO_BITS - 1 downto 0);
	 
	type key_arr_t is array (0 to N_VOICES - 1) of integer range 0 to N_KEYS - 1;
	type oct_arr_t is array (0 to N_VOICES - 1) of integer range 0 to 3;

end package;