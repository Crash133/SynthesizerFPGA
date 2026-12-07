-- note_table.vhd
-- 8 chaves = 8 notas (C D E F G A B C), 2 chaves = oitava (4 oitavas).
-- Saida: phase_inc do NCO e gate (alguma nota pressionada).
--
-- phase_inc = f * 2^32 / 48000, com f = 440 * 2^((n - 69)/12)  (n = numero MIDI, A4 = 69)
-- A tabela guarda a oitava mais grave (C3..C4); as outras sao o mesmo valor
-- deslocado para a esquerda (cada bit = +1 oitava = dobro da frequencia).
--
--   oct = "00" : C3..C4   (130,8 .. 261,6 Hz)
--   oct = "01" : C4..C5   (261,6 .. 523,3 Hz)
--   oct = "10" : C5..C6   (523,3 .. 1046,5 Hz)
--   oct = "11" : C6..C7   (1046,5 .. 2093,0 Hz)
--
-- Prioridade: se varias chaves estiverem ligadas, a nota mais aguda prevalece.
-- (Com 8 vozes, cada chave passara a controlar uma voz propria.)

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity note_table is
    port (
        note_sw   : in  std_logic_vector(7 downto 0);   -- bit 0 = C ... bit 7 = C da oitava seguinte
        oct       : in  std_logic_vector(1 downto 0);
        phase_inc : out unsigned(31 downto 0);
        gate      : out std_logic
    );
end entity;

architecture rtl of note_table is

    type tab_t is array (0 to 7) of unsigned(31 downto 0);
    constant BASE : tab_t := (
        0 => to_unsigned(11704930, 32),   -- C3   130,81 Hz
        1 => to_unsigned(13138339, 32),   -- D3   146,83 Hz
        2 => to_unsigned(14747287, 32),   -- E3   164,81 Hz
        3 => to_unsigned(15624207, 32),   -- F3   174,61 Hz
        4 => to_unsigned(17537579, 32),   -- G3   196,00 Hz
        5 => to_unsigned(19685267, 32),   -- A3   220,00 Hz
        6 => to_unsigned(22095965, 32),   -- B3   246,94 Hz
        7 => to_unsigned(23409859, 32)    -- C4   261,63 Hz
    );

    signal sel : integer range 0 to 7 := 0;

begin

    -- codificador de prioridade (o ultimo '1' do laco, de maior indice, vence)
    process(note_sw)
        variable n   : integer range 0 to 7;
        variable any : std_logic;
    begin
        n   := 0;
        any := '0';
        for i in 0 to 7 loop
            if note_sw(i) = '1' then
                n   := i;
                any := '1';
            end if;
        end loop;
        sel  <= n;
        gate <= any;
    end process;

    phase_inc <= shift_left(BASE(sel), to_integer(unsigned(oct)));

end architecture;
