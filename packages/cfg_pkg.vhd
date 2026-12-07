-- Todos os parâmetros do synth em um lugar. Resolve falta de potenciômetros. Recompile para alterações
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package cfg_pkg is
	-- Envelope (ADSR)
	constant ATTACK_MS   : integer := 50;     -- subida: de 0 ao maximo (ms)
	constant DECAY_MS    : integer := 400;    -- queda de 100 % a 0 % (so ate o sustain, proporcional) (ms)
	constant SUSTAIN_PCT : integer := 50;     -- nivel mantido com a tecla pressionada (0..100 %)
	constant RELEASE_MS  : integer := 1500;   -- queda de 100 % a 0 % apos soltar (ms)

	-- Mixer
	constant MIX_SHIFT : integer := 2; -- Divide a soma das vozes por 2^MIX_SHIFT (0..3)
	--   3 = nunca satura | 2 = padrao | 1 = mais alto, satura com facilidade
	 
	-- Distorção
	constant DIST_DRIVE_SHIFT : integer := 3;  -- ganho = 2^3 = 8x     (0..6)
	constant DIST_OUT_SHIFT   : integer := 1;  -- saida / 2            (0..2)

	-- Bitcrusher
	constant CRUSH_BITS : integer := 6;        -- bits de resolucao mantidos (1..24)
	constant CRUSH_DIV  : integer := 4;        -- taxa efetiva = 48 kHz / 4 = 12 kHz (1..16)

	constant SAMPLE_RATE_HZ : integer := 48000;

	-- incremento por amostra de um contador de 24 bits que percorre a escala
	-- cheia em 'ms' milissegundos:   inc = 2^24 / (ms * fs / 1000)
	function ms_to_inc(ms : integer) return unsigned;

	-- nivel de 24 bits correspondente a pct % da escala cheia
	function pct_to_level(pct : integer) return unsigned;
end package;

library ieee;
use ieee.numeric_std.all;
use ieee.math_real.all;

package body cfg_pkg is
	function ms_to_inc(ms : integer) return unsigned is
		variable samples : real;
	begin
		samples := real(ms) * real(SAMPLE_RATE_HZ) / 1000.0;     -- amostras em 'ms' milissegundos
		return to_unsigned(integer(round(16777216.0 / samples)), 24);
	end function;

	function pct_to_level(pct : integer) return unsigned is
	begin
		return to_unsigned((pct * (2 ** 24 - 1)) / 100, 24);
	end function;
end package body;