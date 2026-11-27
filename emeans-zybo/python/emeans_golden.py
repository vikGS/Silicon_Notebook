import os
import numpy as np

# =====================================================================
# TOP-LEVEL CONSTANTS (Edit here to match your RTL configuration)
# =====================================================================
K = 4                       # Number of clusters
IMG_W = 64                  # Image width
IMG_H = 64                  # Image height
NUM_PIXELS = IMG_W * IMG_H  # 4096 pixels total

BATCH_SIZE = 64             # Mini-batch size B (64 batches per epoch)
STEP_SIZE = 0.125           # Initial step size alpha_0 (0.125 = 1/8 = >> 3)
NUM_EPOCHS = 2              # Number of training epochs T

USE_COSINE_DECAY = True     # Paper Eq. 5 cosine decay to 0.1 * STEP_SIZE
SHUFFLE_EACH_EPOCH = False  # False = raster streaming order for FPGA DMA
USE_REVIVAL = True          # Dead-cluster revival every 5 mini-batches
REVIVAL_THRESH = 0.1        # Revival threshold tau (10% of mean count N)
USE_FINALIZATION = False    # Paper Sec 3.2: snap to exact last-epoch mean
RANDOM_SEED = 42            # Seed for reproducible initial centroids

INPUT_MEM_FILE = "pixels.mem"
OUT_CENTROIDS_FILE = "golden_centroids.txt"
OUT_LABELS_FILE = "golden_labels.txt"


def load_pixels_mem(filepath, num_pixels):
    # Auto-generate a test pixels.mem if not present yet
    if not os.path.exists(filepath):
        rng = np.random.default_rng(RANDOM_SEED)
        palette = np.array([
            [220, 40, 40], [40, 190, 60], [50, 90, 230], [235, 210, 50]
        ], dtype=np.int32)
        idx = rng.integers(0, len(palette), size=num_pixels)
        noise = rng.integers(-15, 16, size=(num_pixels, 3))
        synth = np.clip(palette[idx] + noise, 0, 255).astype(np.uint8)
        with open(filepath, "w") as f:
            for r, g, b in synth:
                f.write(f"{(int(r) << 16) | (int(g) << 8) | int(b):06X}\n")

    pixels = []
    with open(filepath, "r") as f:
        for line in f:
            clean = line.split("//")[0].strip()
            if clean:
                val = int(clean, 16)
                pixels.append([(val >> 16) & 0xFF, (val >> 8) & 0xFF, val & 0xFF])

    arr = np.array(pixels[:num_pixels], dtype=np.float64)
    if len(arr) != num_pixels:
        raise ValueError(f"Expected {num_pixels} pixels, got {len(arr)}")
    return arr


def assign_and_mse(points, centroids):
    # Squared Euclidean distance ||x - c||^2 with lowest-index tie-breaking
    diff = points[:, None, :] - centroids[None, :, :]
    sq_dist = np.sum(diff * diff, axis=2)
    labels = np.argmin(sq_dist, axis=1)
    min_sq_dist = sq_dist[np.arange(len(points)), labels]
    return labels, float(np.mean(min_sq_dist))


