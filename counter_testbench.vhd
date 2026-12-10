-- Testbench to test counter implementations
-- SPDX-FileCopyrightText: 2026 Dr. John A.R. Williams <j.a.r.williams@jarw.org.uk>
-- SPDX-License-Identifier: GPL-3.0-or-later
--
-- Two cascaded counters: uut0 (count0) counts 0 to 9, and uut1 (count1)
-- counts 5 to 6, moving on each time counter 0 wraps round from 9 to 0. After
-- every clock edge the testbench checks both counts and both tc outputs.

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity counter_testbench is
end counter_testbench;

architecture sim of counter_testbench is

  component counter is
  generic (
    nbits: integer:=4; -- num bits for counter
    start: integer:=0; -- where count starts from
    finish: integer:=9 -- where count ends
    );
  port (
    clk: in  STD_LOGIC;
    ce: in std_logic;
    reset: in std_logic;
    count: out unsigned(nbits-1 downto 0);
    tc: out std_logic
    );
  end component;

  constant CLK_PERIOD   : time := 100 ns;
  constant MAX_REPORTED : integer := 10; -- failures reported in full

  signal clk,reset: std_logic :='0';
  signal ce0: std_logic := '1';          -- count enable for counter 0
  signal ce1: std_logic;                 -- count enable for counter 1
  signal tc0, tc1: std_logic;
  signal finished: boolean:=false;
  signal count0,count1: unsigned(3 downto 0);

begin
  uut0: counter
    generic map (start=>0, finish=>9, nbits=>4)
    port map (clk=>clk, ce=>ce0, reset=>reset, tc=>tc0, count=>count0);

  -- counter 1 moves on when counter 0 is enabled and at its terminal count
  ce1 <= tc0 and ce0;
  uut1: counter
    generic map (start=>5, finish=>6, nbits=>4)
    port map (clk=>clk, ce=>ce1, reset=>reset, tc=>tc1, count=>count1);

  clock: process -- generate clock until finished is set to true
  begin
      clk <= '1';
      wait for CLK_PERIOD/2 ;
      clk <= '0' ;
      wait for CLK_PERIOD/2;
      if finished then wait;
      end if;
  end process clock;

  stim_proc: process
    variable checks, failures: integer := 0;
    variable expect0: integer := 0; -- the counts the counters should show
    variable expect1: integer := 5;

    procedure fail(msg: string) is
    begin
      failures := failures+1;
      if failures <= MAX_REPORTED then
        report msg severity error;
      end if;
    end procedure;

    -- check both counters against the expected counts
    procedure check(what: string) is
      variable want_tc0, want_tc1: std_logic;
    begin
      checks := checks+1;
      if count0 /= expect0 or count1 /= expect1 then
        fail(what & ": count1 = " & integer'image(to_integer(count1)) & ", count0 = "
             & integer'image(to_integer(count0)) & ", expected " & integer'image(expect1) & " and "
             & integer'image(expect0));
      end if;
      if expect0 = 9 then want_tc0 := '1'; else want_tc0 := '0'; end if;
      if expect1 = 6 then want_tc1 := '1'; else want_tc1 := '0'; end if;
      checks := checks+1;
      if tc0 /= want_tc0 or tc1 /= want_tc1 then
        fail(what & ": tc1 = " & std_logic'image(tc1) & ", tc0 = " & std_logic'image(tc0)
             & " with count1 = " & integer'image(to_integer(count1)) & ", count0 = "
             & integer'image(to_integer(count0)) & ": tc should be '1' only at the finish count (6 and 9)");
      end if;
    end procedure;

    -- one clock edge, then check in the middle of the next clock cycle
    procedure step(what: string) is
    begin
      wait until rising_edge(clk);
      if ce0 = '1' then -- work out what the counts should now be
        if expect0 = 9 then
          expect0 := 0;
          if expect1 = 6 then expect1 := 5; else expect1 := expect1+1; end if;
        else
          expect0 := expect0+1;
        end if;
      end if;
      wait for CLK_PERIOD/2;
      check(what);
    end procedure;

  begin
    -- start with a reset
    wait for CLK_PERIOD/4;
    reset<='1';
    wait until rising_edge(clk);
    wait for CLK_PERIOD/4;
    reset<='0';
    check("after reset");

    -- count through both counters' whole cycles and back to the start
    for i in 1 to 20 loop
      step("counting, clock edge " & integer'image(i));
    end loop;

    -- clock enable low: the counts should hold
    for i in 1 to 7 loop
      step("counting");
    end loop;
    ce0 <= '0';
    for i in 1 to 3 loop
      step("with ce = '0' (the count should hold)");
    end loop;
    ce0 <= '1';
    for i in 1 to 4 loop
      step("counting again after ce = '1'");
    end loop;

    -- an asynchronous reset acts at once, without waiting for a clock edge
    wait until falling_edge(clk);
    reset <= '1';
    wait for CLK_PERIOD/10;
    expect0 := 0; expect1 := 5;
    check("reset between clock edges (an asynchronous reset should act straight away)");
    wait until rising_edge(clk);
    wait for CLK_PERIOD/4;
    check("with reset held over a clock edge");
    reset <= '0';
    step("counting after reset");

    if failures = 0 then
      report "counter_testbench PASSED: all " & integer'image(checks) & " checks passed";
    else
      report "counter_testbench FAILED: " & integer'image(failures) & " of " & integer'image(checks)
             & " checks failed (the first " & integer'image(MAX_REPORTED) & " are shown above)" severity error;
    end if;
    finished<=true;
    wait;
  end process stim_proc;
end sim;
