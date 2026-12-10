-- Testbench for debounce implementations
-- SPDX-FileCopyrightText: 2026 Dr. John A.R. Williams <j.a.r.williams@jarw.org.uk>
-- SPDX-License-Identifier: GPL-3.0-or-later
--
-- The testbench makes its own clk_en sample pulses, one clock cycle long
-- every strobe_divider clock cycles. The debounced output should change
-- only when three consecutive samples of the button agree, and down_event
-- should be high for one clock cycle each time debounced goes from 0 to 1.

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity debounce_testbench is
end debounce_testbench;

architecture testbench of debounce_testbench is
  constant CLK_PERIOD: time := 10 ns;
  constant STROBE_DIVIDER: integer := 10;
  constant STROBE_T: time := CLK_PERIOD*STROBE_DIVIDER; -- time between samples
  constant MAX_REPORTED: integer := 10; -- failures reported in full

  component debounce is
  port (
    clk: in std_logic; -- system clock
    clk_en: in std_logic; -- low frequency sampling clock enable (e.g. 1kHz)
    button: in std_logic; -- input from button
    debounced,down_event: out std_logic:='0' -- debounced output event signals
    );
  end component;

  signal finished: boolean := false;
  signal clk, sample_clk, sw: std_logic := '0';
  signal down, debounced: std_logic := '0';
  signal down_count: integer := 0;      -- down_event pulses seen
  signal monitor_failures: integer := 0; -- failures found by the monitor

begin
  db: debounce
    port map (
      clk => clk,
      clk_en => sample_clk,
      button => sw,
      debounced => debounced,
      down_event => down
      );

  clock: process -- generate clock until finished
  begin
    clk <= '0';
    wait for CLK_PERIOD/2;
    clk <= '1';
    wait for CLK_PERIOD/2;
    if finished then wait; end if;
  end process clock;

  -- one sample pulse, one clock cycle long, every strobe_divider cycles
  strobe: process
  begin
    while not finished loop
      for i in 1 to STROBE_DIVIDER-1 loop
        wait until rising_edge(clk);
      end loop;
      wait until falling_edge(clk);
      sample_clk <= '1';
      wait until falling_edge(clk);
      sample_clk <= '0';
    end loop;
    wait;
  end process strobe;

  -- watch down_event all the time: each pulse must be one clock cycle
  -- long and come as debounced goes from 0 to 1
  monitor: process
    variable width: integer := 0;
    variable failures: integer := 0;
  begin
    wait until rising_edge(clk);
    wait for CLK_PERIOD/4;
    if down = '1' then
      width := width+1;
      if width = 1 then
        down_count <= down_count+1;
        if debounced /= '1' or debounced'last_event > 2*CLK_PERIOD then
          failures := failures+1;
          if failures <= MAX_REPORTED then
            report "down_event went high at " & integer'image(now/1 ns) & " ns but debounced did not change from 0 to 1"
              & " in the same or previous clock cycle" severity error;
          end if;
        end if;
      elsif width = 2 then
        failures := failures+1;
        if failures <= MAX_REPORTED then
          report "down_event stayed high for more than one clock cycle at " & integer'image(now/1 ns) & " ns"
            & ": it should be a single clock cycle pulse" severity error;
        end if;
      end if;
    elsif down /= '0' then
      failures := failures+1;
      if failures <= MAX_REPORTED then
        report "down_event is " & std_logic'image(down) & ": it should be 0 or 1" severity error;
      end if;
    else
      width := 0;
    end if;
    monitor_failures <= failures;
    if finished then wait; end if;
  end process monitor;

  stim: process
    variable checks, failures: integer := 0;
    variable events: integer;

    procedure fail(msg: string) is
    begin
      failures := failures+1;
      if failures <= MAX_REPORTED then
        report msg severity error;
      end if;
    end procedure;

    procedure expect(level: std_logic; what: string) is
    begin
      checks := checks+1;
      if debounced /= level then
        fail(what & ": debounced = " & std_logic'image(debounced) & ", expected " & std_logic'image(level));
      end if;
    end procedure;

    -- wait until just after the next n samples (half a clock cycle after
    -- the sample pulse ends), so that changes to sw fall between samples
    procedure samples(n: natural) is
    begin
      for i in 1 to n loop
        wait until falling_edge(sample_clk);
      end loop;
      wait for 2*CLK_PERIOD;
    end procedure;

    -- bounce: toggle sw quickly a few times between two samples
    procedure bounce is
    begin
      for i in 1 to 3 loop
        sw <= not sw; wait for CLK_PERIOD;
        sw <= not sw; wait for CLK_PERIOD;
      end loop;
    end procedure;

    -- set sw to a new level and hold it: debounced must not change after
    -- only two samples of the new level, but must once three agree (allowing
    -- one more sample for a design that compares the samples at the next one)
    procedure settle(level: std_logic; what: string) is
      variable old: std_logic;
    begin
      old := debounced;
      sw <= level;
      samples(2);
      expect(old, what & ", after only 2 samples of the new level");
      samples(2);
      expect(level, what & ", after 4 samples of the new level");
    end procedure;

  begin
    sw <= '0';
    samples(4);
    expect('0', "button not pressed");

    -- short glitches between samples are never seen
    sw <= '1'; wait for CLK_PERIOD; sw <= '0';
    samples(4);
    expect('0', "after a glitch between samples");

    -- a pulse covering one sample, then two samples, is a bounce, not a press
    sw <= '1'; samples(1); sw <= '0';
    samples(4);
    expect('0', "after a pulse lasting one sample");
    sw <= '1'; samples(2); sw <= '0';
    samples(4);
    expect('0', "after a pulse lasting two samples");

    -- a bouncy press, held down
    bounce;
    settle('1', "button pressed");
    samples(6);
    expect('1', "button held down");

    -- a release glitch lasting two samples is ignored
    sw <= '0'; samples(2); sw <= '1';
    samples(4);
    expect('1', "button held, after a release glitch lasting two samples");

    -- a bouncy release
    bounce;
    settle('0', "button released");
    samples(4);

    -- a second press and release
    settle('1', "second press");
    samples(4);
    settle('0', "second release");
    samples(4);

    -- exactly one down_event for each press, none for the releases
    events := down_count;
    checks := checks+1;
    if events /= 2 then
      fail("down_event pulsed " & integer'image(events) & " times for 2 presses: expected 2 (one per press,"
           & " none on release)");
    end if;

    finished <= true;
    wait for 2*CLK_PERIOD;
    failures := failures + monitor_failures;
    if failures = 0 then
      report "debounce_testbench PASSED: all " & integer'image(checks) & " checks passed";
    else
      report "debounce_testbench FAILED: " & integer'image(failures) & " check(s) failed (the first "
             & integer'image(MAX_REPORTED) & " of each kind are shown above)" severity error;
    end if;
    wait;
  end process stim;

end testbench;
