-- Testbench for clk_prescaler
-- SPDX-FileCopyrightText: 2026 Dr. John A.R. Williams <j.a.r.williams@jarw.org.uk>
-- SPDX-License-Identifier: GPL-3.0-or-later

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity clk_prescaler_testbench is
end clk_prescaler_testbench;

architecture sim of clk_prescaler_testbench is

  component clk_prescaler is
  generic (
    n: integer  --  divide clk by n to generate clk_div
  );
  port (
    clk: in std_logic; -- input (system) clock
    clk_div: out std_logic  -- output clock enable signal at clk/n frequency
    );
  end component;

  constant CLK_PERIOD: time := 100 ns;
  constant N: integer:=10; -- clock divisor
  constant PERIODS: integer:=3; -- number of clk_div periods to check
  -- the test stops after this many clock cycles, even if clk_div never pulses
  constant MAX_CYCLES: integer:=(PERIODS+2)*N;
  signal clk,clk_div: std_logic :='0';
  signal finished: boolean:=false;

begin
  uut: clk_prescaler
    generic map (n => N)
    port map(clk=>clk, clk_div=>clk_div);

  clock_gen: process -- generate clock until finished is set to true
  begin
    while not(finished) loop
      clk <= '1';
      wait for CLK_PERIOD/2 ;
      clk <= '0' ;
      wait for CLK_PERIOD/2;
    end loop;
    wait;
  end process clock_gen;

  -- On every rising clock edge, check that clk_div is a pulse one clock
  -- cycle wide, and that the pulses are exactly n clock cycles apart.
  check_proc: process
    variable cycle: integer:=0;       -- clock cycles since the start
    variable last_pulse: integer:=-1; -- cycle of the previous pulse
    variable pulses: integer:=0;      -- pulses seen so far
    variable was_high: boolean:=false;  -- clk_div was high on the previous edge
    variable too_long: boolean:=false;  -- this pulse has already been reported
  begin
    while cycle < MAX_CYCLES and pulses <= PERIODS loop
      wait until rising_edge(clk);
      cycle:=cycle+1;
      if clk_div='1' then
        if was_high then
          if not too_long then
            report "clk_div was still high on the next clock cycle (cycle " & integer'image(cycle)
              & "): it should be high for one clock cycle only" severity error;
            too_long:=true;
          end if;
        else
          if last_pulse >= 0 and cycle-last_pulse /= N then
            report "clk_div pulses were " & integer'image(cycle-last_pulse)
              & " clock cycles apart: expected n = " & integer'image(N) severity error;
          end if;
          last_pulse:=cycle;
          pulses:=pulses+1;
        end if;
        was_high:=true;
      else
        was_high:=false;
        too_long:=false;
      end if;
    end loop;
    if pulses <= PERIODS then
      report "only " & integer'image(pulses) & " clk_div pulse(s) in " & integer'image(cycle)
        & " clock cycles: expected one every n = " & integer'image(N) & " cycles" severity error;
    end if;
    report "clk_prescaler_testbench finished after " & integer'image(cycle) & " clock cycles";
    finished<=true;
    wait;
  end process check_proc;

end sim;
