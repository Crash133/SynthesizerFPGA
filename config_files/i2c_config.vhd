library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity i2c_config is
	port ( 	clk      : in    std_logic;		-- 50 MHz
				reset_n  : in    std_logic;		-- ativo em 0
				i2c_sclk : out   std_logic;
				i2c_sdat : inout std_logic;
				done     : out   std_logic);		-- '1' quando todos os registradores foram escritos, indo pro LEDG0
end entity;

architecture behavioural of i2c_config is
	constant N_REGS     : integer := 9;
	constant TICK_DIV   : integer := 125;   -- 50 MHz / 125 = 400 kHz de tick // 4 ticks por bit => SCL = 100 kHz
	constant CODEC_ADDR : std_logic_vector(7 downto 0) := x"34";

	type rom_t is array (0 to N_REGS-1) of std_logic_vector(15 downto 0);
	constant ROM : rom_t := (
		0 => x"1E00",		-- R15 Reset
		1 => x"0C00",		-- R6  Power down: tudo ligado
		2 => x"0812",		-- R4  Analog path: DAC selecionado, mic mudo, bypass off
		3 => x"0A00",		-- R5  Digital path: sem mute, sem de-emphasis
		4 => x"047F",		-- R2  Left headphone volume  (0x47F = +6 dB)
		5 => x"067F",		-- R3  Right headphone volume
		6 => x"0E4A",		-- R7  Digital format: master, I2S, 16 bits
		7 => x"1000",		-- R8  Sampling: USB mode, BOSR=0, SR=0000 => 48 kHz com MCLK 12 MHz
		8 => x"1201");		-- R9  Active

	type state_t is (S_WAIT, S_START, S_BIT, S_STOP, S_DONE);
	signal state    : state_t := S_WAIT;

	signal tick_cnt : integer range 0 to TICK_DIV-1 := 0;
	signal tick     : std_logic := '0';
	signal ph       : integer range 0 to 3  := 0;
	signal bc       : integer range 0 to 26 := 0;
	signal idx      : integer range 0 to N_REGS-1 := 0;
	signal wait_cnt : integer range 0 to 8000 := 8000;   -- ~20 ms de espera inicial

	signal scl_o    : std_logic := '1';
	signal sda_o    : std_logic := '1';
	signal frame    : std_logic_vector(26 downto 0);

begin
	       -- 8 (end)  +1 (ack)+  8                   +1 (ack)+ 8                  +1 (ack)= 27 bits
	frame <= CODEC_ADDR & '1' & ROM(idx)(15 downto 8) & '1' & ROM(idx)(7 downto 0) & '1';

	i2c_sclk <= scl_o;
	i2c_sdat <= '0' when sda_o = '0' else 'Z';   -- open-drain
	done     <= '1' when state = S_DONE else '0';
	
	process(clk)
	begin
		if rising_edge(clk) then
			-- gerador de tick
			tick <= '0';
			if tick_cnt = TICK_DIV-1 then
				tick_cnt <= 0;
				tick     <= '1';
			else
				tick_cnt <= tick_cnt + 1;
			end if;
         
			if reset_n = '0' then
				state    <= S_WAIT;
				ph       <= 0;
				bc       <= 0;
				idx      <= 0;
				wait_cnt <= 8000;
				scl_o    <= '1';
				sda_o    <= '1';
            
			elsif tick = '1' then
				case state is
					when S_WAIT =>
						scl_o <= '1';
						sda_o <= '1';
						if wait_cnt = 0 then
							ph    <= 0;
							state <= S_START;
						else
							wait_cnt <= wait_cnt - 1;
						end if;
                    
					when S_START =>
						case ph is
							when 0 => scl_o <= '1'; sda_o <= '1'; ph <= 1;
							when 1 => sda_o <= '0';               ph <= 2;  -- condicao START
							when 2 => scl_o <= '0';               ph <= 3;
							when others =>
								ph    <= 0;
								bc    <= 0;
								state <= S_BIT;
							end case;
                    
					when S_BIT =>
						case ph is
							when 0 => scl_o <= '0'; sda_o <= frame(26 - bc); ph <= 1;
							when 1 => scl_o <= '1';                          ph <= 2;
							when 2 =>                                        ph <= 3;
							when others =>
								scl_o <= '0';
								ph    <= 0;
								if bc = 26 then
									state <= S_STOP;
								else
									bc <= bc + 1;
								end if;
						end case;
						
					when S_STOP =>
						case ph is
							when 0 => scl_o <= '0'; sda_o <= '0'; ph <= 1;
							when 1 => scl_o <= '1';               ph <= 2;
							when 2 => sda_o <= '1';               ph <= 3;  -- condicao STOP
							when others =>
								ph       <= 0;
								wait_cnt <= 100;
								if idx = N_REGS-1 then
									state <= S_DONE;
								else
									idx   <= idx + 1;
									state <= S_WAIT;
								end if;
						end case;
						
					when S_DONE =>
						scl_o <= '1';
						sda_o <= '1';
					end case;
			end if;
		end if;
	end process;

end architecture;
