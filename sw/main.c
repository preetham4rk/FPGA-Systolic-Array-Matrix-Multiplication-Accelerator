#include <stdio.h>
#include "systolic_driver.h"

#define SYSTOLIC_BASE_ADDR 0x44A00000U

int main(void) {
    int16_t A[9] = {1, 2, 3, 4, 5, 6, 7, 8, 9};
    int16_t B[9] = {9, 8, 7, 6, 5, 4, 3, 2, 1};
    int32_t C[9] = {0};

    systolic_matmul(SYSTOLIC_BASE_ADDR, A, B, C);

#ifdef HOST_PRINT
    printf("Systolic Array Result C:\n");
    for (int r = 0; r < 3; r++) {
        printf("  [%ld, %ld, %ld]\n", (long)C[r*3], (long)C[r*3+1], (long)C[r*3+2]);
    }
#endif
    return (C[0] == 30 && C[8] == 90) ? 0 : 1;
}
