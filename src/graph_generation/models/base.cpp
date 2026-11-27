#include "graph_generation/models/base.hpp"

#include <stdexcept>

NetworkModel::NetworkModel(std::size_t n_0, std::size_t m_0)
    : n_0_(n_0), m_0_(m_0), time_(0), num_edges_(0), adjacency_(n_0) {}

std::size_t NetworkModel::add_vertex() {
  adjacency_.emplace_back();
  return adjacency_.size() - 1;
}

void NetworkModel::add_edge(std::size_t u, std::size_t v) {
  if (u >= adjacency_.size() || v >= adjacency_.size()) {
    throw std::out_of_range("add_edge: vertex does not exist");
  }
  adjacency_[u].push_back(v);
  adjacency_[v].push_back(u);
  ++num_edges_;
}

void NetworkModel::advance_time() {
  ++time_;
  evolve();
}
