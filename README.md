# Polyphonic Synthesizer in VHDL (DE2-115)

An 8-voice polyphonic synthesizer written in VHDL for the Terasic **DE2-115** board (Cyclone IV E **EP4CE115**).
Notes are played with the board's switches, the audio is sent to the on-board Wolfson **WM8731** codec over I2S,
and the 16x2 LCD shows which notes are playing.

## Features

- **8 simultaneous voices**, with automatic voice allocation (a finished or releasing voice is reused when a new note arrives)
- **13 keys per octave** (C to C') over **4 octaves** (C3 to C7), played with the switches
- **5 waveforms** stored in look-up tables: sine, square, sawtooth up, sawtooth down and triangle
- **ADSR envelope** on every voice
- **24-bit audio** at about 48 kHz
- **2 effects**, each toggled by a push button: **distortion** (soft-knee overdrive) and **bitcrusher** (bit-depth and sample-rate reduction)
- **LCD display** with the notes currently held, including the octave (for example `A4`, `C#5`)
- Fully synchronous design: a single 50 MHz clock and one per-sample strobe

## Signal path

```
switches -> synchronizer -> voice_alloc -> 8 x tone_gen (NCO + LUT + ADSR) -> mixer
                                                                               |
                          WM8731 codec <- i2s_tx <- bitcrusher <- distortion <-+
```

- **PLL**: 50 MHz x 43/175 = 12.2857 MHz, used as the codec master clock (`AUD_XCK`). The codec runs in normal mode (256 x fs), giving a sample rate of about 47.99 kHz.
- **Codec**: configured once at start-up over I2C (`i2c_config`). It is the I2S master: it generates BCLK and LRCK, and the FPGA follows them.
- **Voices**: each `tone_gen` has a 32-bit phase accumulator (NCO) that reads a 256-point waveform table, then scales the sample with the ADSR gain.
- **Mixer**: sums the 8 voices in 27 bits, scales and saturates the result back to 24 bits.

## Controls

| Input | Function |
|---|---|
| `SW17` ... `SW5` | 13 keys: C, C#, D, D#, E, F, F#, G, G#, A, A#, B, C' |
| `SW4`, `SW3` | Octave: `00` = C3..C4, `01` = C4..C5, `10` = C5..C6, `11` = C6..C7 |
| `SW2` ... `SW0` | Waveform: `000` sine, `001` square, `010` saw up, `011` saw down, `100` triangle |
| `KEY` buttons | Toggle the effects and reset the codec (see `datapath.vhd` for the exact mapping) |

Octave `01` plus key A gives A4 (440 Hz). Audio comes out of the green **line out** jack.

## Project structure

```
pkg/      note_pkg, wave_pkg, poly_pkg, cfg_pkg, lcd_pkg
audio/    adsr, tone_gen, voice_alloc, mixer, i2s_tx, i2c_config, audio_pll
effects/  distortion, bitcrusher
lcd/      lcd_driver
top/      datapath, Synth
```

`Synth` is the top-level entity; it only connects the board pins to `datapath`.

## Configuration

Most tunable values live in `cfg_pkg.vhd`: ADSR times and sustain level, mixer scaling, distortion gain,
and bitcrusher bit depth and sample-rate divider. The audio width (`AUDIO_BITS`) is set in `wave_pkg.vhd`.

## Building

1. Open the project in **Quartus II 13.0sp1** and set `Synth` as the top-level entity.
2. Make sure all `.vhd` files are in the project (the packages must be analysed before the files that use them).
3. Check the pin assignments in the `.qsf` against the DE2-115 user manual.
4. Compile, then program the `.sof` file through the USB-Blaster (JTAG mode).
5. Plug headphones or a speaker into the green jack and flip some switches.

## Known limitations

- There is one switch per note, so the same note cannot be played in two octaves at the same time.
- The waveform tables have 256 points and no interpolation, so bright waveforms (square, saw) alias on high notes.
- The envelope is linear in amplitude, so a long release sounds as if it holds and then drops quickly.

## Ideas for the future

- PS/2 keyboard input
- More effects (chorus, flanger, phaser, reverb)
- Larger or interpolated wavetables
- Exponential envelope curves
