-- Synth.vhd  (top-level)
-- DE2-115 / EP4CE115 / WM8731
library ieee;
use ieee.std_logic_1164.all;

entity Synth is
	port (
		CLOCK_50    : in    std_logic;
		KEY         : in    std_logic_vector(2 downto 0);
		SW          : in    std_logic_vector(17 downto 0);
		LEDG        : out   std_logic_vector(8 downto 0);
		LEDR			: out   std_logic_vector(1 downto 0);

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

architecture behavioural of Synth is
	component datapath is
	port (
		CLOCK_50    : in    std_logic;
		KEY         : in    std_logic_vector(2 downto 0);
		SW          : in    std_logic_vector(17 downto 0);
		LEDG        : out   std_logic_vector(8 downto 0);
		LEDR			: out   std_logic_vector(1 downto 0);
		I2C_SCLK    : out   std_logic;
		I2C_SDAT    : inout std_logic;
		AUD_XCK     : out   std_logic;
		AUD_BCLK    : in    std_logic;
		AUD_DACLRCK : in    std_logic;
		AUD_DACDAT  : out   std_logic;
		LCD_DATA    : out std_logic_vector(7 downto 0);
		LCD_RS      : out std_logic;
		LCD_RW      : out std_logic;
		LCD_EN      : out std_logic;
		LCD_ON      : out std_logic;
		LCD_BLON    : out std_logic);
	end component;
begin
	data: datapath
		port map(CLOCK_50, KEY, SW, LEDG, LEDR, I2C_SCLK, I2C_SDAT, AUD_XCK, AUD_BCLK, AUD_DACLRCK, AUD_DACDAT, LCD_DATA, LCD_RS, LCD_RW, LCD_EN, LCD_ON, LCD_BLON);
	
end architecture;
