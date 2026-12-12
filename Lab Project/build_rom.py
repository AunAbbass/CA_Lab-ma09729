"""Assemble both RV32I programs and generate the Vivado ROM initialization."""

import argparse
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory


PROGRAMS = (
    ("task1_countdown.s", ".text.task1", 0x000),
    ("task2_stack_sum.s", ".text.task2", 0x400),
)
BANK_SIZE = 0x400
ROM_SIZE = len(PROGRAMS) * BANK_SIZE
WORD_SIZE = 4
NOP = 0x00000013


def assemble(directory, prefix):
    with TemporaryDirectory(prefix="course_rom_") as temp_name:
        temp = Path(temp_name)

        def run(tool, *args, capture=False):
            return subprocess.run(
                [prefix + tool, *args],
                cwd=temp,
                check=True,
                text=True,
                capture_output=capture,
            )

        objects = []
        for filename, _, _ in PROGRAMS:
            object_file = Path(filename).with_suffix(".o").name
            run("as", "-march=rv32i", "-mabi=ilp32", str(directory / filename), "-o", object_file)
            objects.append(object_file)

        elf = "course_project.elf"
        run("ld", "-m", "elf32lriscv", "--no-relax", "-T", str(directory / "rom.ld"),
            "-o", elf, *objects)

        rom_words = [NOP] * (ROM_SIZE // WORD_SIZE)
        for filename, section, address in PROGRAMS:
            binary = Path(filename).with_suffix(".bin").name
            run("objcopy", "-O", "binary", "-j", section, elf, binary)
            data = (temp / binary).read_bytes()
            if not data or len(data) % WORD_SIZE or len(data) > BANK_SIZE:
                raise ValueError(f"{section} does not fit its {BANK_SIZE}-byte ROM bank")
            bank_words = [int.from_bytes(data[i:i + WORD_SIZE], "little")
                          for i in range(0, len(data), WORD_SIZE)]
            start = address // WORD_SIZE
            rom_words[start:start + len(bank_words)] = bank_words

        listing = run("objdump", "-d", "-M", "no-aliases", elf, capture=True).stdout

    (directory / "course_project.mem").write_text(
        "".join(f"{word:08x}\n" for word in rom_words), encoding="ascii", newline="\n"
    )
    (directory / "course_project.disasm.txt").write_text(listing, encoding="utf-8", newline="\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--prefix", default="riscv-none-elf-",
                        help="GNU binutils prefix, including the trailing dash and optional full path")
    args = parser.parse_args()
    try:
        assemble(Path(__file__).resolve().parent, args.prefix)
    except FileNotFoundError:
        parser.error(f"Cannot find tools with prefix {args.prefix!r}. Set --prefix to your GNU RISC-V toolchain.")
