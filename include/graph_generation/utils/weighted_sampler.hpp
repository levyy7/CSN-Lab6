#pragma once

#include <cstddef>
#include <cstdint>
#include <random>
#include <vector>

// Weighted sampler over integer weights using a Fenwick tree.
class WeightedSampler {
public:
  WeightedSampler();
  explicit WeightedSampler(const std::vector<int64_t> &weights);

  // Add a new element with the given weight (n -> n+1).
  void add_element(int64_t weight);

  // Increase the weight of element idx by 1 (i -> i+1, N -> N+1).
  void increment(size_t idx);

  // Sample m distinct elements without replacement into `out`.
  // Each draw is proportional to the remaining weights.
  // Throws std::runtime_error if m exceeds the number of nonzero-weight
  // elements (the sampler state is left unchanged in that case).
  void sample(size_t m, std::mt19937_64 &rng, std::vector<size_t> &out);

  size_t size() const { return w_.size(); }
  int64_t N() const { return total_; }
  int64_t weight(size_t idx) const { return w_[idx]; }

private:
  void add(size_t idx, int64_t delta); // point update, idx is 0-based
  size_t find(int64_t r) const;        // r in [0, total_) -> element index
  void grow();                         // double the capacity

  std::vector<int64_t> tree_; // 1-indexed Fenwick tree, size cap_ + 1
  std::vector<int64_t> w_;    // current weights (the i's)
  size_t cap_ = 1;            // power of two >= w_.size()
  int64_t total_ = 0;         // N
};
