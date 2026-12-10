-- Testbench for the top-level stopwatch
-- SPDX-FileCopyrightText: 2026 Dr. John A.R. Williams <j.a.r.williams@jarw.org.uk>
-- SPDX-License-Identifier: GPL-3.0-or-later
--
-- Presses the buttons as a user would and reads the number shown on the
-- seven-segment display. To keep the simulation short the stopwatch's
-- clock divisors are set much smaller than on the board, so one hundredth
-- of a second of stopwatch time takes n_100hz = 100 clock cycles.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity stopwatch_testbench is
end stopwatch_testbench;

architecture behaviour of stopwatch_testbench is

  constant CLK_PERIOD   : time := 10 ns;   -- 100 MHz, as on the board
  constant N_1KHZ       : integer := 10;   -- instead of 100000
  constant N_100HZ      : integer := 100;  -- instead of 1000000
  constant HUNDREDTH    : time := N_100HZ*CLK_PERIOD; -- one stopwatch count
  constant SAMPLE       : time := N_1KHZ*CLK_PERIOD;  -- one button sample
  constant MAX_REPORTED : integer := 10;   -- failures reported in full

  constant BTN_START_STOP: integer := 0; -- button numbers
  constant BTN_LAP: integer := 1;
  constant BTN_RESET: integer := 2;

  component stopwatch is
    generic (
      n_1khz  : integer := 100000;   -- clk divisor for the 1 kHz button and display enable
      n_100hz : integer := 1000000   -- clk divisor for the 100 Hz timer enable
      );
    port (
      clk : in  std_logic;                     -- 100 MHz system clock
      btn : in  std_logic_vector(2 downto 0);  -- buttons: 0 start/stop, 1 lap, 2 reset
      dp  : out std_logic;                     -- decimal points
      seg : out std_logic_vector(6 downto 0);  -- display segments
      an  : out std_logic_vector(3 downto 0)   -- display anodes
      );
  end component;

  signal clk: std_logic := '0';
  signal btn: std_logic_vector(2 downto 0) := "000";
  signal dp: std_logic;
  signal seg: std_logic_vector(6 downto 0);
  signal an: std_logic_vector(3 downto 0);
  signal finished: boolean := false;

  -- the decimal digit shown by a segment pattern (GFEDCBA, active low),
  -- or -1 if it is not a digit
  function digit_of(s: std_logic_vector(6 downto 0)) return integer is
  begin
    case s is
      when "1000000" => return 0;
      when "1111001" => return 1;
      when "0100100" => return 2;
      when "0110000" => return 3;
      when "0011001" => return 4;
      when "0010010" => return 5;
      when "0000010" => return 6;
      when "1111000" => return 7;
      when "0000000" => return 8;
      when "0010000" => return 9;
      when others    => return -1;
    end case;
  end function;

  -- the position (0 to 3) of the one anode that is low, or -1
  function selected(a: std_logic_vector(3 downto 0)) return integer is
  begin
    case a is
      when "1110" => return 0;
      when "1101" => return 1;
      when "1011" => return 2;
      when "0111" => return 3;
      when others => return -1;
    end case;
  end function;

  -- shows a count of hundredths as seconds, e.g. 1234 as "12.34"
  function seconds(v: integer) return string is
    variable s: string(1 to 5);
    variable r: integer := v;
  begin
    if v < 0 then
      return "??.??";
    end if;
    for i in 5 downto 1 loop
      if i = 3 then
        s(i) := '.';
      else
        s(i) := character'val(character'pos('0') + r mod 10);
        r := r/10;
      end if;
    end loop;
    return s;
  end function;

