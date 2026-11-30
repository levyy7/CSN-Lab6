#include "graph_generation/models/barabasi_albert_model.hpp"

#include <algorithm>
#include <stdexcept>

BarabasiAlbertModel::BarabasiAlbertModel(std::size_t m_0, std::uint64_t seed)
    : NetworkModel(m_0 + 1, m_0), gen_(seed) {
  if (m_0 == 0) {
    throw std::invalid_argument("BarabasiAlbertModel requires m_0 >= 1");
  }
  targets_.reserve(m_0);

  std::size_t n_0 = m_0 + 1;

  // Seed: complete graph on the n_0 initial vertices (use n_0 = m_0 + 1).
  // Every seed vertex gets degree n_0 - 1 >= m_0 > 0, so draw_vertex()
  // is well defined and m_0 distinct targets always exist.
  edges_.reserve(2 * (n_0 * (n_0 - 1) / 2));
  for (std::size_t i = 0; i < n_0; ++i) {
    for (std::size_t j = 0; j < i; ++j) {
      add_edge(i, j);
    }
  }
}

void BarabasiAlbertModel::add_edge(std::size_t u, std::size_t v) {
  NetworkModel::add_edge(u, v);
  edges_.push_back(u);
  edges_.push_back(v);
}

void BarabasiAlbertModel::evolve() {
  targets_.clear();
  while (targets_.size() < m_0_) {
    const std::size_t t = draw_vertex();
    if (std::find(targets_.begin(), targets_.end(), t) == targets_.end()) {
      targets_.push_back(t);
    }
  }

  // Targets were chosen using degrees from before the new vertex existed.
  const std::size_t v = add_vertex();
  for (std::size_t t : targets_) {
    add_edge(v, t);
  }
}

std::size_t BarabasiAlbertModel::draw_vertex() {
  // edges_ holds each vertex once per unit of degree, so a uniform pick
  // is proportional to degree: p_i = k_i / (2E).
  std::uniform_int_distribution<std::size_t> pick(0, edges_.size() - 1);
  return edges_[pick(gen_)];
}
