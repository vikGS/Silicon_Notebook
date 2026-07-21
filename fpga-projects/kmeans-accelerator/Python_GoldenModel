import numpy as np

class KMeansGoldenModel:
    """
    Pure NumPy implementation of K-Means Clustering.
    Designed as a golden reference model for future hardware acceleration (FPGA/C++).
    """
    def __init__(self, k=3, max_iters=100, tolerance=1e-4):
        self.k = k
        self.max_iters = max_iters
        self.tolerance = tolerance
        self.centroids = None

    def fit(self, X):
        # 1. Deterministic centroid initialization for reproducible hardware testbenches
        np.random.seed(42)
        random_indices = np.random.choice(X.shape[0], self.k, replace=False)
        self.centroids = X[random_indices]

        print(f"[Golden Model] Initialized {self.k} centroids.")

        for iteration in range(self.max_iters):
            # 2. Calculate Squared Euclidean Distance (Hardware-optimized: avoids sqrt)
            # Distance matrix shape: (N_samples, K_clusters)
            distances = np.sum((X[:, np.newaxis, :] - self.centroids[np.newaxis, :, :]) ** 2, axis=2)
            
            # 3. Cluster Assignment (Nearest Neighbor)
            labels = np.argmin(distances, axis=1)

            # 4. Update Centroids (Mean computation)
            new_centroids = np.zeros_like(self.centroids)
            for j in range(self.k):
                cluster_points = X[labels == j]
                if len(cluster_points) > 0:
                    new_centroids[j] = cluster_points.mean(axis=0)
                else:
                    new_centroids[j] = self.centroids[j]

            # 5. Convergence Check
            shift = np.sum((new_centroids - self.centroids) ** 2)
            print(f"Iter {iteration + 1:02d} | Centroid Shift: {shift:.6f}")

            if shift < self.tolerance:
                print(f"[Golden Model] Converged in {iteration + 1} iterations.\n")
                break

            self.centroids = new_centroids

        return labels, self.centroids

if __name__ == "__main__":
    # Generate synthetic 2D test vectors for validation
    np.random.seed(101)
    c1 = np.random.randn(50, 2) + np.array([3.0, 3.0])
    c2 = np.random.randn(50, 2) + np.array([-3.0, -3.0])
    c3 = np.random.randn(50, 2) + np.array([3.0, -3.0])
    
    test_data = np.vstack([c1, c2, c3])

    # Run algorithm
    model = KMeansGoldenModel(k=3)
    cluster_labels, final_centroids = model.fit(test_data)

    print("Final Centroids (Reference for Hardware Testbench):")
    for idx, c in enumerate(final_centroids):
        print(f"  Cluster {idx}: [{c[0]:.4f}, {c[1]:.4f}]")
