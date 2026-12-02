/* surface_code_reference.c — OPERATION CRATE ZERO pilot reference.
 *
 * Independent C11 (stdlib only) re-implementation of the deterministic core
 * of surface-code-boundary-lab/src/rust/src/main.rs (d=3), used to produce
 * expected values for the P-machine (.hao) pilot. No Rust, no Cargo, no
 * Python anywhere in this reference.
 *
 * What it reproduces exactly:
 *   - the wrapping-u64 LCG: seed = seed*6364136223846793005 + 1;
 *     draw = (seed >> 33) as f64 / 2^31   (f64 division, same as Rust)
 *   - run_memory(3, Some(4), 0.001, rng): fault flip of qubit 4, then
 *     depolarizing noise draws in qubit order 0..8, 3 syndrome rounds
 *   - plaquette / boundary counts, boundary-distance map, logical parities,
 *     and the first-round Z-bulk syndrome bits.
 *
 * What it does NOT reproduce (quarantined, see OPERATION-CRATE-ZERO.md):
 *   - HashMap iteration order (only key lookups are used here, so order
 *     does not affect any printed value)
 *   - X-basis measurement (the Rust code itself returns Z-parity for
 *     X-faces and documents it as a placeholder)
 *
 * Build:  gcc -O2 -Wall -Wextra -Werror surface_code_reference.c -o surface_code_reference
 * Run:    ./surface_code_reference
 */
#include <stdint.h>
#include <stdio.h>
#include <string.h>

static uint64_t seed = 0;

static double rng(void) {
    seed = seed * UINT64_C(6364136223846793005) + UINT64_C(1);
    return (double)(seed >> 33) / (double)(UINT64_C(1) << 31);
}

int main(void) {
    const int d = 3;
    int data[9];
    memset(data, 0, sizeof data);

    /* counts: (d-1)^2 plaquettes, 2*(d-1) boundary checks per side */
    int z_plaq = (d - 1) * (d - 1);
    int z_bnd = 2 * (d - 1);
    int x_bnd = 2 * (d - 1);
    printf("data_qubits=%d\n", d * d);
    printf("z_plaquettes=%d\n", z_plaq);
    printf("z_boundary=%d\n", z_bnd);
    printf("x_boundary=%d\n", x_bnd);

    /* fault: apply_x(4) */
    data[4] = !data[4];

    /* depolarizing noise, p=0.001, draws in qubit order 0..8 */
    int flips[9];
    for (int i = 0; i < 9; i++) {
        double r = rng();
        flips[i] = (r < 0.001) ? 1 : 0;
        if (flips[i]) data[i] = !data[i];
        printf("draw[%d]=%.17g flip=%d\n", i, r, flips[i]);
    }
    printf("final_data=");
    for (int i = 0; i < 9; i++) printf("%d", data[i]);
    printf("\n");

    /* logical parities: Z = first row (0,1,2); X = first column (0,3,6) */
    int lz = data[0] ^ data[1] ^ data[2];
    int lx = data[0] ^ data[3] ^ data[6];
    printf("logical_z=%d\n", lz);
    printf("logical_x=%d\n", lx);

    /* boundary-distance map: min(x, y, d-1-x, d-1-y) per qubit */
    printf("dist_map=");
    for (int idx = 0; idx < 9; idx++) {
        int x = idx % d, y = idx / d;
        int m = x;
        if (y < m) m = y;
        if (d - 1 - x < m) m = d - 1 - x;
        if (d - 1 - y < m) m = d - 1 - y;
        printf("%d", m);
        if (idx < 8) printf(",");
    }
    printf("\n");

    /* first-round Z-bulk syndrome: parity of each 2x2 plaquette
     * plaquettes (x,y) in (0,0),(1,0),(0,1),(1,1) over qubits
     * (x,y),(x+1,y),(x,y+1),(x+1,y+1) */
    printf("z_bulk_round0=");
    for (int py = 0; py < d - 1; py++) {
        for (int px = 0; px < d - 1; px++) {
            int q0 = py * d + px, q1 = py * d + px + 1;
            int q2 = (py + 1) * d + px, q3 = (py + 1) * d + px + 1;
            printf("%d", data[q0] ^ data[q1] ^ data[q2] ^ data[q3]);
        }
    }
    printf("\n");
    return 0;
}
