# CSN-Lab6

## Graph Generation

Written in C++, built with CMake, Ninja, and `vcpkg` using `igraph`.

### Prerequisites

- C++20 compiler (`g++` or `clang++`)
- `cmake` (>= 3.25) and `ninja`
- [`vcpkg`](https://github.com/microsoft/vcpkg) with `VCPKG_ROOT` set in your environment:

  ```bash
  export VCPKG_ROOT="$HOME/vcpkg"
  ```

### Setup & Build

1. Configure the project (automatically installs `igraph` into `build/vcpkg_installed/`):

   ```bash
   cmake --preset default
   ```

2. Build the executable:

   ```bash
   cmake --build --preset default
   ```

### Run

```bash
./build/app
```
