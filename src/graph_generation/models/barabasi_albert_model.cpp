#include "graph_generation/models/barabasi_albert_model.hpp"

#include <algorithm>
#include <stdexcept>
#include <vector>

BarabasiAlbertModel::BarabasiAlbertModel(std::size_t n_0, std::size_t m_0,
                                         std::uint64_t seed)
    : NetworkModel(n_0, m_0), gen_(seed) {
  if (m_0 > n_0) {
    throw std::invalid_argument("BarabasiAlbertModel requires m_0 <= n_0");
  }
}

void BarabasiAlbertModel::add_edge(std::size_t u, std::size_t v) {
  NetworkModel::add_edge(u, v);
  edges_.push_back(u);
  edges_.push_back(v);
}

void BarabasiAlbertModel::evolve() {
  // Vertex k has weight 1 + degree(k): one entry for the vertex itself, plus
  // one entry per edge endpoint in edges_. Entries [0, existing) are the
  // vertices, entries [existing, total) are the edge endpoints.
  const std::size_t existing = num_vertices();
  const std::size_t total = existing + edges_.size();
  std::uniform_int_distribution<std::size_t> pick(0, total - 1);

  std::vector<std::size_t> targets;
  targets.reserve(m_0_);
  while (targets.size() < m_0_) {
    const std::size_t r = pick(gen_);
    const std::size_t t = r < existing ? r : edges_[r - existing];
    if (std::find(targets.begin(), targets.end(), t) == targets.end()) {
      targets.push_back(t);
    }
  }

  const std::size_t v = add_vertex();
  for (std::size_t t : targets) {
    add_edge(v, t);
  }
}
