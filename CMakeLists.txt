cmake_minimum_required(VERSION 3.25)
project(CSN-Lab6 CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

find_package(CLI11 CONFIG REQUIRED)

add_executable(app
  src/graph_generation/main.cpp
  src/graph_generation/utils/weighted_sampler.cpp
  src/graph_generation/models/base.cpp
  src/graph_generation/models/barabasi_albert_model.cpp
  src/graph_generation/models/growth_random_attachment_model.cpp
  src/graph_generation/models/no_growth_preferential_attachment_model.cpp
)
target_include_directories(app PRIVATE include)
target_link_libraries(app PRIVATE CLI11::CLI11)
