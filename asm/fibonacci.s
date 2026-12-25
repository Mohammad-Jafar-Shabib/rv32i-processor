# fibonacci.s — stores the first 15 Fibonacci numbers in memory, then reads
# them back and prints them.

    .data
fib:    .space  60

    .text
main:
    la      s0, fib
    li      s1, 15              # how many
    li      t0, 0               # F(n)
    li      t1, 1               # F(n+1)
    mv      t2, s0
    mv      t3, s1
compute:
    sw      t0, 0(t2)
    add     t4, t0, t1
    mv      t0, t1
    mv      t1, t4
    addi    t2, t2, 4
    addi    t3, t3, -1
    bne     t3, zero, compute

    mv      t2, s0
    mv      t3, s1
print:
    lw      a0, 0(t2)
    li      a7, 1
    ecall
    li      a0, 32              # space
    li      a7, 11
    ecall
    addi    t2, t2, 4
    addi    t3, t3, -1
    bne     t3, zero, print

    li      a0, 10
    ecall
    li      a7, 10
    ecall
