LIBRARY ieee;
USE ieee.std_logic_1164.all;

LIBRARY altera_mf;
USE altera_mf.all;

ENTITY audio_pll IS
	PORT (
		inclk0 : IN  STD_LOGIC := '0';
		c0     : OUT STD_LOGIC);
END audio_pll;

ARCHITECTURE behavioural OF audio_pll IS
	SIGNAL sub_wire0 : STD_LOGIC_VECTOR (4 DOWNTO 0);
	SIGNAL sub_wire1 : STD_LOGIC_VECTOR (1 DOWNTO 0);

	COMPONENT altpll
		GENERIC (
			bandwidth_type         : STRING;
			clk0_divide_by         : NATURAL;
			clk0_duty_cycle        : NATURAL;
			clk0_multiply_by       : NATURAL;
			clk0_phase_shift       : STRING;
			compensate_clock       : STRING;
			inclk0_input_frequency : NATURAL;
			intended_device_family : STRING;
			lpm_type               : STRING;
			operation_mode         : STRING;
			pll_type               : STRING;
			width_clock            : NATURAL);
			
		PORT (
			inclk : IN  STD_LOGIC_VECTOR (1 DOWNTO 0);
			clk   : OUT STD_LOGIC_VECTOR (4 DOWNTO 0));
	END COMPONENT;
BEGIN
	sub_wire1 <= '0' & inclk0;
	c0        <= sub_wire0(0);

	altpll_component : altpll
	GENERIC MAP (										-- 50 MHz
		bandwidth_type				=> "AUTO",
		clk0_divide_by				=> 175,
		clk0_duty_cycle			=> 50,
		clk0_multiply_by			=> 43,
		clk0_phase_shift			=> "0",
		compensate_clock			=> "CLK0",
		inclk0_input_frequency	=> 20000,      -- 20000 ps = 50 MHz
		intended_device_family	=> "Cyclone IV E",
		lpm_type						=> "altpll",
		operation_mode				=> "NO_COMPENSATION",
		pll_type						=> "AUTO",
		width_clock					=> 5)
        
	PORT MAP (
		inclk => sub_wire1,
		clk   => sub_wire0);
END behavioural;
