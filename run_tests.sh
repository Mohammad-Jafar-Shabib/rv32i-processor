#!/usr/bin/env bash
# Builds and runs every testbench, then runs each asm/*.s program on both the
# processor and RARS and compares console output, instruction count, registers
# x1-x31 and all 8 KiB of data RAM.
#
# Usage: RARS_JAR=path/to/rars1_6.jar ./run_tests.sh
set -euo pipefail
cd "$(dirname "$0")"
RARS_JAR=${RARS_JAR:-rars1_6.jar}
SRC="sim/top.v sim/alu.v sim/regfile.v sim/imm_gen.v sim/control.v sim/imem.v sim/dmem.v"
mkdir -p work
status=0

for tb in tb_phase1 tb_alu tb_regfile tb_control tb_trap; do
    iverilog -g2005 -Wall -o "work/$tb" "sim/$tb.v" $SRC -s "$tb"
    line=$(vvp -n "work/$tb" | grep -v '\$finish') || true
    echo "$line"
    [[ $line == *PASSED* && $line != *FAIL* ]] || status=1
done

if [[ ! -f $RARS_JAR ]]; then
    echo "RARS not found at '$RARS_JAR': set RARS_JAR to run the program comparison." >&2
    exit 1
fi

iverilog -g2005 -Wall -o work/tb_cpu sim/tb_cpu.v $SRC -s tb_cpu
regs=$(printf 'x%d ' {1..31})
for src in asm/*.s; do
    name=$(basename "$src" .s); w=work/$name
    rm -f "$w".*
    # "a" assembles only, so the dumps hold the initial memory contents.
    java -jar "$RARS_JAR" nc a me ae1 mc CompactTextAtZero \
        dump .text HexText "$w.text.hex" dump .data HexText "$w.data.hex" "$src" \
        2>&1 | grep -v 'nothing to dump' || true
    # "me" is needed: RARS closes stdout after a program prints, and would lose
    # the register and memory listing that follows.
    java -jar "$RARS_JAR" nc me ic se1 100000 mc CompactTextAtZero $regs 0x2000-0x3ffc "$src" \
        2>&1 | sed -e '/^$/d' -e '/^Program terminated by calling exit$/d' > "$w.rars.txt"
    [[ -s $w.data.hex ]] && data="+DMEM=$w.data.hex" || data=
    info=$(vvp -n work/tb_cpu "+IMEM=$w.text.hex" $data "+OUT=$w.cpu.raw" "+TRACE=$w.trace.txt" "+VCD=$w.vcd" \
        | grep -E 'cycles=|ERROR') || true
    sed '/^$/d' "$w.cpu.raw" > "$w.cpu.txt"
    if [[ -s $w.rars.txt && $info != *ERROR* ]] && diff "$w.rars.txt" "$w.cpu.txt" > "$w.diff"; then
        printf '%-12s MATCHES RARS   %s\n' "$name" "$info"
    else
        printf '%-12s MISMATCH (see %s)   %s\n' "$name" "$w.diff" "$info"; status=1
    fi
done

[[ $status == 0 ]] && echo "ALL TESTS PASSED" || echo "SOME TESTS FAILED"
exit $status