begin

  uut: stopwatch
    generic map (
      n_1khz => N_1KHZ,
      n_100hz => N_100HZ
      )
    port map (
      clk => clk,
      btn => btn,
      dp => dp,
      seg => seg,
      an => an
      );

  clock: process -- generate clock until finished
  begin
    while not finished loop
      clk <= '1';
      wait for CLK_PERIOD/2;
      clk <= '0';
      wait for CLK_PERIOD/2;
    end loop;
    wait;
  end process clock;

  stim_proc: process
    variable checks, failures: integer := 0;
    variable shown, frozen, before: integer;
    variable t_start, t_lap: time;

    procedure fail(msg: string) is
    begin
      failures := failures+1;
      if failures <= MAX_REPORTED then
        report msg severity error;
      end if;
    end procedure;

    -- press a button for 6 samples, then release it for 6 samples
    procedure press(b: integer) is
    begin
      btn(b) <= '1';
      wait for 6*SAMPLE;
      btn(b) <= '0';
      wait for 6*SAMPLE;
    end procedure;

    -- read the four digits from the multiplexed display, as a count of
    -- hundredths (-1 if they cannot be read), and check the decimal point
    procedure read_display(value: out integer) is
      variable digits: integer_vector(0 to 3) := (others => -1);
      variable points: std_logic_vector(3 downto 0) := "XXXX";
      variable seen: std_logic_vector(3 downto 0) := "0000";
      variable position: integer;
    begin
      for i in 1 to 8*N_1KHZ loop
        wait until falling_edge(clk);
        position := selected(an);
        if position >= 0 and seen(position) = '0' then
          digits(position) := digit_of(seg);
          points(position) := dp;
          seen(position) := '1';
        end if;
        exit when seen = "1111";
      end loop;
      checks := checks+1;
      if seen /= "1111" then
        fail("the display did not show all four digits in turn (digits shown: " & to_string(seen)
             & ", an = " & to_string(an) & "): check the display and its 1 kHz clock enable");
        value := -1;
        return;
      end if;
      for i in 0 to 3 loop
        if digits(i) < 0 then
          fail("digit " & integer'image(i) & " is not showing a decimal digit");
          value := -1;
          return;
        end if;
      end loop;
      value := digits(3)*1000 + digits(2)*100 + digits(1)*10 + digits(0);
      checks := checks+1;
      if points /= "1011" then
        fail("decimal points (active low, digits 3 to 0) were " & to_string(points)
             & ": expected 1011, so that the display reads like 12.34");
      end if;
    end procedure;

    -- check a displayed count is within one hundredth of what is expected
    procedure expect_about(value: integer; expected: integer; what: string) is
    begin
      checks := checks+1;
      if value < 0 or abs(value - expected) > 1 then
        fail(what & ": the display showed " & seconds(value) & ", expected about " & seconds(expected));
      end if;
    end procedure;

    procedure expect_same(value: integer; expected: integer; what: string) is
    begin
      checks := checks+1;
      if value /= expected then
        fail(what & ": the display showed " & seconds(value) & ", expected " & seconds(expected));
      end if;
    end procedure;

  begin
    wait for 20*SAMPLE;
    read_display(shown);
    expect_same(shown, 0, "at start-up");

    -- run for about half a second, then stop. Each press takes effect after
    -- the same debounce delay, so the count is the time between the presses.
    t_start := now;
    press(BTN_START_STOP);
    wait for 50*HUNDREDTH;
    t_lap := now;
    press(BTN_START_STOP);
    read_display(shown);
    expect_about(shown, (t_lap - t_start)/HUNDREDTH, "start, then stop about half a second later");
    before := shown;

    -- stopped: the display should not change
    wait for 30*HUNDREDTH;
    read_display(shown);
    expect_same(shown, before, "while stopped");

    -- run on, and take a lap time: the display freezes while the timer runs
    t_start := now;
    press(BTN_START_STOP);
    wait for 40*HUNDREDTH;
    t_lap := now;
    press(BTN_LAP);
    read_display(frozen);
    expect_about(frozen, before + (t_lap - t_start)/HUNDREDTH, "lap time");
    wait for 30*HUNDREDTH;
    read_display(shown);
    expect_same(shown, frozen, "30 hundredths after the lap button");

    -- a second lap shows the new time
    t_lap := now;
    press(BTN_LAP);
    read_display(shown);
    expect_about(shown, before + (t_lap - t_start)/HUNDREDTH, "second lap time (timer still running)");

    -- start/stop from a lap time returns to the running time; stop again
    press(BTN_START_STOP);
    wait for 10*HUNDREDTH;
    t_lap := now;
    press(BTN_START_STOP);
    read_display(shown);
    expect_about(shown, before + (t_lap - t_start)/HUNDREDTH,
                 "start/stop from a lap time, then stop again (timer ran on throughout)");

    -- reset
    press(BTN_RESET);
    read_display(shown);
    expect_same(shown, 0, "after reset");

    if failures = 0 then
      report "stopwatch_testbench PASSED: all " & integer'image(checks) & " checks passed";
    else
      report "stopwatch_testbench FAILED: " & integer'image(failures) & " of " & integer'image(checks)
             & " checks failed (the first " & integer'image(MAX_REPORTED) & " are shown above)" severity error;
    end if;
    finished <= true;
    wait;
  end process stim_proc;

end behaviour;
