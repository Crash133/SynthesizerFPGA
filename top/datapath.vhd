library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.note_pkg.all;
use work.wave_pkg.all;
use work.poly_pkg.all;
use work.cfg_pkg.all;

entity datapath is
	port (
		CLOCK_50    : in	std_logic;
		KEY         : in	std_logic_vector(2 downto 0);
		SW          : in	std_logic_vector(17 downto 0);
		LEDG        : out std_logic_vector(8 downto 0);
		LEDR			: out std_logic_vector(1 downto 0);

		-- configuracao do codec
		I2C_SCLK    : out   std_logic;
		I2C_SDAT    : inout std_logic;

		-- audio
		AUD_XCK     : out   std_logic;
		AUD_BCLK    : in    std_logic;
		AUD_DACLRCK : in    std_logic;
		AUD_DACDAT  : out   std_logic;
		
		-- LCD
		LCD_DATA    : out std_logic_vector(7 downto 0);
		LCD_RS      : out std_logic;
		LCD_RW      : out std_logic;
		LCD_EN      : out std_logic;
		LCD_ON      : out std_logic;
		LCD_BLON    : out std_logic);
end entity;

architecture behavioural of datapath is
	signal strobe, cfg_ok, env_active: std_logic;

	-- sincronizadores de entradas assincronas
	signal sw_m, sw_s: std_logic_vector(17 downto 0) := (others => '0');
	signal keys: std_logic_vector(N_KEYS - 1 downto 0);
	
	signal gates, actives   : std_logic_vector(N_VOICES - 1 downto 0);
	signal pincs    : phase_arr_t;
	signal vsamples : sample_arr_t;
	
	signal v_keys : key_arr_t; --LCD
	signal v_octs : oct_arr_t;
	
	signal mix, dist_out, crush_out, fx_out : std_logic_vector(AUDIO_BITS - 1 downto 0);
	signal dist_on, crush_on : std_logic;
	
	component audio_pll IS
	PORT (
		inclk0 : IN  STD_LOGIC := '0';
		c0     : OUT STD_LOGIC);
	END component;
	
	component i2c_config is
	port ( 	clk      : in    std_logic;
				reset_n  : in    std_logic;
				i2c_sclk : out   std_logic;
				i2c_sdat : inout std_logic;
				done     : out   std_logic);
	end component;
	
	component tone_gen is
	port (
		clk      : in  std_logic;
		strobe   : in  std_logic;
		phase_inc: in unsigned(31 downto 0);
		gate     : in  std_logic;
		wave_sel : in  std_logic_vector(2 downto 0);
		active   : out std_logic;
		sample   : out std_logic_vector(AUDIO_BITS - 1 downto 0));
	end component;
	
	component note_select is
	port (
		clk       : in  std_logic;
		keys      : in  std_logic_vector(N_KEYS - 1 downto 0);
		oct       : in  std_logic_vector(1 downto 0);
		phase_inc : out phase_t;
		gate      : out std_logic);
	end component;
	
	component i2s_tx is
	generic (WIDTH : integer range 16 to 24 := 24);
	port (
		clk          : in  std_logic;
		bclk         : in  std_logic;
		lrck         : in  std_logic;
		dat_l        : in  std_logic_vector(WIDTH - 1 downto 0);
		dat_r        : in  std_logic_vector(WIDTH - 1 downto 0);
		frame_strobe : out std_logic;
		sdata        : out std_logic);
	end component;
	
	component voice_alloc is
    port (
        clk    : in  std_logic;
        keys   : in  std_logic_vector(N_KEYS - 1 downto 0);
        oct    : in  std_logic_vector(1 downto 0);
        active : in  std_logic_vector(N_VOICES - 1 downto 0);
        gate   : out std_logic_vector(N_VOICES - 1 downto 0);
        pinc   : out phase_arr_t;
		  key_o  : out key_arr_t;
		  oct_o  : out oct_arr_t);
	 end component;
	 
	component mixer is
	generic (
		SHIFT : integer range 0 to 3 := 2);
	port (
		clk    : in  std_logic;
		strobe : in  std_logic;
		voices : in  sample_arr_t;
		mix    : out std_logic_vector(AUDIO_BITS - 1 downto 0));
	end component;
	
	component lcd_driver is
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
	end component;

	component fx_toggle is
	generic (
		DEBOUNCE_CLKS : integer := 1_000_000);
	port (
		clk   : in  std_logic;
		btn_n : in  std_logic;
		state : out std_logic);
