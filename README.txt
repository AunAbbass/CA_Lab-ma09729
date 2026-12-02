The checked-in course_project.mem contains 512 32-bit instruction words.
Vivado loads it directly. No assembly tools are needed to open the project.

To rebuild the ROM after editing either .s file, use Python 3.10 or later and
GNU RISC-V binutils (as, ld, objcopy and objdump). From this directory, run

  python build_rom.py --prefix riscv-none-elf-

Use the corresponding prefix for your toolchain, for example
riscv64-unknown-elf- for the GNU RISC-V toolchain on some systems. If the
tools are outside PATH, pass the full prefix including the trailing dash.
The xPack GNU RISC-V Embedded GCC release provides these tools on Windows.
https://github.com/xpack-dev-tools/riscv-none-elf-gcc-xpack/releases

The linker script places Task 1 at byte address 0x000 and Task 2 at 0x400.
The build pads unused slots with RV32I NOPs and emits a disassembly listing
that shows the exact address and encoding of every instruction.

Task 1 adapts Lab10/countdown_fsm.s from AunAbbass/CA_Lab-ma09729. The
integrated processor uses switch address 0x200, LED address 0x100 and an
initial stack pointer of 0x100. Task 1 waits for a nonzero count on SW14..0,
then displays the count down to zero. Each nonzero value lasts about half a
second. Return the switches to zero after the countdown to re-arm the demo.

Task 2 displays 0x000F after computing 1 + 2 + 3 + 4 + 5 and verifying LUI,
AUIPC, LBU, and the caller's stack pointer and saved register. It displays
0xDEAD when a self-check fails. The nested call requires preserving ra in a
16-byte stack frame.
