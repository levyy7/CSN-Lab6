#include "graph_generation/utils/weighted_sampler.hpp"

#include <stdexcept>

WeightedSampler::WeightedSampler() : tree_(2, 0) {}

WeightedSampler::WeightedSampler(const std::vector<int64_t> &weights)
    : w_(weights) {
  while (cap_ < w_.size())
    cap_ <<= 1;
  tree_.assign(cap_ + 1, 0);
  for (size_t i = 0; i < w_.size(); ++i) {
    tree_[i + 1] = w_[i];
    total_ += w_[i];
  }
  for (size_t i = 1; i <= cap_; ++i) { // O(n) build
    size_t j = i + (i & -i);
    if (j <= cap_)
      tree_[j] += tree_[i];
  }
}

void WeightedSampler::add(size_t idx, int64_t delta) {
  for (size_t i = idx + 1; i <= cap_; i += i & -i)
    tree_[i] += delta;
}

size_t WeightedSampler::find(int64_t r) const {
  size_t pos = 0;
  for (size_t pw = cap_; pw; pw >>= 1) {
    if (tree_[pos + pw] <= r) {
      pos += pw;
      r -= tree_[pos];
    }
  }
  return pos;
}

void WeightedSampler::grow() {
  tree_.resize(2 * cap_ + 1, 0);
  tree_[2 * cap_] = tree_[cap_]; // old root covers all old elements
  cap_ *= 2;
}

void WeightedSampler::add_element(int64_t weight) {
  if (w_.size() == cap_)
    grow();
  w_.push_back(weight);
  add(w_.size() - 1, weight);
  total_ += weight;
}

void WeightedSampler::increment(size_t idx) {
  ++w_[idx];
  add(idx, 1);
  ++total_;
}

void WeightedSampler::sample(size_t m, std::mt19937_64 &rng,
                             std::vector<size_t> &out) {
  out.clear();
  out.reserve(m);
  for (size_t k = 0; k < m; ++k) {
    if (total_ <= 0) {         // fewer than m nonzero elements
      for (size_t idx : out) { // restore before throwing
        add(idx, w_[idx]);
        total_ += w_[idx];
      }
      throw std::runtime_error("m exceeds number of nonzero-weight elements");
    }
    int64_t r = std::uniform_int_distribution<int64_t>(0, total_ - 1)(rng);
    size_t idx = find(r);
    out.push_back(idx);
    add(idx, -w_[idx]); // remove from the pool
    total_ -= w_[idx];
  }
  for (size_t idx : out) { // restore the full distribution
    add(idx, w_[idx]);
    total_ += w_[idx];
  }
}
