# SPDX-FileCopyrightText: 2026 Dr. John A.R. Williams <j.a.r.williams@jarw.org.uk>
# SPDX-License-Identifier: GPL-3.0-or-later
display_testbench: display.vhd display_testbench.vhd
stopwatch_ssm_testbench: stopwatch_ssm.vhd stopwatch_ssm_testbench.vhd
timer_testbench: IDD.vhd counter.vhd timer.vhd timer_testbench.vhd
stopwatch.bit stopwatch.bin: IDD.vhd stopwatch.vhd clk_prescaler.vhd counter.vhd display.vhd debounce.vhd stopwatch_ssm.vhd timer.vhd
timer.check: IDD.vhd timer.vhd
display_demo.bit: display.vhd clk_prescaler.vhd display_demo.vhd
stopwatch_testbench: IDD.vhd clk_prescaler.vhd counter.vhd display.vhd debounce.vhd stopwatch_ssm.vhd timer.vhd stopwatch.vhd stopwatch_testbench.vhd
