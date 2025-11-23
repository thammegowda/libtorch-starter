cmake_minimum_required(VERSION 3.18 FATAL_ERROR)
project(libtorch-starter)

# Set C++ standard
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# ============================================================================
# Linking Configuration
# ============================================================================
# Choose linking mode: SHARED (dynamic, fast iteration) or STATIC (portable, production)
set(LIBTORCH_LINK_TYPE "SHARED" CACHE STRING "LibTorch linking type (SHARED or STATIC)")
set_property(CACHE LIBTORCH_LINK_TYPE PROPERTY STRINGS "SHARED" "STATIC")

if(NOT LIBTORCH_LINK_TYPE MATCHES "^(SHARED|STATIC)$")
    message(FATAL_ERROR "LIBTORCH_LINK_TYPE must be either SHARED or STATIC, got: ${LIBTORCH_LINK_TYPE}")
endif()

message(STATUS "LibTorch linking mode: ${LIBTORCH_LINK_TYPE}")

# Include linking configuration module
include(${CMAKE_CURRENT_SOURCE_DIR}/cmake/linking.cmake)


# Build type
if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Release)
endif()

# Optimization flags based on build type
if(CMAKE_BUILD_TYPE STREQUAL "Release")
    # Speed optimization: -O3 for maximum performance
    # Removed -march=native to allow cross-compilation and generic builds
    set(CMAKE_CXX_FLAGS_RELEASE "${CMAKE_CXX_FLAGS_RELEASE} -O3")
    
    # For static builds: additional optimizations for size reduction
    if(LIBTORCH_LINK_TYPE STREQUAL "STATIC")
        set(CMAKE_CXX_FLAGS_RELEASE "${CMAKE_CXX_FLAGS_RELEASE} -ffunction-sections -fdata-sections")
    endif()
elseif(CMAKE_BUILD_TYPE STREQUAL "MinSizeRel")
    # Minimum size optimization
    set(CMAKE_CXX_FLAGS_MINSIZEREL "${CMAKE_CXX_FLAGS_MINSIZEREL} -Os")
    
    if(LIBTORCH_LINK_TYPE STREQUAL "STATIC")
        set(CMAKE_CXX_FLAGS_MINSIZEREL "${CMAKE_CXX_FLAGS_MINSIZEREL} -ffunction-sections -fdata-sections")
    endif()
endif()

# ============================================================================
# PyTorch Build Configuration
# ============================================================================
# Configure LibTorch to build as shared or static libraries
if(LIBTORCH_LINK_TYPE STREQUAL "SHARED")
    set(BUILD_SHARED_LIBS ON CACHE BOOL "Build shared libraries" FORCE)
elseif(LIBTORCH_LINK_TYPE STREQUAL "STATIC")
    set(BUILD_SHARED_LIBS OFF CACHE BOOL "Build shared libraries" FORCE)
endif()

# NUMA support: disable for static builds to prevent dynamic linking issues
if(LIBTORCH_LINK_TYPE STREQUAL "STATIC")
    set(USE_NUMA OFF CACHE BOOL "Disable PyTorch NUMA detection for static linking" FORCE)
else()
    # For dynamic builds, NUMA can be used if available
    set(USE_NUMA ON CACHE BOOL "Enable PyTorch NUMA detection for dynamic linking" FORCE)
endif()

# CUDA support (can be enabled via -DUSE_CUDA=ON)
option(USE_CUDA "Use CUDA" OFF)
if(USE_CUDA)
    if(LIBTORCH_LINK_TYPE STREQUAL "STATIC")
        message(STATUS "CUDA support enabled with static linking")
    else()
        message(STATUS "CUDA support enabled with dynamic linking")
    endif()
    
    set(USE_CUDNN ON CACHE BOOL "Use CUDNN" FORCE)
    # Restrict to Volta (7.0) and Ampere (8.0, 8.6) architectures to reduce build time and size
    set(TORCH_CUDA_ARCH_LIST "7.0;8.0;8.6" CACHE STRING "CUDA architectures" FORCE)
    # Disable flash attention and memory efficient attention to avoid build complexity
    set(USE_FLASH_ATTENTION OFF CACHE BOOL "Use Flash Attention" FORCE)
    set(USE_MEM_EFF_ATTENTION OFF CACHE BOOL "Use Memory Efficient Attention" FORCE)
    
    # CUDA linking mode depends on LIBTORCH_LINK_TYPE
    if(LIBTORCH_LINK_TYPE STREQUAL "STATIC")
        set(CUDA_USE_STATIC_CUDA_RUNTIME ON CACHE BOOL "Use static CUDA runtime" FORCE)
        set(CAFFE2_STATIC_LINK_CUDA ON CACHE BOOL "Statically link CUDA" FORCE)
        set(CAFFE2_USE_CUDNN ON CACHE BOOL "Use cuDNN" FORCE)
        set(USE_STATIC_CUDNN ON CACHE BOOL "Use static cuDNN" FORCE)
    else()
        set(CUDA_USE_STATIC_CUDA_RUNTIME OFF CACHE BOOL "Use dynamic CUDA runtime" FORCE)
        set(CAFFE2_STATIC_LINK_CUDA OFF CACHE BOOL "Dynamically link CUDA" FORCE)
        set(CAFFE2_USE_CUDNN ON CACHE BOOL "Use cuDNN" FORCE)
        set(USE_STATIC_CUDNN OFF CACHE BOOL "Use dynamic cuDNN" FORCE)
    endif()
else()
    set(USE_CUDA OFF CACHE BOOL "Use CUDA" FORCE)
    set(USE_CUDNN OFF CACHE BOOL "Use CUDNN" FORCE)
endif()

