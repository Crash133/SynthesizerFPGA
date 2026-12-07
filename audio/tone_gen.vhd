library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.wave_pkg.all;
use work.cfg_pkg.all;

entity tone_gen is
	port (
		clk      : in  std_logic;
		strobe   : in  std_logic;
		phase_inc: in unsigned(31 downto 0);
		gate     : in  std_logic;
		wave_sel : in  std_logic_vector(2 downto 0);
		active   : out std_logic;
		sample   : out std_logic_vector(AUDIO_BITS - 1 downto 0));
end entity;

architecture behavioural of tone_gen is
	constant ATK_INC : unsigned(23 downto 0) := ms_to_inc(ATTACK_MS);
	constant DEC_INC : unsigned(23 downto 0) := ms_to_inc(DECAY_MS);
	constant SUS_LVL : unsigned(23 downto 0) := pct_to_level(SUSTAIN_PCT);
	constant REL_INC : unsigned(23 downto 0) := ms_to_inc(RELEASE_MS);

	signal phase : unsigned(31 downto 0) := (others => '0');
	signal raw   : sample_t := (others => '0');
	signal gain  : unsigned(14 downto 0);
	signal prod  : signed(AUDIO_BITS + 15 downto 0);
	signal out_s : sample_t := (others => '0');
	
	component adsr is
		port (
			clk     : in  std_logic;
			strobe  : in  std_logic;						-- 1 pulso por amostra
			gate    : in  std_logic;						-- '1' = nota ligada (ja sincronizado em clk)
			atk_inc : in  unsigned(23 downto 0);
			dec_inc : in  unsigned(23 downto 0);
			sus_lvl : in  unsigned(23 downto 0);
			rel_inc : in  unsigned(23 downto 0);
			gain    : out unsigned(14 downto 0);
			active  : out std_logic);						-- '0' somente quando o envelope esta em IDLE
	end component;

begin
	process(clk)
		variable idx : integer range 0 to 255;
	begin
		if rising_edge(clk) then
			if strobe = '1' then
				idx := to_integer(phase(31 downto 24));
				phase <= phase + PHASE_INC;
				raw <= wave_sample(wave_sel, idx);
			end if;
		end if;
	end process;

   env: adsr
	port map (
		clk     => clk,
		strobe  => strobe,
		gate    => gate,
		atk_inc => ATK_INC,
		dec_inc => DEC_INC,
		sus_lvl => SUS_LVL,
		rel_inc => REL_INC,
		gain    => gain,
		active  => active);

	prod <= raw * signed(resize(gain, 16));

	process(clk)
	begin
		if rising_edge(clk) then
			out_s <= prod(AUDIO_BITS + 14 downto 15);
		end if;
	end process;

	sample <= std_logic_vector(out_s);
end architecture;
