# load_store.s — word, half and byte accesses, sign and zero extension, and
# little-endian byte order.

    .data
values: .word   0x80ff7f01, -2, 1234
result: .space  32

    .text
main:
    la      s0, values
    la      s1, result

    lw      t0, 0(s0)
    lb      t1, 0(s0)           # 0x01
    lb      t2, 2(s0)           # 0xff -> -1
    lbu     t3, 2(s0)           # 0xff -> 255
    lh      t4, 2(s0)           # 0x80ff, sign-extended
    lhu     t5, 2(s0)           # 0x80ff, zero-extended
    lw      t6, 4(s0)

    sw      t0, 0(s1)
    sh      t4, 4(s1)           # lower half of the word
    sh      t0, 6(s1)           # upper half
    sb      t1, 8(s1)           # one store per byte lane
    sb      t2, 9(s1)
    sb      t0, 10(s1)
    sb      t6, 11(s1)
    lw      a1, 8(s1)

    addi    s2, s1, 32
    sw      a1, -4(s2)          # negative offset
    lw      a2, -4(s2)

    li      a7, 10
    ecall
