library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity adsr is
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
end entity;

architecture behavioural of adsr is
	type state_t is (S_IDLE, S_ATTACK, S_DECAY, S_SUSTAIN, S_RELEASE);
	type op_t    is (OP_HOLD, OP_ATK, OP_DEC, OP_REL);

	constant MAXL : unsigned(23 downto 0) := (others => '1');

	signal state : state_t := S_IDLE;
	signal op    : op_t    := OP_HOLD;

	signal level    : unsigned(23 downto 0) := (others => '0');
	signal atk_done : std_logic;
	signal dec_done : std_logic;
	signal rel_done : std_logic;

	
begin
	atk_done <= '1' when (('0' & level) + atk_inc) >= ('0' & MAXL) else '0';
	dec_done <= '1' when ('0' & level) <= (('0' & sus_lvl) + dec_inc) else '0';
	rel_done <= '1' when level <= rel_inc else '0';
	p_control : process(clk)
   
	begin
	if rising_edge(clk) then
		if strobe = '1' then
			case state is
				when S_IDLE =>
					if gate = '1' then
						state <= S_ATTACK;
					end if;

				when S_ATTACK =>
					if gate = '0' then
						state <= S_RELEASE;
					elsif atk_done = '1' then
						state <= S_DECAY;
					end if;

				when S_DECAY =>
					if gate = '0' then
						state <= S_RELEASE;
					elsif dec_done = '1' then
						state <= S_SUSTAIN;
					end if;

				when S_SUSTAIN =>
					if gate = '0' then
						state <= S_RELEASE;
					end if;
					
				when S_RELEASE =>
					if gate = '1' then
						state <= S_ATTACK;
					elsif rel_done = '1' then
						state <= S_IDLE;
					end if;
				end case;
			end if;
		end if;
	end process;
	
	op <= OP_ATK when state = S_ATTACK  else
			OP_DEC when state = S_DECAY   else
			OP_REL when state = S_RELEASE else
			OP_HOLD;
			
	p_datapath : process(clk)
	begin
		if rising_edge(clk) then
			if strobe = '1' then
				case op is
					when OP_ATK =>
						if atk_done = '1' then
							level <= MAXL;
						else
							level <= level + atk_inc;
						end if;
						
					when OP_DEC =>
						if dec_done = '1' then
							level <= sus_lvl;
						else
							level <= level - dec_inc;
						end if;
						
					when OP_REL =>
						if rel_done = '1' then
							level <= (others => '0');
						else
							level <= level - rel_inc;
						end if;
						
					when OP_HOLD =>
						null;
				end case;
			end if;
		end if;
	end process;
	
	gain   <= level(23 downto 9);
	active <= '0' when state = S_IDLE else '1';

end architecture;