#include "graph_generation/models/barabasi_albert_model.hpp"

#include <algorithm>
#include <stdexcept>

BarabasiAlbertModel::BarabasiAlbertModel(std::size_t n_0, std::size_t m_0,
                                         std::uint64_t seed)
    : NetworkModel(n_0, m_0), gen_(seed) {
  if (m_0 > n_0) {
    throw std::invalid_argument("BarabasiAlbertModel requires m_0 <= n_0");
  }
  if (m_0 > 0 && n_0 == 0) {
    throw std::invalid_argument("BarabasiAlbertModel requires n_0 > 0");
  }
  targets_.reserve(m_0);
}

void BarabasiAlbertModel::add_edge(std::size_t u, std::size_t v) {
  NetworkModel::add_edge(u, v);
  edges_.push_back(u);
  edges_.push_back(v);
}

void BarabasiAlbertModel::evolve() {
  const std::size_t existing = num_vertices();

  targets_.clear();
  while (targets_.size() < m_0_) {
    const std::size_t t = draw_vertex(existing);
    if (std::find(targets_.begin(), targets_.end(), t) == targets_.end()) {
      targets_.push_back(t);
    }
  }

  const std::size_t v = add_vertex();
  for (std::size_t t : targets_) {
    add_edge(v, t);
  }
}

std::size_t BarabasiAlbertModel::draw_vertex(std::size_t existing_vertices) {
  std::uniform_int_distribution<std::size_t> pick(0, existing_vertices +
                                                         edges_.size() - 1);
  const std::size_t r = pick(gen_);
  return r < existing_vertices ? r : edges_[r - existing_vertices];
}
