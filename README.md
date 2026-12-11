<!-- LTeX: language=en-GB -->

# Learn VHDL and FPGA Design: a free course with videos, exercises and an AI tutor

A free, hands-on introduction to **synchronous digital design using VHDL** and the **FPGA design flow**, using AMD
Vivado, with the Digilent Basys 3 (AMD Artix-7) as the course board.

**No FPGA board is needed: every practical can be completed and checked in the free Vivado simulator, and the Basys 3
board is optional.** See [Do I need an FPGA board?](#do-i-need-an-fpga-board)

The course has three parts that work together:

* **Video lectures** on YouTube: [watch the playlist](https://www.youtube.com/playlist?list=PLf6PA61YyUO8)
* **A practical workbook**, [VHDL-Introduction-Exercises.pdf](VHDL-Introduction-Exercises.pdf), with exercises that
  start from a single logic gate and build up to a complete stopwatch, tested in simulation and ready for the FPGA
* **This repository**, which holds the exercise templates, testbenches, constraints files and build scripts, plus an
  optional Socratic AI tutor that helps you learn without writing your code for you

It is written by Dr John A.R. Williams, who has taught electronic engineering in higher education for more than 30
years.

## Who this course is for

The course is for undergraduate students and independent learners who already know some basic digital electronics
but are new to hardware description languages. You should already be familiar with:

* logic gates (AND, OR, NOT, XOR), truth tables and Boolean algebra;
* clocks, flip-flops and registers;
* using a text editor and a terminal.

You do not need any previous experience of VHDL.

## What you will learn

The course has four learning outcomes. By the end of it you will be able to:

1. **Implement** combinational and synchronous sequential circuits in synthesisable VHDL-2008, using clock enables,
   generics and processes, and build larger systems by connecting tested components structurally.
2. **Design** a controller from a written specification as a Moore state machine, and turn the state diagram into
   VHDL with the three-process template.
3. **Check** a design against its specification by writing and running testbenches, interpreting test results and
   waveforms, and finding and correcting faults.
4. **Differentiate** between behaviour that will work on the FPGA and behaviour that only works in simulation, by
   synthesising a design with its constraints and interpreting the synthesis, utilisation and timing reports.

You build and test each component separately (an AND gate, a full adder, a clock prescaler, a debouncer, counters, a
seven-segment display driver, a timer and a state machine) and then combine them into a working stopwatch: tested in
simulation, synthesised for the Basys 3, and run on the board if you have one. The hints in the workbook become fewer as
you go, so that by the end you are finding things out for yourself.

## The video lectures

The lectures are designed to be watched alongside the workbook. Topics include:

**Getting started**

* Introduction to Digital Design Using VHDL and FPGAs
* Why We Need Hardware Description Languages (HDLs)
* Combinational Logic: Boolean Algebra, Karnaugh Maps and Logic Gates
* VHDL Fundamentals: From Signals to Synthesizable Hardware
* Set Up VS Code, Vivado and the Basys 3 FPGA Board for VHDL
* VHDL Simulation and Synthesis on the Basys 3: Exercises Part 1
* Using AI (GitHub Copilot) for Feedback While Learning VHDL
* Using the Claude AI Tutor to Learn VHDL: Setup and Getting the Most From It

**VHDL modelling and simulation**

* VHDL Processes: Behavioural Modelling Explained
* Structural Modelling in VHDL: Components and Port Maps
* Stopwatch Case Study: From VHDL Design to FPGA
* Inside the FPGA: LUTs, Slices and Artix-7 Architecture
* Simulating Digital Hardware: Events, Timing and Verification
* VHDL Testbenches: Simulation, Timing and Self-Checking Tests
* VHDL numeric_std: Signed, Unsigned and Type Conversion
* VHDL Generics and Attributes for Reusable Designs

**Sequential logic and state machines**

* Sequential Logic: Latches, Feedback and Timing Hazards
* Synchronous Sequential Logic: Flip-Flops and Counter Design
* AMD Vivado FPGA Workflow: Simulation, Synthesis and Programming
* Moore State Machines: Specification and Design
* Implementing Moore State Machines with Flip-Flops and Logic
* Mealy State Machines: Design and a Sequence Detector Example
* Algorithmic State Machine (ASM) Charts for FSM Design
* Finite State Machines in VHDL: The Three-Process Template
* Timing Analysis of Finite State Machines
* Common VHDL Mistakes: Latches, Sensitivity Lists and More

## Do I need an FPGA board?

No. Every practical can be completed and checked without one. The designs you write are real designs that would work
on the Basys 3 unchanged, but you only need the board for the optional parts of each practical headed *On the
hardware*.

| Without a board you can | With a Basys 3 you can also |
|---|---|
| Write every design and testbench, and check each one with the automated tests in the simulator | Program the board and see your designs working: the counter on the LEDs, the display and the stopwatch |
| Synthesise each design for the Basys 3's FPGA, and check from Vivado's reports that it meets timing, has no latches and puts every signal on the right pin | Meet things a simulation does not show, such as real switch bounce and display flicker |

Working without a board, you can still reach all four learning outcomes. Each practical in the workbook says which
parts need the board.

## What you need

* [AMD Vivado Design Suite](https://www.amd.com/en/products/software/adaptive-socs-and-fpgas/vivado.html). The free
  version is enough: it supports the Basys 3's Artix-7 FPGA (see
  [AMD's licensing options](https://www.amd.com/en/products/software/adaptive-socs-and-fpgas/vivado/vivado-licensing-options.html)).
  It is a large download, of tens of gigabytes.
* [Microsoft Visual Studio Code](https://code.visualstudio.com/download)
* [Task](https://taskfile.dev), which runs the build scripts
* A recent Windows or Linux system supported by Vivado. Vivado does not run on macOS.
* Optional: a [Basys 3 Artix-7 FPGA board](https://www.digikey.co.uk/en/product-highlight/d/digilent/basys3-artix-7-fpga-board)

Other boards with an AMD FPGA and similar features will work. You will need to change the pin mappings in the
constraints (`.xdc`) files and the part number in `Taskfile.yml`.

## Getting started

1. Click **Use this template** on GitHub to make your own copy of this repository, then clone it, for example with
   "Clone Git Repository" in Visual Studio Code.
2. Open the top folder of the repository in Visual Studio Code.
3. Set up your tools by following section 1.4 of the [workbook](VHDL-Introduction-Exercises.pdf) and the setup video.
4. Work through the exercises in the workbook in order.

Common commands, run from the repository folder:

| Command | What it does |
| --- | --- |
| `task counter_testbench` | Simulate a testbench and open the waveform viewer |
| `task VHDL:analyze:counter.vhd` | Check the syntax of one file |
| `task stopwatch.bit` | Synthesise a design into a bitstream |
| `task program_stopwatch` | Program the Basys 3 board (optional: needs the board) |
| `task VHDL:clean-all` | Remove generated files |

The Taskfile hides most of the detail of the Vivado tool chain, so that you can concentrate on VHDL design. It
integrates with VS Code through the Task extension, and works the same way on Windows and Linux. A traditional
`Makefile` is also provided for Linux users.

You do not need the Vivado GUI for this course. It supports advanced features such as live debugging and timing and
power analysis, but those are beyond an introductory course, and the GUI is complex for beginners. Working with the
command line tools also builds skills that carry over to software development: the tools are widely used, mature,
fast, easy to automate, and the same across many kinds of project.

## The AI tutor (optional)

<img width="1106" height="766" alt="Screenshot 2026-11-22 074037" src="https://github.com/user-attachments/assets/7294b534-c986-46ec-9f1c-ca7f315a6e56" />

This repository includes a Socratic VHDL tutor that runs in [Claude Code](https://code.claude.com/docs/en/vs-code)
inside Visual Studio Code. It is set up to help you learn rather than do the work for you. It knows the exercises,
the coding rules and the build commands. It can look at your files and run the simulator, then asks you questions
and gives hints in stages, but it will not write your solution. It can also give you a link to
the part of a video that explains an idea you are stuck on.

The tutor needs a paid Claude plan or a Claude Console account with API credit. None of the exercises depend on it.
Section 1.7 of the workbook explains how to set it up and use it. Like any AI, it can be wrong, so check what it
tells you against the workbook, the simulator and your own reasoning.

If you do not have a paid Claude plan, you can still get feedback on your finished code from the **Code Reviewer**
agent for [GitHub Copilot](https://code.visualstudio.com/docs/copilot/overview), which works with the free Copilot
plan. Once your testbench passes, it checks your design and testbench against the course coding rules and explains
what could be improved, without rewriting your code. Section 1.5 of the workbook explains how to use it.

## Saving your work

Commit and push your work to GitHub regularly, at least at the end of every practical session and each time you
finish an exercise. In Visual Studio Code:

* Go to the "Source Control" panel.
* Select the changed files you want to push (I suggest selecting all) and choose "Commit and Sync".

## Getting course updates

The course is updated from time to time, for example with a corrected testbench or a new edition of the workbook.
Your copy does not change by itself, but you can pull each update into it. First commit your own work, then open a
terminal in your repository folder (**Terminal > New Terminal** in Visual Studio Code) and run:

```sh
git remote add course https://github.com/willijar/LearnVHDL.git   # the first time only
git pull --no-rebase course main
```

The **first** time, add `--allow-unrelated-histories` to the `git pull` command. Your copy was made with **Use this
template**, so until then it shares no history with the course repository.

If git reports a *conflict*, a file was changed both by you and by the update. The Source Control panel in Visual
Studio Code lists these files and lets you choose, for each one, which version to keep:

* the designs you wrote: keep your version (`git checkout --ours <file>`);
* testbenches, data files, scripts and the workbook: take the course version (`git checkout --theirs <file>`);
* `Taskfile.yml`: keep both changes, so that your own entries in the `DEPENDS` map stay.

Then commit the merge. The first update is the one most likely to conflict, because git has no history to compare
against; later ones usually merge without any help. The AI tutor can talk you through it.

## Use of AI

This course was designed and written by Dr John A.R. Williams. Claude, an AI assistant made by Anthropic, was used to
help improve the text, check technical accuracy and test the practical work. All content has been reviewed by the
author, who remains responsible for it.

## Licence

Copyright &copy; 2026 Dr John A.R. Williams.

The code in this repository is free software: you can redistribute it and/or modify it under the terms of the GNU
General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your
option) any later version. It is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without
even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See [LICENSE](LICENSE) for the full
text of the GNU General Public License.

The workbook is licensed under the
[Creative Commons Attribution-ShareAlike 4.0 International License](https://creativecommons.org/licenses/by-sa/4.0/).

`Basys3_Master.xdc`, the Basys 3 master constraints file, is Copyright &copy; 2017 Digilent, from
[Digilent's XDC repository](https://github.com/Digilent/digilent-xdc), and is used under the MIT License: see
[LICENSES/MIT.txt](LICENSES/MIT.txt). The constraints files you make from it keep its pin lines under that
licence.