def run_emeans():
    X = load_pixels_mem(INPUT_MEM_FILE, NUM_PIXELS)
    rng = np.random.default_rng(RANDOM_SEED)

    # Algorithm 1 Line 2-3: Initialize centroids, N_j = 1e-10, S_j = N_j * c_j
    init_idx = rng.choice(NUM_PIXELS, size=K, replace=False)
    centroids = X[init_idx].copy()
    N = np.full(K, 1e-10, dtype=np.float64)
    S = N[:, None] * centroids

    batches_per_epoch = NUM_PIXELS // BATCH_SIZE
    total_updates = NUM_EPOCHS * batches_per_epoch
    t = 0
    eps_vec = np.array([1.0, -1.0, 1.0], dtype=np.float64)

    for epoch in range(1, NUM_EPOCHS + 1):
        order = rng.permutation(NUM_PIXELS) if SHUFFLE_EACH_EPOCH else np.arange(NUM_PIXELS)
        last_epoch_sum = np.zeros((K, 3), dtype=np.float64)
        last_epoch_cnt = np.zeros(K, dtype=np.float64)

        for b in range(batches_per_epoch):
            batch = X[order[b * BATCH_SIZE : (b + 1) * BATCH_SIZE]]

            # Equation 5: Cosine annealing schedule from alpha_0 to 0.1 * alpha_0
            if USE_COSINE_DECAY:
                alpha = STEP_SIZE * (0.1 + 0.9 * 0.5 * (1.0 + np.cos(np.pi * t / total_updates)))
            else:
                alpha = STEP_SIZE
            t += 1

            # Nearest-centroid assignment on current mini-batch
            labels, _ = assign_and_mse(batch, centroids)

            # Batch sufficient statistics n_j (counts) and s_j (vector sums)
            n_batch = np.bincount(labels, minlength=K).astype(np.float64)
            s_batch = np.zeros((K, 3), dtype=np.float64)
            np.add.at(s_batch, labels, batch)

            if epoch == NUM_EPOCHS:
                last_epoch_cnt += n_batch
                last_epoch_sum += s_batch

            # Equations 2-4: Exponential Moving Average (EMA) state & centroid update
            N = (1.0 - alpha) * N + alpha * n_batch
            S = (1.0 - alpha) * S + alpha * s_batch
            centroids = S / N[:, None]

            # Section 3.1 / Appendix H: Dead-cluster revival every 5 mini-batches
            if USE_REVIVAL and (t % 5 == 0):
                thresh = REVIVAL_THRESH * np.mean(N)
                for j in range(K):
                    if N[j] < thresh:
                        donor = int(np.argmax(N))
                        N[donor] *= 0.5
                        N[j] = N[donor]
                        c_donor = centroids[donor].copy()
                        centroids[donor] = c_donor + eps_vec
                        centroids[j] = c_donor - eps_vec
                        S[donor] = N[donor] * centroids[donor]
                        S[j] = N[j] * centroids[j]

        # Optional Section 3.2 Finalization: exact mean of last-epoch assignments
        if epoch == NUM_EPOCHS and USE_FINALIZATION:
            valid = last_epoch_cnt > 0
            centroids[valid] = last_epoch_sum[valid] / last_epoch_cnt[valid, None]

        # Evaluate full-dataset MSE and print epoch summary
        _, epoch_mse = assign_and_mse(X, centroids)
        print(f"=== Epoch {epoch}/{NUM_EPOCHS} | Loss (MSE): {epoch_mse:.4f} ===")
        for k_idx, c in enumerate(centroids):
            print(f"  Centroid {k_idx}: R={c[0]:6.2f}, G={c[1]:6.2f}, B={c[2]:6.2f} "
                  f"(Int: [{int(round(c[0])):3d}, {int(round(c[1])):3d}, {int(round(c[2])):3d}])")

    # Final pass to record per-pixel cluster labels for hardware comparison
    final_labels, _ = assign_and_mse(X, centroids)

    # Save final centroids (R G B integer and hex per line)
    with open(OUT_CENTROIDS_FILE, "w") as f:
        for c in centroids:
            r, g, b = [int( np.clip(round(v), 0, 255) ) for v in c]
            f.write(f"{r} {g} {b} // 0x{(r << 16) | (g << 8) | b:06X}\n")

    # Save cluster label (0 to K-1) for all 4096 pixels
    np.savetxt(OUT_LABELS_FILE, final_labels, fmt="%d")
    print(f"\nSaved {OUT_CENTROIDS_FILE} and {OUT_LABELS_FILE} ({len(final_labels)} labels).")


if __name__ == "__main__":
    run_emeans()
