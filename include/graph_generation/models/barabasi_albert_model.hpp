#ifndef CSN_LAB6_GRAPH_GENERATION_MODELS_BARABASI_ALBERT_MODEL_HPP
#define CSN_LAB6_GRAPH_GENERATION_MODELS_BARABASI_ALBERT_MODEL_HPP

#include "graph_generation/models/base.hpp"

#include <cstddef>
#include <cstdint>
#include <random>
#include <vector>

class BarabasiAlbertModel : public NetworkModel {
public:
  BarabasiAlbertModel(std::size_t n_0, std::size_t m_0, std::uint64_t seed);

  void add_edge(std::size_t u, std::size_t v) override;
  const std::vector<std::size_t> &edges() const { return edges_; }

protected:
  void evolve() override;

private:
  std::size_t draw_vertex(std::size_t existing_vertices);

  std::vector<std::size_t> edges_;
  std::vector<std::size_t> targets_;
  std::mt19937_64 gen_;
};

#endif
