# branches.s — every branch taken and not taken, plus JAL, JALR, LUI and AUIPC.
# Each correct decision sets one bit of s0; the expected value is 0xfff (4095).

    .text
main:
    li      s0, 0
    li      s1, -1              # smallest signed, largest unsigned
    li      s2, 1

    beq     s1, s1, L1          # taken
    j       fail
L1: ori     s0, s0, 0x001
    beq     s1, s2, fail        # not taken
    ori     s0, s0, 0x002
    bne     s1, s2, L2          # taken
    j       fail
L2: ori     s0, s0, 0x004
    bne     s2, s2, fail        # not taken
    ori     s0, s0, 0x008
    blt     s1, s2, L3          # taken: -1 < 1
    j       fail
L3: ori     s0, s0, 0x010
    blt     s2, s1, fail        # not taken
    ori     s0, s0, 0x020
    bge     s2, s1, L4          # taken
    j       fail
L4: ori     s0, s0, 0x040
    bge     s1, s2, fail        # not taken
    ori     s0, s0, 0x080
    bltu    s2, s1, L5          # taken: 1 < 0xffffffff
    j       fail
L5: ori     s0, s0, 0x100
    bltu    s1, s2, fail        # not taken
    ori     s0, s0, 0x200
    bgeu    s1, s2, L6          # taken
    j       fail
L6: ori     s0, s0, 0x400
    bgeu    s2, s1, fail        # not taken
    li      t0, 0x800
    or      s0, s0, t0

    lui     s3, 0xabcde
    auipc   s4, 1               # PC + 0x1000

    li      a0, 20
    jal     ra, double          # call and return through JALR
    mv      s5, a0              # 40

    mv      a0, s0
    li      a7, 1
    ecall                       # prints 4095
    li      a0, 10
    li      a7, 11
    ecall
    li      a7, 10
    ecall

double:
    add     a0, a0, a0
    jalr    x0, ra, 0

fail:
    li      s0, -1
    li      a7, 10
    ecall
