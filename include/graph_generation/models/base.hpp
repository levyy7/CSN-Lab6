#ifndef CSN_LAB6_GRAPH_GENERATION_MODELS_BASE_HPP
#define CSN_LAB6_GRAPH_GENERATION_MODELS_BASE_HPP

#include <cstddef>
#include <vector>

class NetworkModel {
public:
  NetworkModel(std::size_t n_0, std::size_t m_0);
  virtual ~NetworkModel() = default;

  std::size_t add_vertex();
  virtual void add_edge(std::size_t u, std::size_t v);
  void advance_time();

  std::size_t time() const { return time_; }
  std::size_t num_vertices() const { return adjacency_.size(); }
  std::size_t num_edges() const { return num_edges_; }
  std::size_t degree(std::size_t v) const { return adjacency_.at(v).size(); }
  const std::vector<std::size_t> &neighbors(std::size_t v) const {
    return adjacency_.at(v);
  }

protected:
  virtual void evolve() = 0;

  std::size_t n_0_;
  std::size_t m_0_;
  std::size_t time_;
  std::size_t num_edges_;
  std::vector<std::vector<std::size_t>> adjacency_;
};

#endif