set(USE_ROCM OFF CACHE BOOL "Use ROCm" FORCE)
set(USE_MPS OFF CACHE BOOL "Use MPS" FORCE)
set(USE_DISTRIBUTED OFF CACHE BOOL "Use distributed" FORCE)
set(USE_MKLDNN OFF CACHE BOOL "Use MKLDNN" FORCE)
set(USE_NNPACK OFF CACHE BOOL "Use NNPACK" FORCE)
set(USE_OPENMP OFF CACHE BOOL "Use OpenMP" FORCE)
set(BUILD_PYTHON OFF CACHE BOOL "Build Python bindings" FORCE)
set(BUILD_TEST OFF CACHE BOOL "Build tests" FORCE)
set(BUILD_CAFFE2 OFF CACHE BOOL "Build Caffe2" FORCE)
set(USE_FBGEMM OFF CACHE BOOL "Use FBGEMM" FORCE)
set(USE_KINETO OFF CACHE BOOL "Use Kineto" FORCE)
set(USE_OBSERVERS OFF CACHE BOOL "Use observers" FORCE)
set(BUILD_CUSTOM_PROTOBUF OFF CACHE BOOL "Build custom protobuf" FORCE)

# Additional minimal build options for size reduction
set(USE_XNNPACK OFF CACHE BOOL "Use XNNPACK" FORCE)
set(USE_QNNPACK OFF CACHE BOOL "Use QNNPACK" FORCE)
set(USE_PYTORCH_QNNPACK OFF CACHE BOOL "Use PyTorch QNNPACK" FORCE)
set(USE_NUMPY OFF CACHE BOOL "Use NumPy" FORCE)
set(USE_TBB OFF CACHE BOOL "Use TBB" FORCE)
set(USE_SLEEF OFF CACHE BOOL "Use SLEEF" FORCE)
set(ATEN_NO_TEST ON CACHE BOOL "Disable ATen tests" FORCE)

# Define CAFFE2_PERF_WITH_AVX2 as a compile definition before including PyTorch
# This is required when AVX2 is enabled by the compiler (e.g. -march=native or default)
add_definitions(-DCAFFE2_PERF_WITH_AVX2)

# ============================================================================
# CUDA Static Library Configuration (for static builds only)
# ============================================================================
# For CUDA static builds, find static libraries BEFORE adding PyTorch subdirectory
configure_cuda_static_libraries()

# Add PyTorch source directory
add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/libs/pytorch)

# Workaround for PyTorch build system race condition with CUDA builds:
# PyTorch generates headers in build/torch/headeronly/ but the include path expects them
# at build/libs/pytorch/torch/headeronly/. Create a symlink to bridge the gap.
# This must happen after PyTorch's subdirectory is added but before compilation starts.
if(USE_CUDA)
    set(TORCH_HEADERONLY_SRC "${CMAKE_BINARY_DIR}/torch/headeronly")
    set(TORCH_HEADERONLY_LINK "${CMAKE_BINARY_DIR}/libs/pytorch/torch/headeronly")
    
    # Remove any existing directory/link to avoid conflicts
    file(REMOVE_RECURSE "${TORCH_HEADERONLY_LINK}")
    
    # Create the parent directory if it doesn't exist
    file(MAKE_DIRECTORY "${CMAKE_BINARY_DIR}/libs/pytorch/torch")
    
    # Create symlink pointing to the actual generated headers location
    # Note: CMAKE_CREATE_SYMLINK doesn't work reliably across platforms for directories,
    # so we use execute_process with ln on Unix-like systems
    if(UNIX)
        execute_process(
            COMMAND ${CMAKE_COMMAND} -E create_symlink
                "${CMAKE_BINARY_DIR}/torch/headeronly"
                "${TORCH_HEADERONLY_LINK}"
            RESULT_VARIABLE SYMLINK_RESULT
        )
        if(NOT SYMLINK_RESULT EQUAL 0)
            message(WARNING "Failed to create symlink for PyTorch headers. Build may fail.")
        else()
            message(STATUS "Created symlink: ${TORCH_HEADERONLY_LINK} -> ${TORCH_HEADERONLY_SRC}")
        endif()
    endif()
    
    # Create a custom target to ensure header generation happens before any compilation
    # This prevents race conditions where files try to include headers before they're generated
    add_custom_target(ensure_torch_headers ALL
        DEPENDS generate-torch-sources headers headeronly
        COMMENT "Ensuring PyTorch headers are generated before compilation"
    )
endif()




# Add executable
add_executable(libtorch-starter src/main.cpp)

# For CUDA builds, ensure headers are generated before compiling our executable
if(USE_CUDA)
    add_dependencies(libtorch-starter ensure_torch_headers)
endif()

# Include directories from PyTorch build
target_include_directories(libtorch-starter PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/libs/pytorch
    ${CMAKE_CURRENT_SOURCE_DIR}/libs/pytorch/torch/csrc/api/include
    ${CMAKE_BINARY_DIR}/aten/src
    ${CMAKE_CURRENT_SOURCE_DIR}/libs/pytorch/aten/src
    ${CMAKE_BINARY_DIR}
    ${CMAKE_BINARY_DIR}/caffe2/aten/src
    ${CMAKE_BINARY_DIR}/torch  # For generated headers like cmake_macros.h
)

# Link against LibTorch
target_link_libraries(libtorch-starter PRIVATE torch)

# Link static CUDA libraries (for static builds only)
if(USE_CUDA AND LIBTORCH_LINK_TYPE STREQUAL "STATIC" AND EXT_STATIC_LIBS)
    target_link_libraries(libtorch-starter PRIVATE ${EXT_STATIC_LIBS})
endif()

# Set output directory
set_target_properties(libtorch-starter PROPERTIES
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
)

# Apply linking configuration (static or dynamic)
configure_libtorch_linking(libtorch-starter)
