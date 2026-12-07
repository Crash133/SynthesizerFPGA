-- voice_alloc.vhd
--
-- Decide qual voz toca qual tecla.
--
-- Funcionamento: um varredor visita UMA tecla por ciclo de clock (13 ciclos para
-- varrer todas; a 50 MHz isso e instantaneo para quem toca).
--
--   - tecla k solta : as vozes que a seguravam recebem gate = 0 (entram em release)
--   - tecla k ligada e nenhuma voz a segura (nota nova): escolhe uma voz
--         1o) uma voz LIVRE      (gate = 0 e ADSR em IDLE)
--         2o) senao, uma voz em RELEASE (gate = 0 mas ainda soando): "rouba" a voz
--         3o) senao (as 8 vozes estao com tecla pressionada): ignora por enquanto;
--             a tecla e tentada de novo na proxima varredura
--
-- A oitava e travada no momento em que a nota comeca.
--
-- Saidas key_o / oct_o: tecla e oitava de cada voz (usadas pelo LCD).

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.note_pkg.all;
use work.poly_pkg.all;

entity voice_alloc is
    port (
        clk    : in  std_logic;
        keys   : in  std_logic_vector(N_KEYS - 1 downto 0);     -- ja sincronizadas
        oct    : in  std_logic_vector(1 downto 0);
        active : in  std_logic_vector(N_VOICES - 1 downto 0);   -- ADSR de cada voz fora de IDLE
        gate   : out std_logic_vector(N_VOICES - 1 downto 0);   -- nota ligada
        pinc   : out phase_arr_t;                                -- frequencia de cada voz
        key_o  : out key_arr_t;                                  -- tecla de cada voz
        oct_o  : out oct_arr_t                                   -- oitava de cada voz
    );
end entity;

architecture rtl of voice_alloc is

    signal v_gate : std_logic_vector(N_VOICES - 1 downto 0) := (others => '0');
    signal v_key  : key_arr_t := (others => 0);    -- tecla que cada voz toca
    signal v_oct  : oct_arr_t := (others => 0);    -- oitava travada de cada voz
    signal k      : integer range 0 to N_KEYS - 1 := 0;   -- tecla sendo visitada

begin

    process(clk)
        variable holder  : boolean;                    -- alguma voz ja segura a tecla k?
        variable free_v  : integer range 0 to N_VOICES;
        variable steal_v : integer range 0 to N_VOICES;
        variable sel     : integer range 0 to N_VOICES;
    begin
        if rising_edge(clk) then

            -- avanca o varredor
            if k = N_KEYS - 1 then
                k <= 0;
            else
                k <= k + 1;
            end if;

            -- alguma voz com gate ligado ja toca a tecla k?
            holder := false;
            for v in 0 to N_VOICES - 1 loop
                if v_gate(v) = '1' and v_key(v) = k then
                    holder := true;
                end if;
            end loop;

            if keys(k) = '0' then
                -- tecla solta: manda as vozes dela para o release
                for v in 0 to N_VOICES - 1 loop
                    if v_gate(v) = '1' and v_key(v) = k then
                        v_gate(v) <= '0';
                    end if;
                end loop;

            elsif not holder then
                -- tecla nova: procura uma voz (a de menor indice vence)
                free_v  := N_VOICES;
                steal_v := N_VOICES;
                for v in N_VOICES - 1 downto 0 loop
                    if v_gate(v) = '0' then
                        if active(v) = '0' then
                            free_v := v;
                        else
                            steal_v := v;
                        end if;
                    end if;
                end loop;

                if free_v < N_VOICES then
                    sel := free_v;
                else
                    sel := steal_v;
                end if;

                if sel < N_VOICES then
                    v_gate(sel) <= '1';
                    v_key(sel)  <= k;
                    v_oct(sel)  <= to_integer(unsigned(oct));
                end if;
            end if;

        end if;
    end process;

    gate  <= v_gate;
    key_o <= v_key;
    oct_o <= v_oct;

    g_pinc : for v in 0 to N_VOICES - 1 generate
        pinc(v) <= note_phase_inc(v_key(v), v_oct(v));
    end generate;

end architecture;