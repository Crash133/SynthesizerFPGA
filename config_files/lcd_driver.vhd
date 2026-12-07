library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.poly_pkg.all;
use work.lcd_pkg.all;

entity lcd_driver is
	port (
		clk      : in  std_logic;
		gate     : in  std_logic_vector(N_VOICES - 1 downto 0);
		keys     : in  key_arr_t;
		octs     : in  oct_arr_t;
		lcd_data : out std_logic_vector(7 downto 0);
		lcd_rs   : out std_logic;
		lcd_rw   : out std_logic;
		lcd_en   : out std_logic;
		lcd_on   : out std_logic;
		lcd_blon : out std_logic);
end entity;

architecture behavioural of lcd_driver is
	-- tempos em ciclos de clock de 50 MHz (1 ciclo = 20 ns)
	constant POWERUP_CLKS   : integer := 1_000_000;   -- 20 ms
	constant SETUP_CLKS     : integer := 5;           -- 100 ns de dado estavel antes de EN subir
	constant EN_CLKS        : integer := 25;          -- 500 ns de EN em 1
	constant HOLD_CLKS      : integer := 5;           -- 100 ns de dado estavel depois de EN descer
	constant WAIT_INIT_CLKS : integer := 250_000;     -- 5 ms (cobre o "limpa tela", 1,64 ms)
	constant WAIT_RUN_CLKS  : integer := 2_500;       -- 50 us (comandos e escrita levam ~40 us)
	
	constant N_INIT : integer := 7;
	type init_rom_t is array (0 to N_INIT - 1) of std_logic_vector(7 downto 0);
	constant INIT_ROM : init_rom_t := (x"38", x"38", x"38", x"08", x"01", x"06", x"0C");
	
	type state_t is (ST_POWERUP, ST_LOAD, ST_SETUP, ST_ENABLE, ST_HOLD, ST_WAIT);
	signal state : state_t := ST_POWERUP;
	
	signal cnt       : integer range 0 to POWERUP_CLKS := 0;   -- temporizador do estado
	signal init_done : std_logic := '0';
	signal ii        : integer range 0 to N_INIT - 1 := 0;     -- comando de inicializacao atual
	signal pos       : integer range 0 to 33 := 0;             -- 0: cmd linha 1 | 1..16: chars | 17: cmd linha 2 | 18..33: chars
	
	signal data_r : std_logic_vector(7 downto 0) := (others => '0');
	signal rs_r   : std_logic := '0';
	signal en_r   : std_logic := '0';

begin
	process(clk)
	begin
		if rising_edge(clk) then
			case state is
				-- espera inicial
				when ST_POWERUP =>
					if cnt = POWERUP_CLKS then
						cnt   <= 0;
						state <= ST_LOAD;
					else
						cnt <= cnt + 1;
					end if;
				-- escolhe o proximo byte a enviar (1 ciclo)
				when ST_LOAD =>
					if init_done = '0' then
						data_r <= INIT_ROM(ii);
						rs_r   <= '0';                                   -- comando
					elsif pos = 0 then
						data_r <= x"80";                                 -- cursor: linha 1, coluna 0
						rs_r   <= '0';
					elsif pos = 17 then
						data_r <= x"C0";                                 -- cursor: linha 2, coluna 0
						rs_r   <= '0';
					elsif pos < 17 then
						data_r <= lcd_char(pos - 1, gate, keys, octs);   -- caracteres 0..15
						rs_r   <= '1';                                   -- dado
					else
						data_r <= lcd_char(pos - 2, gate, keys, octs);   -- caracteres 16..31
						rs_r   <= '1';
					end if;
					cnt   <= 0;
					state <= ST_SETUP;
					
				-- dado estavel antes do pulso de EN
				when ST_SETUP =>
					if cnt = SETUP_CLKS then
						cnt   <= 0;
						en_r  <= '1';
						state <= ST_ENABLE;
					else
						cnt <= cnt + 1;
					end if;
					
				-- pulso de EN
				when ST_ENABLE =>
					if cnt = EN_CLKS then
						cnt   <= 0;
						en_r  <= '0';
						state <= ST_HOLD;
					else
						cnt <= cnt + 1;
					end if;
					
				-- dado estavel depois do pulso de EN
				when ST_HOLD =>
					if cnt = HOLD_CLKS then
						cnt   <= 0;
						state <= ST_WAIT;
					else
						cnt <= cnt + 1;
					end if;
					
				-- espera o LCD executar e avanca para o proximo byte
				when ST_WAIT =>
					if (init_done = '0' and cnt = WAIT_INIT_CLKS) or(init_done = '1' and cnt = WAIT_RUN_CLKS) then
						cnt   <= 0;
						state <= ST_LOAD;
						if init_done = '0' then
							if ii = N_INIT - 1 then
								init_done <= '1';
								pos       <= 0;
							else
								ii <= ii + 1;
							end if;
						else
							if pos = 33 then
								pos <= 0;
							else
								pos <= pos + 1;
							end if;
						end if;
					else
						cnt <= cnt + 1;
					end if;
				end case;
			end if;
	end process;
	
	lcd_data <= data_r;
	lcd_rs   <= rs_r;
	lcd_en   <= en_r;
	lcd_rw   <= '0';          -- sempre escrita
	lcd_on   <= '1';
	lcd_blon <= '1';
end architecture;