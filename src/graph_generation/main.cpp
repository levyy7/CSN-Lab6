#include <igraph.h>
#include <iomanip>
#include <iostream>

int main() {
  igraph_set_attribute_table(&igraph_cattribute_table);

  igraph_t graph;
  if (igraph_famous(&graph, "Zachary") != IGRAPH_SUCCESS) {
    std::cerr << "Failed to create graph\n";
    return 1;
  }

  igraph_vector_t pagerank;
  igraph_real_t value;
  igraph_vector_init(&pagerank, 0);

  igraph_pagerank(&graph, /* weights = */ nullptr, &pagerank, &value,
                  /* damping = */ 0.85, IGRAPH_UNDIRECTED, igraph_vss_all(),
                  IGRAPH_PAGERANK_ALGO_PRPACK, nullptr);

  std::cout << "Vertices: " << igraph_vcount(&graph)
            << ", Edges: " << igraph_ecount(&graph) << "\n\n";
  std::cout << "Top 5 nodes by PageRank:\n";

  for (igraph_integer_t i = 0; i < 5; ++i) {
    std::cout << "  Node " << i << ": " << std::fixed << std::setprecision(4)
              << VECTOR(pagerank)[i] << "\n";
  }

  igraph_vector_destroy(&pagerank);
  igraph_destroy(&graph);

  return 0;
}
