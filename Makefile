# Makefile for the LearnVHDL practical (Linux only): an alternative to the
# Taskfile, using the Vivado simulator (xsim) and Vivado synthesis, with the
# same file names, logs and checks as Taskfile.yml and VHDLTasks.yml.

# SPDX-FileCopyrightText: 2026 Dr. John A.R. Williams <j.a.r.williams@jarw.org.uk>
# SPDX-License-Identifier: GPL-3.0-or-later

# The conventions assumed by this makefile are given below in the help
# definition - just type `make` to see them.

# Add a separate line here for each testbench or top level unit that is to be
# simulated or synthesised, listing all its sources. The rules assume the top
# level entity name matches its vhdl filename and the xdc constraints filename.
# The sources must be in dependency order, i.e. later files have entities
# that depend on earlier ones.

and_gate_testbench: and_gate.vhd and_gate_testbench.vhd
and_gate.bit: and_gate.vhd
full_adder_testbench: full_adder.vhd full_adder_testbench.vhd
full_adder.bit: full_adder.vhd
clk_prescaler_testbench: clk_prescaler.vhd clk_prescaler_testbench.vhd
debounce_testbench: debounce.vhd debounce_testbench.vhd
counter_testbench: counter.vhd counter_testbench.vhd
fourcounter.bit: IDD.vhd debounce.vhd clk_prescaler.vhd counter.vhd fourcounter.vhd
fourcounter_testbench: IDD.vhd clk_prescaler.vhd debounce.vhd counter.vhd fourcounter.vhd fourcounter_testbench.vhd

include casestudy.mk

#################################################################
# Do not change anything below this line
#################################################################

export TMPDIR=tmp
export LOGDIR=log

# Path to the Xilinx Vivado binary: the newest version found, unless given
# on the command line, e.g. make VIVADO=/opt/Xilinx/Vivado/2023.1/bin/vivado
VIVADO ?= $(shell find /tools/Xilinx /opt/Xilinx /usr/local/Xilinx -name vivado -type f -executable 2>/dev/null | grep 'bin/vivado$$' | sort | tail -1)
BIN = $(dir $(VIVADO))

# FPGA partnumber for Basys 3 board
PARTNUMBER=xc7a35tcpg236-1
# 8 hex digits from the login name, written into each bit file (as Taskfile.yml)
USERID=$(shell printf '%s' "$$USER" | sha1sum | cut -c1-8)

TESTBENCHES=$(wildcard *_testbench.vhd)

define help
This makefile assumes the convention that testbenches are of the form
<[uut]_testbench.vhd> where [uut] is the name of the unit under test and
that vhdl entity names match the filenames in which they are defined.

The available commands are:
make <[uut]_testbench>       - run simulation (results in log/[uut]_testbench_sim.log)
make <[uut]_testbench.view>  - run simulation and view the waveform
make <[uut].check>           - syntax check [uut].vhd
make <[top].bit>             - generate bitstream for toplevel [top].vhd
make <[top].program>         - program board using [top].bit
make sim-all                 - run all testbench simulations
make clean                   - delete all temporary generated files

Example:
make and_gate_testbench.view
will go through all the steps to analyse, elaborate and simulate the
and_gate_testbench.vhd and then run the viewer on the output waveform.
endef
export help

help:
	@echo "$$help"

sim-all: $(patsubst %.vhd,%,$(TESTBENCHES))

%.check: %.vhd
	$(BIN)xvhdl -nolog -2008 $<

#TCL for xsim: log every signal, run the simulation to the end, save the waveform view
define XSIM_TCL
add_wave /$@
log_wave -recursive *
run all
save_wave_config {$@.wcfg}
quit
endef
export XSIM_TCL

# analyse every source (so a changed file is always used), elaborate and simulate;
# sim_result.txt tells the Claude tutor which simulation has just finished
%_testbench:
	@mkdir -p $(TMPDIR) $(LOGDIR)
	$(BIN)xvhdl -nolog -2008 $(filter %.vhd,$^)
	$(BIN)xelab $@ -debug all -nolog -snapshot $@
	@echo "$$XSIM_TCL" > $(TMPDIR)/xsim.tcl
	$(BIN)xsim $@ -log $(LOGDIR)/$@_sim.log -t $(TMPDIR)/xsim.tcl
	@echo $@ > sim_result.txt

