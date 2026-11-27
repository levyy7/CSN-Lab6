#include "graph_generation/models/barabasi_albert_model.hpp"

#include <CLI/CLI.hpp>

#include <algorithm>
#include <atomic>
#include <cstddef>
#include <cstdint>
#include <exception>
#include <iostream>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

namespace {

struct ModelSettings {
  std::uint64_t seed = 0;
  std::size_t n_0 = 0;
  std::size_t m_0 = 0;
  std::size_t t_max = 0;
  std::size_t runs = 0;
};

struct RunSummary {
  std::size_t vertices;
  std::size_t edges;
  std::size_t max_degree;
};

template <typename Model>
RunSummary run_once(const ModelSettings &settings, std::uint64_t seed) {
  Model network(settings.n_0, settings.m_0, seed);
  for (std::size_t t = 0; t < settings.t_max; ++t) {
    network.advance_time();
  }

  std::size_t max_degree = 0;
  for (std::size_t v = 0; v < network.num_vertices(); ++v) {
    max_degree = std::max(max_degree, network.degree(v));
  }
  return {network.num_vertices(), network.num_edges(), max_degree};
}

template <typename Model>
std::vector<RunSummary> run_all_runs(const ModelSettings &settings,
                                     std::size_t threads) {
  std::vector<RunSummary> results(settings.runs);
  std::atomic<std::size_t> next{0};
  std::mutex failure_mutex;
  std::exception_ptr failure;

  auto worker = [&] {
    for (;;) {
      const std::size_t run = next++;
      if (run >= settings.runs) {
        return;
      }
      try {
        results[run] = run_once<Model>(settings, settings.seed + run);
      } catch (...) {
        std::lock_guard lock(failure_mutex);
        if (!failure) {
          failure = std::current_exception();
        }
        next = settings.runs;
      }
    }
  };

  std::vector<std::thread> pool;
  const std::size_t workers = std::min(threads, settings.runs);
  for (std::size_t i = 0; i < workers; ++i) {
    pool.emplace_back(worker);
  }
  for (auto &thread : pool) {
    thread.join();
  }

  if (failure) {
    std::rethrow_exception(failure);
  }
  return results;
}

template <typename Model>
void run_model(const std::string &name, const ModelSettings &settings,
               std::size_t threads) {
  const auto results = run_all_runs<Model>(settings, threads);

  std::cout << "[" << name << "] seed=" << settings.seed
            << " n_0=" << settings.n_0 << " m_0=" << settings.m_0
            << " t_max=" << settings.t_max << " runs=" << settings.runs << "\n";
  for (std::size_t run = 0; run < results.size(); ++run) {
    const auto &r = results[run];
    std::cout << "  run " << run << " (seed " << settings.seed + run
              << "): vertices=" << r.vertices << " edges=" << r.edges
              << " max_degree=" << r.max_degree << "\n";
  }
}

template <typename Model>
void add_model(CLI::App &app, const std::string &name,
               const std::string &description, std::size_t &threads) {
  auto *sub = app.add_subcommand(name, description);
  sub->configurable(true);

  auto settings = std::make_shared<ModelSettings>();
  sub->add_option("--seed", settings->seed,
                  "Seed of the first run; run i uses seed + i")
      ->required();
  sub->add_option("--n_0", settings->n_0, "Initial number of vertices")
      ->required();
  sub->add_option("--m_0", settings->m_0, "Edges added by each new vertex")
      ->required();
  sub->add_option("--t_max", settings->t_max, "Number of frames to simulate")
      ->required();
  sub->add_option("--runs", settings->runs, "Number of independent runs")
      ->required()
      ->check(CLI::PositiveNumber);

  sub->callback([name, settings, &threads] {
    run_model<Model>(name, *settings, threads);
  });
}

} // namespace

int main(int argc, char **argv) {
  CLI::App app{"Grow networks according to network growth models"};

  std::size_t threads = std::max(1u, std::thread::hardware_concurrency());
  app.add_option("--threads", threads,
                 "Number of threads used to run simulations")
      ->check(CLI::PositiveNumber);
  app.set_config("--config", "", "TOML file describing the models to run",
                 true);
  app.require_subcommand(1);

  add_model<BarabasiAlbertModel>(app, "barabasi_albert",
                                 "Barabasi-Albert preferential attachment",
                                 threads);

  try {
    app.parse(argc, argv);
  } catch (const CLI::ParseError &e) {
    return app.exit(e);
  } catch (const std::exception &e) {
    std::cerr << "error: " << e.what() << "\n";
    return 1;
  }
  return 0;
}
