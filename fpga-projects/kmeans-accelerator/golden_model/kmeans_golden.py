"""
kmeans_golden.py
Integer-only K-Means golden reference model. Everything the Verilog design
is checked against comes from this script. No floating point anywhere -
this mirrors exactly what the hardware will do.
"""

K = 4
NUM_PIXELS = 16
NUM_ITERATIONS = 3

# 4x4 synthetic test image: 4 clear color groups of 4 pixels each, so
# correctness is easy to verify by eye. Replace with a real image later.
pixels = [
    (12, 15, 8),   (8, 12, 10),   (15, 8, 12),   (10, 10, 14),   # group 0 (dark)
    (190, 25, 30), (205, 15, 18), (198, 22, 25), (210, 18, 20),  # group 1 (red)
    (25, 210, 18), (18, 195, 22), (22, 205, 15), (20, 198, 25),  # group 2 (green)
    (18, 22, 195), (25, 18, 205), (20, 25, 198), (22, 20, 190),  # group 3 (blue)
]
assert len(pixels) == NUM_PIXELS

# Fixed initial centroids (first pixel of each intended group - deterministic,
# not random, so hardware and software always start identical)
centroids = [pixels[0], pixels[4], pixels[8], pixels[12]]


def manhattan(p, c):
    return abs(p[0] - c[0]) + abs(p[1] - c[1]) + abs(p[2] - c[2])


def run_kmeans():
    global centroids
    assignments = [0] * NUM_PIXELS

    for it in range(NUM_ITERATIONS):
        # --- Assign step ---
        for i, p in enumerate(pixels):
            dists = [manhattan(p, c) for c in centroids]
            assignments[i] = dists.index(min(dists))

        # --- Update step (integer division, divide-by-zero guarded) ---
        sums = [[0, 0, 0] for _ in range(K)]
        counts = [0] * K
        for i, p in enumerate(pixels):
            k = assignments[i]
            sums[k][0] += p[0]
            sums[k][1] += p[1]
            sums[k][2] += p[2]
            counts[k] += 1

        new_centroids = []
        for k in range(K):
            if counts[k] == 0:
                new_centroids.append(centroids[k])  # keep old centroid, avoid div-by-zero
            else:
                new_centroids.append((
                    sums[k][0] // counts[k],
                    sums[k][1] // counts[k],
                    sums[k][2] // counts[k],
                ))
        centroids = new_centroids

        print(f"Iteration {it}: centroids={centroids}")
        print(f"             assignments={assignments}")

    return assignments, centroids


def export_mem_files(assignments, final_centroids):
    with open("pixels.mem", "w") as f:
        for p in pixels:
            f.write(f"{(p[0] << 16) | (p[1] << 8) | p[2]:06x}\n")

    with open("centroids_init.mem", "w") as f:
        for c in [pixels[0], pixels[4], pixels[8], pixels[12]]:
            f.write(f"{(c[0] << 16) | (c[1] << 8) | c[2]:06x}\n")

    with open("expected_output.mem", "w") as f:
        for a in assignments:
            f.write(f"{a:01x}\n")

    with open("expected_centroids_final.txt", "w") as f:
        for c in final_centroids:
            f.write(f"{c[0]} {c[1]} {c[2]}\n")

    print("\nExported: pixels.mem, centroids_init.mem, expected_output.mem, expected_centroids_final.txt")


if __name__ == "__main__":
    assignments, final_centroids = run_kmeans()
    print(f"\nFinal assignments: {assignments}")
    print(f"Final centroids:   {final_centroids}")
    export_mem_files(assignments, final_centroids)
