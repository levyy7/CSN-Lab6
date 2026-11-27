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
./build/app --config examples/models.toml
```

Run `./build/app --help` for usage. Settings can also be given on the command line, for example:

```bash
./build/app --threads 4 --config examples/models.toml
./build/app --config examples/models.toml barabasi_albert --seed 1 --n_0 5 --m_0 3 --t_max 1000 --runs 10
```

### Configuration

The simulation is described by a TOML file. Top-level `threads` sets the number of worker threads (optional, defaults to the number of hardware threads). Each `[section]` is a model, and its name selects the model. See [`examples/models.toml`](examples/models.toml):

```toml
threads = 4              # optional

[barabasi_albert]
seed = 42                # run i uses seed + i
n_0 = 5                  # initial number of vertices
m_0 = 3                  # edges added by each new vertex
t_max = 10000            # number of frames to simulate
runs = 10                # independent runs of this model
```

Available models: `barabasi_albert`.
