# CSN-Lab6

## Graph Generation

Written in C++, built with CMake, Ninja, and `vcpkg` (for `CLI11`).

### Prerequisites

- C++20 compiler (`g++` or `clang++`)
- `cmake` (>= 3.25) and `ninja`
- [`vcpkg`](https://github.com/microsoft/vcpkg) with `VCPKG_ROOT` set in your environment:

  ```bash
  export VCPKG_ROOT="$HOME/vcpkg"
  ```

### Setup & Build

1. Configure the project (automatically installs the dependencies into `build/vcpkg_installed/`):

   ```bash
   cmake --preset default
   ```

2. Build the executable:

   ```bash
   cmake --build --preset default
   ```

### Run

```bash
./build/app --config config/small.toml
```

Run `./build/app --help` for usage. Settings can also be given on the command line, for example:

```bash
./build/app --threads 4 --config config/small.toml
./build/app --config config/small.toml barabasi_albert --seed 1 --n_0 5 --m_0 3 --t_max 1000 --runs 10
```

### Configuration

The simulation is described by a TOML file. Top-level `threads` sets the number of worker threads (optional, defaults to the number of hardware threads). Each `[section]` is a model, and its name selects the model. See [`config/small.toml`](config/small.toml):

```toml
threads = 4              # optional

[barabasi_albert]
seed = 42                # run i uses seed + i
m_0 = 3                  # edges added by each new vertex
t_max = 10000            # number of frames to simulate
runs = 10                # independent runs of this model
arrival_times = [1, 10, 100, 1000]  # arrival frames (1 to t_max) of the traced vertices

[no_growth_preferential_attachment]
seed = 42
n_0 = 10000              # number of vertices (fixed for this model)
m_0 = 3
t_max = 10000
runs = 10
arrival_times = [1, 10, 100, 1000]  # vertex indices (below n_0) of the traced vertices
```

The growing models start from a complete graph on `m_0 + 1` vertices, so they take no `n_0`. The fixed-size model takes `n_0`.

Available models:

- `barabasi_albert`: each new vertex connects to `m_0` existing vertices chosen with probability proportional to their degree (preferential attachment).
- `growth_random_attachment`: each new vertex connects to `m_0` distinct existing vertices chosen uniformly at random.
- `no_growth_preferential_attachment`: the number of vertices stays at `n_0`. Each frame picks one vertex uniformly at random, then connects it to `m_0` vertices it is not yet connected to, chosen with probability proportional to their degree plus one.

### Outputs

Each run writes its results to `output/<timestamp>/` in the directory the program is run from. The timestamp is the start time of the run, so several models share one folder. For each model `<name>` there are:

- `<name>_degree_sequence.csv`: the degrees of all vertices at `t_max`, sorted from highest to lowest within each run. The header holds the ranks `1, 2, ..., n`, where `n` is the number of vertices, so column `k` is the `k`-th largest degree.
- `<name>_arrival_<k>.csv`, one file per entry of `arrival_times`:
  - For the growing models, `k` is an arrival frame: the degree of the vertex that arrived at frame `k`, from that frame to `t_max`. The vertex that arrives at frame `t` has index `m_0 + t`.
  - For the no-growth model, `k` is a vertex index: the degree of vertex `k` at every frame from 1 to `t_max`.

  The header holds the frames the series covers.

In every file, each row is one run. Run `i` uses seed `seed + i`, so row `i` is run `i`.
