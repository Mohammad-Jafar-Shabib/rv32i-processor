# alu_ops.s — every register-register and register-immediate operation, with
# positive, negative and overflowing operands. Results stay in registers so the
# final state can be compared with RARS.

    .text
main:
    li      s0, 100
    li      s1, -7
    li      s2, 0x7fffffff

    add     t0, s0, s1          # 93
    sub     t1, s1, s0          # -107
    add     t2, s2, s0          # wraps past the largest signed value
    sll     t3, s1, s0          # shift amount uses only the low 5 bits (4)
    slt     t4, s1, s0          # 1: -7 < 100 signed
    sltu    t5, s1, s0          # 0: 0xfffffff9 is large unsigned
    xor     t6, s0, s1
    srl     a1, s1, s0
    sra     a2, s1, s0          # -1
    or      a3, s0, s1
    and     a4, s0, s1

    addi    s3, s1, -2048
    slti    s4, s1, -6          # 1
    sltiu   s5, s0, -1          # 1: the immediate is sign-extended, then unsigned
    xori    s6, s0, -1          # bitwise NOT
    ori     s7, s0, 0x0f
    andi    s8, s1, 0xff
    slli    s9, s1, 31
    srli    s10, s1, 28
    srai    s11, s1, 1          # -4

    addi    x0, s0, 1           # x0 must stay 0
    add     a5, x0, x0

    li      a7, 10
    ecall