%.view: %
	$(BIN)xsim -g -view $*.wcfg $*.wdb

.PHONY: clean sim-all help
clean:
	@rm -fr $(TMPDIR) $(LOGDIR) xsim.dir *~ *.wdb *.wcfg *.bit *.bin *.jou *.pb *webtalk.* .Xil sim_result.txt

# Xilinx vivado synthesis rules

define SYNTHESIS_TCL
#step 1 read in source and constraint files
read_vhdl -vhdl2008 { $(filter %.vhd,$^) }
read_xdc $*.xdc
#step 2 synthesise design
synth_design -top $* -part $(PARTNUMBER)
#step 3 run placement and logic optimisation
opt_design
power_opt_design
place_design
phys_opt_design
#step 4 run router, report actual utilisation and timing and drcs
route_design
report_utilization -file $(LOGDIR)/$*_utilisation.rpt
report_drc -file $(LOGDIR)/$*_drc.rpt
report_power -file $(LOGDIR)/$*_power.rpt
report_datasheet -file $(LOGDIR)/$*_datasheet.rpt
report_io -file $(LOGDIR)/$*_io.rpt
report_timing -file $(LOGDIR)/$*_timing.rpt
report_timing_summary -file $(LOGDIR)/$*_timing_summary.rpt
#step 4a say whether timing was met (worst setup and hold slack)
set wns [get_property SLACK [get_timing_paths -delay_type max]]
set whs [get_property SLACK [get_timing_paths -delay_type min]]
if {[string length $$wns] == 0 || [string length $$whs] == 0} {
  puts {TIMING: no clocked paths to check: either the design has no clock, or the constraints file has no create_clock line for it}
} elseif {$$wns >= 0 && $$whs >= 0} {
  puts [format {TIMING MET: WNS = %s ns, WHS = %s ns} $$wns $$whs]
} else {
  puts [format {TIMING NOT MET: WNS = %s ns, WHS = %s ns. The failing paths are in $(LOGDIR)/$*_timing_summary.rpt} $$wns $$whs]
}
#step 5 output bitstream
set_property BITSTREAM.CONFIG.USERID $(USERID) [current_design]
write_bitstream -force $*.bit
endef
export SYNTHESIS_TCL

%.bit: %.xdc
	@mkdir -p $(TMPDIR) $(LOGDIR)
	@echo "$$SYNTHESIS_TCL" | $(VIVADO) -log $(LOGDIR)/$*_synth.log -nojournal -tempDir $(TMPDIR) -mode tcl
	@rm -fr *.jou *webtalk.* .Xil

define PROGRAM_TCL
open_hw_manager
connect_hw_server
open_hw_target
current_hw_device [lindex [get_hw_devices] 0]
refresh_hw_device -update_hw_probes false [lindex [get_hw_devices] 0]
set_property PROGRAM.FILE {$*.bit} [lindex [get_hw_devices] 0]
program_hw_devices [lindex [get_hw_devices] 0]
close_hw_target
disconnect_hw_server
close_hw_manager
quit
endef
export PROGRAM_TCL

.PHONY: %.program
%.program: %.bit
	@mkdir -p $(TMPDIR) $(LOGDIR)
	@echo "$$PROGRAM_TCL" | $(VIVADO) -log $(LOGDIR)/$*_prog.log -nojournal -tempDir $(TMPDIR) -mode tcl
	@rm -fr *.jou *webtalk.* .Xil

