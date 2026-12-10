-- Testbench for the four-digit BCD counter (fourcounter)
-- SPDX-FileCopyrightText: 2026 Dr. John A.R. Williams <j.a.r.williams@jarw.org.uk>
-- SPDX-License-Identifier: GPL-3.0-or-later
--
-- Holds the buttons down as a user would and watches the LEDs. To keep the
-- simulation short the clock divisors are set much smaller than on the
-- board: the count goes up once every n_2hz = 25 clock cycles while btn is
-- held, and the buttons are sampled every n_1khz = 5 clock cycles.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity fourcounter_testbench is
end fourcounter_testbench;

architecture behaviour of fourcounter_testbench is

  constant CLK_PERIOD   : time := 10 ns;  -- 100 MHz, as on the board
  constant N_2HZ        : integer := 25;  -- instead of 50000000
  constant N_1KHZ       : integer := 5;   -- instead of 100000
  constant TICK         : time := N_2HZ*CLK_PERIOD;  -- one count
  constant SAMPLE       : time := N_1KHZ*CLK_PERIOD; -- one button sample
  constant MAX_REPORTED : integer := 10;  -- failures reported in full

  component fourcounter is
    generic (
      n_2hz  : integer := 50000000; -- clk divisor for the 2 Hz count enable
      n_1khz : integer := 100000    -- clk divisor for the 1 kHz button sampling enable
      );
    port (
      clk: in std_logic; -- system clock
      btn: in std_logic; -- input to enable counting
      reset: in std_logic; -- reset to zero input
      led: out unsigned(15 downto 0) -- output to LEDs
      );
  end component;

  signal clk: std_logic := '0';
  signal btn, reset: std_logic := '0';
  signal led: unsigned(15 downto 0);
  signal finished: boolean := false;
  signal resetting: boolean := false; -- the count may go to 0000 now
  signal steps: integer := 0;         -- counts of +1 seen by the monitor
  signal wraps: integer := 0;         -- wraps from 9999 to 0000 seen
  signal monitor_failures: integer := 0;

  -- the BCD number shown on the LEDs, or -1 if a digit is above 9
  function value(l: unsigned(15 downto 0)) return integer is
    variable v: integer := 0;
    variable d: integer;
  begin
    for i in 3 downto 0 loop
      if is_x(std_logic_vector(l(4*i+3 downto 4*i))) then
        return -1;
      end if;
      d := to_integer(l(4*i+3 downto 4*i));
      if d > 9 then
        return -1;
      end if;
      v := v*10 + d;
    end loop;
    return v;
  end function;

  -- shows the LEDs as four BCD digits, e.g. "0123"
  function show(l: unsigned(15 downto 0)) return string is
  begin
    return to_hstring(l);
  end function;

begin

  uut: fourcounter
    generic map (
      n_2hz => N_2HZ,
      n_1khz => N_1KHZ
      )
    port map (
      clk => clk,
      btn => btn,
      reset => reset,
      led => led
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

  -- watch the LEDs on every clock cycle: each change must be up by one
  -- (with BCD carries, and 9999 back to 0000), or to 0000 on a reset
  monitor: process
    variable before, now_value, failures, step_count, wrap_count: integer := 0;
    variable last: unsigned(15 downto 0) := (others => '0');
    procedure fail(msg: string) is
    begin
      failures := failures+1;
      if failures <= MAX_REPORTED then
        report msg severity error;
      end if;
    end procedure;
  begin
    wait until rising_edge(clk);
    wait for CLK_PERIOD/4;
    if led /= last then
      now_value := value(led);
      before := value(last);
      if now_value < 0 then
        fail("led = " & show(led) & " is not four BCD digits (each digit must be 0 to 9)");
      elsif now_value = before+1 then
        step_count := step_count+1;
      elsif before = 9999 and now_value = 0 then
        step_count := step_count+1;
        wrap_count := wrap_count+1;
      elsif now_value = 0 and resetting then
        null; -- reset
      else
        fail("the count went from " & show(last) & " to " & show(led)
             & ": it should go up by one at a time in BCD (09 to 10, 99 to 100, 9999 to 0000)");
      end if;
      last := led;
    end if;
    steps <= step_count;
    wraps <= wrap_count;
    monitor_failures <= failures;
    if finished then wait; end if;
  end process monitor;

  stim_proc: process
    variable checks, failures: integer := 0;
    variable shown: integer;

    procedure fail(msg: string) is
    begin
      failures := failures+1;
      if failures <= MAX_REPORTED then
        report msg severity error;
      end if;
    end procedure;

    procedure expect(want: integer; what: string) is
    begin
      checks := checks+1;
      if value(led) /= want then
        fail(what & ": led = " & show(led) & ", expected " & integer'image(want));
      end if;
    end procedure;

    -- hold btn down for n counts, then release it
    procedure hold_btn(n: natural) is
    begin
      btn <= '1';
      wait for n*TICK;
      btn <= '0';
      wait for 6*SAMPLE; -- time for the release to be debounced
    end procedure;

    -- press and release the reset button
    procedure press_reset is
    begin
      resetting <= true;
      reset <= '1';
      wait for 6*SAMPLE;
      reset <= '0';
      wait for 6*SAMPLE;
      resetting <= false;
    end procedure;

  begin
    wait for 6*SAMPLE;
    expect(0, "at start-up");

    -- btn not pressed: nothing should count
    wait for 20*TICK;
    expect(0, "btn not pressed for 20 counts");

    -- hold btn for 25 counts
    hold_btn(25);
    shown := value(led);
    checks := checks+1;
    if shown < 23 or shown > 27 then
      fail("after holding btn for 25 counts: led = " & show(led) & ", expected about 25");
    end if;

    -- released: the count should hold
    wait for 20*TICK;
    expect(shown, "20 counts after btn was released (the count should hold)");

    -- hold btn long enough to count through every carry and wrap round
    hold_btn(10000);
    checks := checks+1;
    if wraps /= 1 then
      fail("holding btn for 10000 counts, the count wrapped from 9999 to 0000 " & integer'image(wraps)
           & " times: expected once");
    end if;
    checks := checks+1;
    if abs(value(led) - shown) > 2 then
      fail("after 10000 more counts: led = " & show(led) & ", expected about " & integer'image(shown)
           & " (it should count to 9999 and wrap round)");
    end if;

    -- reset
    press_reset;
    expect(0, "after pressing reset");
    wait for 10*TICK;
    expect(0, "10 counts after reset with btn released");

    -- reset while counting: back to 0000, then counting carries on
    btn <= '1';
    wait for 10*TICK;
    press_reset;
    wait for 10*TICK;
    btn <= '0';
    wait for 6*SAMPLE;
    shown := value(led);
    checks := checks+1;
    if shown < 9 or shown > 13 then
      fail("reset while counting, then 10 more counts: led = " & show(led)
           & ", expected about 11 (counting from 0000 again)");
    end if;

    finished <= true;
    wait for 2*CLK_PERIOD;
    failures := failures + monitor_failures;
    if failures = 0 then
      report "fourcounter_testbench PASSED: all " & integer'image(checks) & " checks passed and the count went up "
             & integer'image(steps) & " times, one at a time";
    else
      report "fourcounter_testbench FAILED: " & integer'image(failures) & " check(s) failed (the first "
             & integer'image(MAX_REPORTED) & " of each kind are shown above)" severity error;
    end if;
    wait;
  end process stim_proc;

end behaviour;
