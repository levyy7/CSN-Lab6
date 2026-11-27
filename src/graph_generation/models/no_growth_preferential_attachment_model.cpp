#include "graph_generation/models/no_growth_preferential_attachment_model.hpp"

#include <algorithm>
#include <stdexcept>

NoGrowthPreferentialAttachmentModel::NoGrowthPreferentialAttachmentModel(
    std::size_t n_0, std::size_t m_0, std::uint64_t seed)
    : NetworkModel(n_0, m_0), gen_(seed) {
  if (m_0 > 0 && n_0 < 2) {
    throw std::invalid_argument(
        "NoGrowthPreferentialAttachmentModel requires n_0 >= 2 when m_0 > 0");
  }
}

void NoGrowthPreferentialAttachmentModel::add_edge(std::size_t u, std::size_t v) {
  NetworkModel::add_edge(u, v);
  edges_.push_back(u);
  edges_.push_back(v);
}

void NoGrowthPreferentialAttachmentModel::evolve() {
  const std::size_t n = num_vertices();
  const std::size_t max_edges = n * (n - 1) / 2;

  for (std::size_t k = 0; k < m_0_; ++k) {
    if (num_edges() >= max_edges) {
      throw std::runtime_error("graph is complete, no edge can be added");
    }
    std::size_t u;
    std::size_t v;
    do {
      u = draw_vertex();
      v = draw_vertex();
    } while (u == v || has_edge(u, v));
    add_edge(u, v);
  }
}

// Vertex k has weight 1 + degree(k). Entries [0, n) stand for the vertices and
// entries [n, n + 2E) are the edge endpoints in edges_, so a uniform draw over
// all entries picks vertex k with probability (1 + degree(k)) / (n + 2E).
std::size_t NoGrowthPreferentialAttachmentModel::draw_vertex() {
  const std::size_t n = num_vertices();
  std::uniform_int_distribution<std::size_t> pick(0, n + edges_.size() - 1);
  const std::size_t r = pick(gen_);
  return r < n ? r : edges_[r - n];
}

bool NoGrowthPreferentialAttachmentModel::has_edge(std::size_t u,
                                                   std::size_t v) const {
  const bool scan_u = degree(u) <= degree(v);
  const auto &list = scan_u ? neighbors(u) : neighbors(v);
  const std::size_t target = scan_u ? v : u;
  return std::find(list.begin(), list.end(), target) != list.end();
}
