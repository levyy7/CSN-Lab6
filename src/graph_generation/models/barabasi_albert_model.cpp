#include "graph_generation/models/barabasi_albert_model.hpp"

#include <stdexcept>
#include <vector>

BarabasiAlbertModel::BarabasiAlbertModel(std::size_t n_0, std::size_t m_0,
                                         std::uint64_t seed)
    : NetworkModel(n_0, m_0),
      sampler_(std::vector<std::int64_t>(n_0, 1)),
      gen_(seed) {
  if (m_0 > n_0) {
    throw std::invalid_argument("BarabasiAlbertModel requires m_0 <= n_0");
  }
}

void BarabasiAlbertModel::add_edge(std::size_t u, std::size_t v) {
  sync_sampler();
  NetworkModel::add_edge(u, v);
  edges_.push_back(u);
  edges_.push_back(v);
  sampler_.increment(u);
  sampler_.increment(v);
}

void BarabasiAlbertModel::evolve() {
  sync_sampler();
  std::vector<std::size_t> targets;
  sampler_.sample(m_0_, gen_, targets);

  const std::size_t v = add_vertex();
  for (std::size_t t : targets) {
    add_edge(v, t);
  }
}

void BarabasiAlbertModel::sync_sampler() {
  while (sampler_.size() < num_vertices()) {
    sampler_.add_element(1);
  }
}
