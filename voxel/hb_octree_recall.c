#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>

#define GRID_DIM 32

typedef struct {
    int x, y, z;
    int8_t trit;      /* -1 = trough/drop, 0 = quiet/sparse, +1 = spike/peak */
    uint64_t key;
} VoxelRecall;

static uint64_t mix64(uint64_t x) {
    x ^= x >> 30;
    x *= 0xbf58476d1ce4e5b9ULL;
    x ^= x >> 27;
    x *= 0x94d049bb133111ebULL;
    x ^= x >> 31;
    return x;
}

static VoxelRecall synthesize_voxel(uint64_t step, int amp, int prev_amp) {
    int slope = amp - prev_amp;
    int8_t trit = 0;
    if (amp >= 70 || slope >= 35) {
        trit = 1;
    } else if (amp <= -50 || slope <= -35) {
        trit = -1;
    }

    int x = (int)(step % GRID_DIM);
    int y = (int)(((amp + 128) & 0xFF) * GRID_DIM / 256);
    int z = (int)(((slope + 128) & 0xFF) * GRID_DIM / 256);
    if (y < 0) y = 0; if (y >= GRID_DIM) y = GRID_DIM - 1;
    if (z < 0) z = 0; if (z >= GRID_DIM) z = GRID_DIM - 1;

    uint64_t seed = ((uint64_t)(uint32_t)x << 42) ^
                    ((uint64_t)(uint32_t)y << 21) ^
                    ((uint64_t)(uint32_t)z) ^
                    ((uint64_t)(uint8_t)(trit + 1) << 56) ^
                    step;

    VoxelRecall vr = { x, y, z, trit, mix64(seed) };
    return vr;
}

int main(void) {
    /* Representative beat sequence: baseline -> Q dip -> R peak -> S trough -> recovery */
    const int samples[] = { 0, 2, -18, 95, -62, 14, 4, 1, -15, 92, -58, 10 };
    size_t n = sizeof(samples) / sizeof(samples[0]);
    int prev = 0;

    for (size_t i = 0; i < n; i++) {
        VoxelRecall v = synthesize_voxel((uint64_t)i, samples[i], prev);
        if (v.trit != 0) {
            printf("RECALL step=%zu amp=%d -> voxel=(%d,%d,%d) trit=%+d key=%016llx\n",
                   i, samples[i], v.x, v.y, v.z, (int)v.trit, (unsigned long long)v.key);
        }
        prev = samples[i];
    }
    return 0;
}
