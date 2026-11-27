#include "graph_generation/models/growth_random_attachment_model.hpp"

#include <algorithm>
#include <stdexcept>

GrowthRandomAttachmentModel::GrowthRandomAttachmentModel(std::size_t n_0,
                                                         std::size_t m_0,
                                                         std::uint64_t seed)
    : NetworkModel(n_0, m_0), gen_(seed) {
  if (m_0 > n_0) {
    throw std::invalid_argument(
        "GrowthRandomAttachmentModel requires m_0 <= n_0");
  }
}

void GrowthRandomAttachmentModel::evolve() {
  while (vertices_.size() < num_vertices()) {
    vertices_.push_back(vertices_.size());
  }

  targets_.resize(m_0_);
  std::sample(vertices_.begin(), vertices_.end(), targets_.begin(), m_0_, gen_);

  const std::size_t v = add_vertex();
  for (std::size_t t : targets_) {
    add_edge(v, t);
  }
}
