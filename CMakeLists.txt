cmake_minimum_required(VERSION 3.25)
project(CSN-Lab6 CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

find_package(igraph REQUIRED)

add_executable(app src/graph_generation/main.cpp)
target_link_libraries(app PRIVATE igraph::igraph)
