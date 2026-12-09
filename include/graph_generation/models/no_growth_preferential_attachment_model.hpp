#ifndef CSN_LAB6_GRAPH_GENERATION_MODELS_NO_GROWTH_PREFERENTIAL_ATTACHMENT_MODEL_HPP
#define CSN_LAB6_GRAPH_GENERATION_MODELS_NO_GROWTH_PREFERENTIAL_ATTACHMENT_MODEL_HPP

#include "graph_generation/models/base.hpp"

#include <cstddef>
#include <cstdint>
#include <random>
#include <vector>

class NoGrowthPreferentialAttachmentModel : public NetworkModel {
public:
  NoGrowthPreferentialAttachmentModel(std::size_t n_0, std::size_t m_0,
                                      std::uint64_t seed);

  void add_edge(std::size_t u, std::size_t v) override;
  const std::vector<std::size_t> &edges() const { return edges_; }

protected:
  void evolve() override;

private:
  static constexpr std::size_t max_source_attempts = 1000;

  std::size_t pick_source();
  std::size_t draw_vertex();
  bool has_edge(std::size_t u, std::size_t v) const;

  std::vector<std::size_t> edges_;
  std::mt19937_64 gen_;
};

#endif
