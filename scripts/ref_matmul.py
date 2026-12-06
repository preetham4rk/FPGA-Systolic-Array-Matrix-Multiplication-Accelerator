"""
Reference Matrix Multiplication & Cycle-Accurate Systolic Array Benchmark.
Verifies 3x3 example and compares Sequential MAC vs Systolic Array cycles.
"""

def matmul_ref(A, B):
    n = len(A)
    C = [[0] * n for _ in range(n)]
    for i in range(n):
        for j in range(n):
            for k in range(n):
                C[i][j] += A[i][k] * B[k][j]
    return C


def systolic_cycles(n, pipe_stage=0):
    # 3*N - 2 compute cycles + optional multiplier pipeline stage
    return (3 * n - 2) + pipe_stage


def sequential_cycles(n):
    # N^3 MAC operations, 1 MAC per cycle
    return n ** 3


if __name__ == "__main__":
    A = [[1, 2, 3], [4, 5, 6], [7, 8, 9]]
    B = [[9, 8, 7], [6, 5, 4], [3, 2, 1]]
    C = matmul_ref(A, B)
    print("3x3 Reference Output C = A x B:")
    for row in C:
        print(" ", row)

    print("\nCycle Comparison (Sequential MAC vs Systolic Array):")
    print(f"{'Size':<6} {'Seq (N^3)':<12} {'Systolic (3N-2)':<18} {'Speedup':<10}")
    print("-" * 48)
    for n in [2, 3, 4, 8]:
        seq = sequential_cycles(n)
        sys_c = systolic_cycles(n, pipe_stage=0)
        speedup = seq / sys_c
        print(f"{n}x{n:<4} {seq:<12} {sys_c:<18} {speedup:.2f}x")
