#include "graph_generation/models/barabasi_albert_model.hpp"
#include "graph_generation/models/growth_random_attachment_model.hpp"
#include "graph_generation/models/no_growth_preferential_attachment_model.hpp"

#include <CLI/CLI.hpp>

#include <algorithm>
#include <atomic>
#include <chrono>
#include <cstddef>
#include <cstdint>
#include <ctime>
#include <exception>
#include <filesystem>
#include <fstream>
#include <functional>
#include <iomanip>
#include <iostream>
#include <memory>
#include <mutex>
#include <numeric>
#include <sstream>
#include <stdexcept>
#include <string>
#include <thread>
#include <type_traits>
#include <vector>

namespace {

namespace fs = std::filesystem;

// How the entries of arrival_times are read.
enum class TraceMode {
  // Growing models: the vertex added at frame t, traced from frame t on.
  ArrivalFrames,
  // Fixed-size models: the vertex with index k, traced from frame 1 on.
  VertexIndices,
};

struct ModelSettings {
  std::uint64_t seed = 0;
  std::size_t n_0 = 0;
  std::size_t m_0 = 0;
  std::size_t t_max = 0;
  std::size_t runs = 0;
  std::vector<std::size_t> arrival_times;
  TraceMode trace = TraceMode::ArrivalFrames;
};

struct RunResult {
  std::size_t initial_vertices = 0;
  // Degree of every vertex at t_max.
  std::vector<std::size_t> degrees;
  // One series per traced vertex: its degree at each frame from its first
  // traced frame to t_max.
  std::vector<std::vector<std::size_t>> series;
};

std::size_t first_frame(const ModelSettings &settings, std::size_t arrival) {
  return settings.trace == TraceMode::ArrivalFrames ? arrival : 1;
}

std::size_t traced_index(const ModelSettings &settings, std::size_t arrival,
                         std::size_t initial_vertices) {
  return settings.trace == TraceMode::ArrivalFrames
             ? initial_vertices + arrival - 1
             : arrival;
}

// Models that take the initial vertex count as a constructor argument take
// (n_0, m_0, seed); the others build their own seed graph and take (m_0, seed).
template <typename Model>
constexpr bool takes_n_0 =
    std::is_constructible_v<Model, std::size_t, std::size_t, std::uint64_t>;

template <typename Model>
Model make_model(const ModelSettings &settings, std::uint64_t seed) {
  if constexpr (takes_n_0<Model>) {
    return Model(settings.n_0, settings.m_0, seed);
  } else {
    return Model(settings.m_0, seed);
  }
}

template <typename Model>
RunResult run_once(const ModelSettings &settings, std::uint64_t seed) {
  Model network = make_model<Model>(settings, seed);
  const std::size_t initial = network.num_vertices();

  std::vector<std::size_t> tracked;
  std::vector<std::size_t> first;
  for (std::size_t arrival : settings.arrival_times) {
    tracked.push_back(traced_index(settings, arrival, initial));
    first.push_back(first_frame(settings, arrival));
  }

  RunResult result;
  result.initial_vertices = initial;
  result.series.resize(settings.arrival_times.size());
  for (std::size_t t = 1; t <= settings.t_max; ++t) {
    network.advance_time();
    for (std::size_t k = 0; k < tracked.size(); ++k) {
      if (first[k] <= t) {
        result.series[k].push_back(network.degree(tracked[k]));
      }
    }
  }

  for (std::size_t v = 0; v < network.num_vertices(); ++v) {
    result.degrees.push_back(network.degree(v));
  }
  return result;
}

template <typename Model>
std::vector<RunResult> run_all_runs(const ModelSettings &settings,
                                    std::size_t threads) {
  std::vector<RunResult> results(settings.runs);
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

// Writes one run per row. The header holds the column labels.
void write_csv(const fs::path &file, const std::vector<std::size_t> &header,
               const std::vector<std::vector<std::size_t>> &rows) {
  std::ofstream out(file);
  if (!out) {
    throw std::runtime_error("cannot write " + file.string());
  }
  for (std::size_t i = 0; i < header.size(); ++i) {
    out << (i > 0 ? "," : "") << header[i];
  }
  out << '\n';
  for (const auto &row : rows) {
    for (std::size_t i = 0; i < row.size(); ++i) {
      out << (i > 0 ? "," : "") << row[i];
    }
    out << '\n';
  }
}

std::string timestamp_now() {
  const std::time_t now =
      std::chrono::system_clock::to_time_t(std::chrono::system_clock::now());
  std::ostringstream stamp;
  stamp << std::put_time(std::localtime(&now), "%Y-%m-%d_%H-%M-%S");
  return stamp.str();
}

template <typename Model>
void run_model(const std::string &name, const ModelSettings &settings,
               std::size_t threads, const fs::path &output_dir) {
  std::vector<std::size_t> sorted = settings.arrival_times;
  std::sort(sorted.begin(), sorted.end());
  if (std::adjacent_find(sorted.begin(), sorted.end()) != sorted.end()) {
    throw std::runtime_error("[" + name + "] arrival_times must be distinct");
  }
  for (std::size_t arrival : settings.arrival_times) {
    if (settings.trace == TraceMode::ArrivalFrames) {
      if (arrival < 1 || arrival > settings.t_max) {
        throw std::runtime_error("[" + name +
                                 "] arrival_times must be between 1 and t_max");
      }
    } else if (arrival >= settings.n_0) {
      throw std::runtime_error("[" + name +
                               "] arrival_times must be smaller than n_0");
    }
  }

  const auto start = std::chrono::steady_clock::now();
  const auto results = run_all_runs<Model>(settings, threads);
  const std::chrono::duration<double> elapsed =
      std::chrono::steady_clock::now() - start;

  fs::create_directories(output_dir);

  std::vector<std::size_t> ranks(results.front().degrees.size());
  std::iota(ranks.begin(), ranks.end(), 1);
  std::vector<std::vector<std::size_t>> degree_rows;
  for (const auto &result : results) {
    auto sorted = result.degrees;
    std::sort(sorted.begin(), sorted.end(), std::greater<std::size_t>());
    degree_rows.push_back(std::move(sorted));
  }
  write_csv(output_dir / (name + "_degree_sequence.csv"), ranks, degree_rows);

  for (std::size_t k = 0; k < settings.arrival_times.size(); ++k) {
    const std::size_t arrival = settings.arrival_times[k];
    const std::size_t first = first_frame(settings, arrival);
    std::vector<std::size_t> frames(settings.t_max + 1 - first);
    std::iota(frames.begin(), frames.end(), first);
    std::vector<std::vector<std::size_t>> rows;
    for (const auto &result : results) {
      rows.push_back(result.series[k]);
    }
    write_csv(output_dir /
                  (name + "_arrival_" + std::to_string(arrival) + ".csv"),
              frames, rows);
  }

  std::cout << "[" << name << "] seed=" << settings.seed
            << " n_0=" << results.front().initial_vertices
            << " m_0=" << settings.m_0 << " t_max=" << settings.t_max
            << " runs=" << settings.runs << "\n";
  std::cout << "  time: " << std::fixed << std::setprecision(3)
            << elapsed.count() << " s for " << settings.runs << " runs on "
            << std::min(threads, settings.runs) << " threads\n";
  for (std::size_t run = 0; run < results.size(); ++run) {
    const auto &degrees = results[run].degrees;
    const std::size_t total_degree =
        std::accumulate(degrees.begin(), degrees.end(), std::size_t{0});
    const std::size_t max_degree =
        *std::max_element(degrees.begin(), degrees.end());
    std::cout << "  run " << run << " (seed " << settings.seed + run
              << "): vertices=" << degrees.size()
              << " edges=" << total_degree / 2 << " max_degree=" << max_degree
              << "\n";
  }
  std::cout << "  output: " << output_dir.string() << "\n";
}

template <typename Model>
void add_model(CLI::App &app, const std::string &name,
               const std::string &description, std::size_t &threads,
               const fs::path &output_dir, TraceMode trace) {
  auto *sub = app.add_subcommand(name, description);
  sub->configurable(true);

  auto settings = std::make_shared<ModelSettings>();
  settings->trace = trace;
  sub->add_option("--seed", settings->seed,
                  "Seed of the first run; run i uses seed + i")
      ->required();
  if constexpr (takes_n_0<Model>) {
    sub->add_option("--n_0", settings->n_0, "Initial number of vertices")
        ->required();
  }
  sub->add_option("--m_0", settings->m_0, "Edges added by each new vertex")
      ->required();
  sub->add_option("--t_max", settings->t_max, "Number of frames to simulate")
      ->required();
  sub->add_option("--runs", settings->runs, "Number of independent runs")
      ->required()
      ->check(CLI::PositiveNumber);
  sub->add_option("--arrival_times", settings->arrival_times,
                  "Vertices whose degree is traced: arrival frames (1 to "
                  "t_max) for growing "
                  "models, vertex indices (below n_0) for fixed-size models")
      ->required();

  sub->callback([name, settings, &threads, output_dir] {
    run_model<Model>(name, *settings, threads, output_dir);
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
  app.allow_config_extras(CLI::config_extras_mode::error);
  app.require_subcommand(1);

  const fs::path output_dir = fs::path("output") / timestamp_now();
  add_model<BarabasiAlbertModel>(app, "barabasi_albert",
                                 "Barabasi-Albert preferential attachment",
                                 threads, output_dir, TraceMode::ArrivalFrames);
  add_model<GrowthRandomAttachmentModel>(
      app, "growth_random_attachment", "Growth with uniform random attachment",
      threads, output_dir, TraceMode::ArrivalFrames);
  add_model<NoGrowthPreferentialAttachmentModel>(
      app, "no_growth_preferential_attachment",
      "Preferential attachment without vertex growth", threads, output_dir,
      TraceMode::VertexIndices);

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
