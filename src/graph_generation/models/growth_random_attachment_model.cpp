#include "graph_generation/models/growth_random_attachment_model.hpp"

#include <algorithm>
#include <stdexcept>
#include <vector>

GrowthRandomAttachmentModel::GrowthRandomAttachmentModel(std::size_t m_0,
                                                         std::uint64_t seed)
    : NetworkModel(m_0 + 1, m_0), gen_(seed) {
  if (m_0 == 0) {
    throw std::invalid_argument(
        "GrowthRandomAttachmentModel requires m_0 >= 1");
  }

  const std::size_t n_0 = m_0 + 1;
  for (std::size_t i = 0; i < n_0; ++i) {
    for (std::size_t j = 0; j < i; ++j) {
      add_edge(i, j);
    }
  }
}

void GrowthRandomAttachmentModel::evolve() {
  const std::size_t existing = num_vertices();
  std::uniform_int_distribution<std::size_t> pick(0, existing - 1);

  std::vector<std::size_t> targets;
  targets.reserve(m_0_);
  while (targets.size() < m_0_) {
    const std::size_t t = pick(gen_);
    if (std::find(targets.begin(), targets.end(), t) == targets.end()) {
      targets.push_back(t);
    }
  }

  const std::size_t v = add_vertex();
  for (std::size_t t : targets) {
    add_edge(v, t);
  }
}
