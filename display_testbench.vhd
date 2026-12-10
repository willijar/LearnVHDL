-- Testbench for 7 segment display driver implementations
-- SPDX-FileCopyrightText: 2026 Dr. John A.R. Williams <j.a.r.williams@jarw.org.uk>
-- SPDX-License-Identifier: GPL-3.0-or-later

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity display_testbench is
end display_testbench;

architecture behavior of display_testbench is

  constant CLK_PERIOD   : time := 100 ns;
  constant STEPS        : integer := 40; -- clock cycles to test
  constant MAX_REPORTED : integer := 10; -- failures reported in full

  signal clk: STD_LOGIC; -- signals
  signal clk_en: STD_LOGIC := '0';
  signal bcd: STD_LOGIC_VECTOR(15 downto 0);
  signal dp_on: STD_LOGIC_VECTOR(3 downto 0);
  signal segments : STD_LOGIC_VECTOR (6 downto 0);
  signal dp: STD_LOGIC; -- decimal point
  signal anodes: STD_LOGIC_VECTOR (3 downto 0);
  signal finished: boolean:=false;

  -- BCD numbers and decimal point patterns used as test inputs.
  -- Between them they use every decimal digit in every position.
  type bcd_array is array (natural range <>) of std_logic_vector(15 downto 0);
  type dp_array is array (natural range <>) of std_logic_vector(3 downto 0);
  constant BCD_VALUES: bcd_array := (x"3210", x"7654", x"1098", x"5432", x"9876");
  constant DP_VALUES: dp_array := ("0001", "0010", "0100", "1000", "1010");

  -- Function returns a string representation of a std_logic_vector
  -- for display. This is not provided in the standard IEEE libraries.
  function to_string (a : STD_LOGIC_VECTOR) return string is
    variable b    : string (1 to a'length) := (others => NUL);
    variable stri : integer                := 1;
  begin
    for i in a'range loop
      b(stri) := std_logic'image(a((i)))(2);
      stri    := stri+1;
    end loop;
    return b;
  end function;

  function fsegments(digit: std_logic_vector(3 downto 0))
    return std_logic_vector is
    variable seg: std_logic_vector(6 downto 0);
    begin
     case digit is
       -- Cathodes   GFEDCBA
       when "0000" => seg := "1000000";
       when "0001" => seg := "1111001";
       when "0010" => seg := "0100100";
       when "0011" => seg := "0110000";
       when "0100" => seg := "0011001";
       when "0101" => seg := "0010010";
       when "0110" => seg := "0000010";
       when "0111" => seg := "1111000";
       when "1000" => seg := "0000000";
       when "1001" => seg := "0010000";
       when others => seg := "1111111"; -- all off if >9
     end case;
    return seg;
  end function;

  -- Returns the position (0 to 3) of the one anode that is low, or -1 if
  -- the anodes do not select exactly one digit.
  function selected(a: std_logic_vector(3 downto 0)) return integer is
    variable position: integer := -1;
  begin
    for i in 0 to 3 loop
      if a(i) = '0' then
        if position /= -1 then
          return -1; -- more than one anode low
        end if;
        position := i;
      elsif a(i) /= '1' then
        return -1; -- not a valid logic level
      end if;
    end loop;
    return position;
  end function;

  component display is
    port (
      clk: in std_logic;
      clk_en: in  STD_LOGIC; -- display clock should be <=1kHz
      bcd: in STD_LOGIC_VECTOR(15 downto 0);
      dp_on: in STD_LOGIC_VECTOR(3 downto 0) ; --dp on
      segments : out STD_LOGIC_VECTOR (6 downto 0);
      dp: out STD_LOGIC; -- decimal point
      anodes   : out STD_LOGIC_VECTOR (3 downto 0 )
      );
  end component;

begin

  uut: display
    port map(
      clk => clk,
      clk_en => clk_en,
      bcd => bcd,
      dp_on => dp_on,
      segments => segments,
      dp => dp,
      anodes => anodes
      );

  clock: process -- generate clock until test_end is set to 1
  begin
    clk <= '1';
    wait for CLK_PERIOD/2 ;
    clk <= '0' ;
    wait for CLK_PERIOD/2;
    if finished then wait;
    end if;
  end process clock;

  -- Inputs change just after each falling clock edge and the outputs are
  -- checked before the next rising edge. clk_en is high on every other
  -- clock cycle, so the testbench also checks that the anodes only move
  -- on when clk_en is high.
  stim_proc: process
    variable checks, failures: integer := 0;
    variable prev_anodes: std_logic_vector(3 downto 0);
    variable prev_en: std_logic;
    variable visited: std_logic_vector(3 downto 0) := "0000"; -- digits shown
    variable enables: integer := 0; -- enabled clock edges so far

    procedure fail(msg: string) is
    begin
      failures := failures+1;
      if failures <= MAX_REPORTED then
        report msg severity error;
      end if;
    end procedure;

    -- check the outputs for the current anodes, bcd and dp_on
    procedure check_outputs(note: string) is
      variable position: integer;
      variable digit: std_logic_vector(3 downto 0);
    begin
      checks := checks+1;
      position := selected(anodes);
      if position = -1 then
        fail("anodes = " & to_string(anodes) & note
             & ": exactly one anode should be low (0) to select one digit");
        return;
      end if;
      visited(position) := '1';
      digit := bcd(4*position+3 downto 4*position);
      if segments /= fsegments(digit) then
        fail("digit " & integer'image(position) & " (anodes = " & to_string(anodes) & ") shows segments "
             & to_string(segments) & " for BCD digit " & to_string(digit) & note
             & ": expected " & to_string(fsegments(digit)) & " (GFEDCBA, active low)");
      end if;
      if dp /= not dp_on(position) then
        fail("dp = " & std_logic'image(dp) & " for digit " & integer'image(position)
             & " with dp_on = " & to_string(dp_on) & note
             & ": expected " & std_logic'image(not dp_on(position)) & " (the decimal point is active low)");
      end if;
    end procedure;

  begin
    for step in 0 to STEPS-1 loop
      wait until falling_edge(clk);
      if step mod 2 = 0 then clk_en <= '1'; else clk_en <= '0'; end if;
      bcd <= BCD_VALUES(step mod BCD_VALUES'length);
      dp_on <= DP_VALUES(step mod DP_VALUES'length);
      wait for CLK_PERIOD/4;

      -- did the anodes move on at the last rising edge only if clk_en was high?
      if step > 0 and selected(prev_anodes) /= -1 then
        checks := checks+1;
        if prev_en = '1' and anodes = prev_anodes then
          fail("anodes stayed at " & to_string(anodes)
               & " on a clock edge with clk_en = '1': the display should move on to the next digit");
        elsif prev_en = '0' and anodes /= prev_anodes then
          fail("anodes changed from " & to_string(prev_anodes) & " to " & to_string(anodes)
               & " on a clock edge with clk_en = '0': they should only change when clk_en = '1'");
        end if;
      end if;
      if step > 0 and prev_en = '1' then
        enables := enables+1;
        if enables mod 4 = 0 then -- every digit should have been shown
          checks := checks+1;
          if visited /= "1111" then
            fail("in 4 enabled clock cycles the display only showed digits " & to_string(visited)
                 & " (1 = shown): each enabled clock cycle should select the next of the 4 digits");
          end if;
          visited := "0000";
        end if;
      end if;

      check_outputs("");

      -- change bcd and dp_on between clock edges: the outputs must follow
      -- straight away, without waiting for the next clock edge
      bcd <= BCD_VALUES((step+2) mod BCD_VALUES'length);
      dp_on <= DP_VALUES((step+3) mod DP_VALUES'length);
      wait for CLK_PERIOD/8;
      check_outputs(" (just after bcd and dp_on changed, between clock edges)");

      prev_anodes := anodes;
      prev_en := clk_en;
    end loop;

    if failures = 0 then
      report "display_testbench PASSED: all " & integer'image(checks) & " checks passed";
    else
      report "display_testbench FAILED: " & integer'image(failures) & " of " & integer'image(checks)
             & " checks failed (the first " & integer'image(MAX_REPORTED) & " are shown above)" severity error;
    end if;
    finished<=true;
    wait;
  end process stim_proc;
end behavior;