#tcl instructions to create bin file for flash
define BIN_TCL
read_vhdl -vhdl2008 { $(filter %.vhd,$^) }
set_property BITSTREAM.GENERAL.COMPRESS TRUE [current_design]
set_property BITSTREAM.CONFIG.CONFIGRATE 33 [current_design]
set_property BITSTREAM.STARTUP.STARTUPCLK CCLK [current_design]
set_property STEPS.WRITE_BITSTREAM.ARGS.BIN_FILE true
set_property config_mode SPIx4 [current_design]
synth_design -top $* -part $(PARTNUMBER)
read_xdc $*.xdc
place_design
route_design
set_property BITSTREAM.CONFIG.USERID $(USERID) [current_design]
write_bitstream -bin_file -force $*.bit
endef
export BIN_TCL

%.bin: 
	@mkdir -p $(TMPDIR) $(LOGDIR)
	@echo "$$BIN_TCL" | $(VIVADO) -log $(LOGDIR)/$*_synth.log -nojournal -tempDir $(TMPDIR) -mode tcl
	@rm -fr *.jou *webtalk.* .Xil

#tcl instructions to program flash  - derived from using GUI
define FLASH_TCL
open_hw_manager
connect_hw_server
open_hw_target
current_hw_device [lindex [get_hw_devices] 0]
refresh_hw_device -update_hw_probes false [lindex [get_hw_devices] 0]
create_hw_cfgmem -hw_device [lindex [get_hw_devices xc7a35t_0] 0] [lindex [get_cfgmem_parts {s25fl032p-spi-x1_x2_x4}] 0]
set_property PROGRAM.BLANK_CHECK  0 [ get_property PROGRAM.HW_CFGMEM [lindex [get_hw_devices xc7a35t_0] 0]]
set_property PROGRAM.ERASE  1 [ get_property PROGRAM.HW_CFGMEM [lindex [get_hw_devices xc7a35t_0] 0]]
set_property PROGRAM.CFG_PROGRAM  1 [ get_property PROGRAM.HW_CFGMEM [lindex [get_hw_devices xc7a35t_0] 0]]
set_property PROGRAM.VERIFY  1 [ get_property PROGRAM.HW_CFGMEM [lindex [get_hw_devices xc7a35t_0] 0]]
set_property PROGRAM.CHECKSUM  0 [ get_property PROGRAM.HW_CFGMEM [lindex [get_hw_devices xc7a35t_0] 0]]
set_property PROGRAM.ADDRESS_RANGE  {use_file} [ get_property PROGRAM.HW_CFGMEM [lindex [get_hw_devices xc7a35t_0] 0]]
set_property PROGRAM.FILES [list {$*.bin}] [ get_property PROGRAM.HW_CFGMEM [lindex [get_hw_devices xc7a35t_0] 0]]
set_property PROGRAM.PRM_FILE {} [ get_property PROGRAM.HW_CFGMEM [lindex [get_hw_devices xc7a35t_0] 0]]
set_property PROGRAM.ADDRESS_RANGE  {use_file} [ get_property PROGRAM.HW_CFGMEM [lindex [get_hw_devices xc7a35t_0] 0]]
set_property PROGRAM.UNUSED_PIN_TERMINATION {pull-none} [ get_property PROGRAM.HW_CFGMEM [lindex [get_hw_devices xc7a35t_0] 0]]
create_hw_bitstream -hw_device [lindex [get_hw_devices xc7a35t_0] 0] [get_property PROGRAM.HW_CFGMEM_BITFILE [ lindex [get_hw_devices xc7a35t_0] 0]]; program_hw_devices [lindex [get_hw_devices xc7a35t_0] 0]; refresh_hw_device [lindex [get_hw_devices xc7a35t_0] 0];
program_hw_cfgmem -hw_cfgmem [ get_property PROGRAM.HW_CFGMEM [lindex [get_hw_devices xc7a35t_0] 0]]
close_hw_target
disconnect_hw_server
close_hw_manager
quit
endef
export FLASH_TCL

.PHONY: %.flash
%.flash: %.bin
	@mkdir -p $(TMPDIR) $(LOGDIR)
	@echo "$$FLASH_TCL" | $(VIVADO) -log $(LOGDIR)/$*_prog.log -nojournal -tempDir $(TMPDIR) -mode tcl
	@rm -fr *.jou *webtalk.* .Xil