end component;
	
	component distortion is
    generic (
        DRIVE_SHIFT : integer range 0 to 6 := 3;
        OUT_SHIFT   : integer range 0 to 2 := 1);
    port (
        clk    : in  std_logic;
        enable : in  std_logic;
        x_in   : in  std_logic_vector(AUDIO_BITS - 1 downto 0);
        y_out  : out std_logic_vector(AUDIO_BITS - 1 downto 0)
    );
	end component;
	
	component bitcrusher is
    generic (
        KEEP_BITS : integer range 1 to 24 := 6;
        DIV       : integer range 1 to 16 := 4);
    port (
        clk    : in  std_logic;
        strobe : in  std_logic;
        enable : in  std_logic;
        x_in   : in  std_logic_vector(AUDIO_BITS - 1 downto 0);
        y_out  : out std_logic_vector(AUDIO_BITS - 1 downto 0)
    );
	end component;
	 
begin
	process(CLOCK_50)
	begin
		if rising_edge(CLOCK_50) then
			sw_m  <= SW;
			sw_s  <= sw_m;
		end if;
	end process;

	keys_generate: for i in 0 to 12 generate
		keys(i) <= sw_s(17 - i);
	end generate keys_generate;
	
	u_alloc : voice_alloc
        port map (
            clk    => CLOCK_50,
            keys   => keys,
            oct    => sw_s(4 downto 3),
            active => actives,
            gate   => gates,
            pinc   => pincs,
				key_o => v_keys,
				oct_o => v_octs
        );

	pll: audio_pll
	port map (
		inclk0 => CLOCK_50,
		c0 => AUD_XCK);
			
	cfg: i2c_config
	port map (
		clk => CLOCK_50,
		reset_n => KEY(0),
		i2c_sclk => I2C_SCLK,
		i2c_sdat => I2C_SDAT,
		done => cfg_ok);
		
	gen_voices : for v in 0 to N_VOICES - 1 generate
		voice : entity work.tone_gen
			port map (
				clk       => CLOCK_50,
				strobe    => strobe,
				gate      => gates(v),
				phase_inc => pincs(v),
				wave_sel  => sw_s(2 downto 0),
				active    => actives(v),
				sample    => vsamples(v));
	end generate;

		
	mixz : mixer
		generic map (SHIFT => 2)
		port map (
			clk    => CLOCK_50,
			strobe => strobe,
			voices => vsamples,
			mix    => mix);	

	i2s: i2s_tx
	generic map(WIDTH => AUDIO_BITS)
	port map (
		clk => CLOCK_50,
		bclk => AUD_BCLK,
		lrck => AUD_DACLRCK,
		dat_l => crush_out,
		dat_r => crush_out,
		frame_strobe => strobe,
		sdata => AUD_DACDAT);
		
	lcddriver: lcd_driver
	port map(
		clk      => CLOCK_50,
        gate     => gates,
        keys     => v_keys,
        octs     => v_octs,
        lcd_data => LCD_DATA,
        lcd_rs   => LCD_RS,
        lcd_rw   => LCD_RW,
        lcd_en   => LCD_EN,
        lcd_on   => LCD_ON,
        lcd_blon => LCD_BLON);
			
	btn_dist: fx_toggle
		port map(
			clk => CLOCK_50,
			btn_n => KEY(1),
			state => dist_on);
			
	btn_crush: fx_toggle
		port map(
			clk => CLOCK_50,
			btn_n => KEY(2),
			state => crush_on);
	
	dist: distortion
		generic map (DRIVE_SHIFT => DIST_DRIVE_SHIFT, OUT_SHIFT => DIST_OUT_SHIFT)
		port map (
			clk    => CLOCK_50,
			enable => dist_on,
			x_in   => mix,
			y_out  => dist_out);
			
	crush : bitcrusher
		generic map (KEEP_BITS => CRUSH_BITS, DIV => CRUSH_DIV)
		port map (
			clk    => CLOCK_50,
			strobe => strobe,
			enable => crush_on,
			x_in   => dist_out,
			y_out  => crush_out);


	LEDG(0) <= cfg_ok;
	LEDG(N_VOICES downto 1) <= actives;
	LEDR(0) <= dist_on;
	LEDR(1) <= crush_on;
	
end architecture;
