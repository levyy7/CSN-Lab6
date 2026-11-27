#ifndef CSN_LAB6_GRAPH_GENERATION_MODELS_GROWTH_RANDOM_ATTACHMENT_MODEL_HPP
#define CSN_LAB6_GRAPH_GENERATION_MODELS_GROWTH_RANDOM_ATTACHMENT_MODEL_HPP

#include "graph_generation/models/base.hpp"

#include <cstddef>
#include <cstdint>
#include <random>

class GrowthRandomAttachmentModel : public NetworkModel {
public:
  GrowthRandomAttachmentModel(std::size_t n_0, std::size_t m_0, std::uint64_t seed);

protected:
  void evolve() override;

private:
  std::mt19937 gen_;
};

#endif
