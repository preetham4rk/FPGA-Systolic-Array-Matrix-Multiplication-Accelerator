#ifndef SYSTOLIC_DRIVER_H
#define SYSTOLIC_DRIVER_H

#include <stdint.h>

#define SYSTOLIC_CTRL_OFFSET  0x00
#define SYSTOLIC_N            3
#define SYSTOLIC_ELEMS        (SYSTOLIC_N * SYSTOLIC_N)

static inline void systolic_write_reg(uintptr_t base, uint32_t offset, uint32_t val) {
    *(volatile uint32_t *)(base + offset) = val;
}

static inline uint32_t systolic_read_reg(uintptr_t base, uint32_t offset) {
    return *(volatile uint32_t *)(base + offset);
}

static inline void systolic_matmul(uintptr_t base, const int16_t *A, const int16_t *B, int32_t *C) {
    for (int i = 0; i < SYSTOLIC_ELEMS; i++) {
        systolic_write_reg(base, (1 + i) * 4, (uint32_t)(int32_t)A[i]);
        systolic_write_reg(base, (1 + SYSTOLIC_ELEMS + i) * 4, (uint32_t)(int32_t)B[i]);
    }
    systolic_write_reg(base, SYSTOLIC_CTRL_OFFSET, 0x1); // start
    while ((systolic_read_reg(base, SYSTOLIC_CTRL_OFFSET) & 0x2) == 0); // poll done
    for (int i = 0; i < SYSTOLIC_ELEMS; i++) {
        C[i] = (int32_t)systolic_read_reg(base, (1 + 2 * SYSTOLIC_ELEMS + i) * 4);
    }
}

#endif
