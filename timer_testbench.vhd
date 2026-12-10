-- testbench for stopwatch timer entity
-- SPDX-FileCopyrightText: 2026 Dr. John A.R. Williams <j.a.r.williams@jarw.org.uk>
-- SPDX-License-Identifier: GPL-3.0-or-later

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity timer_testbench is
end timer_testbench;

architecture behaviour of timer_testbench is

  constant CLK_PERIOD       : time := 100 ns;
  constant CLK_TIMER_PERIOD : time := 500 ns;

  component timer
  port (
    cen: in std_logic; -- clock enable at 100 Hz tick frequency
    clk: in std_logic; -- master clock
    reset,pause,latch: in std_logic; -- reset count
    bcd: out std_logic_vector (15 downto 0) -- output BCD count to be displayed
    );
  end component;

  signal reset, pause, latch, clk, timer_clk, finished: std_logic := '0';
  signal count: std_logic_vector (15 downto 0);



begin
  uut: timer port map (
    cen => timer_clk,
    clk => clk,
    reset => reset,
    pause => pause,
    latch => latch,
    bcd => count
    );

  clk1: process -- generate clock until finished is set to 1
  begin
    while finished /= '1' loop
      clk <= '1';
      wait for CLK_PERIOD / 2;
      clk <= '0';
      wait for CLK_PERIOD / 2;
    end loop;
    wait;
  end process clk1;

  clk2: process -- generate a one-cycle cen pulse every CLK_TIMER_PERIOD until finished is set to 1
  begin
    while finished /= '1' loop
      timer_clk <= '0';
      wait for CLK_TIMER_PERIOD / 2;
      timer_clk <= '1';
      wait for CLK_PERIOD;
      timer_clk <= '0';
      wait for CLK_TIMER_PERIOD / 2 - CLK_PERIOD;
    end loop;
    wait;
  end process clk2;

  -- control signals reset, pause, latch
  stim_proc: process
  begin
    finished <= '0';
    pause <= '1';
    latch <= '1';
    reset <= '1'; wait for CLK_PERIOD * 2; reset <= '0';
    pause <= '0';
    wait for CLK_PERIOD * 15;
    pause <= '1';
    wait for CLK_PERIOD * 15;
    reset <= '1'; wait for CLK_PERIOD * 2; reset <= '0';
    pause <= '0';
    wait for CLK_PERIOD * 15;
    latch <= '0';
    wait for CLK_PERIOD * 15;
    latch <= '1';
    wait for CLK_PERIOD * 15;
    latch <= '0';
    wait for CLK_PERIOD * 15;
    pause <= '1';
    wait for CLK_PERIOD * 15;

    finished <= '1';
    wait;
  end process stim_proc;
end behaviour;
