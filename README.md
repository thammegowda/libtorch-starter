# LibTorch Starter Project

A minimal C++ starter project that builds and statically links LibTorch from source.

Why build from source instead of using the prebuilt packages (https://pytorch.org/get-started/locally/)? Two main reasons:

1. **Static Linking**  
    Prebuilt LibTorch distributions ship shared libraries with dynamic dependencies. That limits portability: a binary built on one machine may not run elsewhere unless the environment matches. Static linking produces a mostly self-contained executable that you can copy to similar Linux x86_64 systems. This also aids archival (within OS/arch constraints).

2. **Source Modification**  
    Building from source (added as a git submodule) makes it easy to patch or extend LibTorch when needed. Some adjustments are often required for specialized workflows.

## Status

✅ CPU-only builds (static & dynamic)  
✅ CUDA build configured (Volta/Ampere)  
✅ Flexible linking modes for development and production  
🚧 Pending: Cross-compilation (e.g. build on linux-amd64 for linux-aarch64)

## Setup

Clone with submodules:

```bash
git clone <your-repo-url>
cd libtorch-starter
git submodule update --init --recursive
```

If already cloned without submodules:

```bash
git submodule update --init --recursive
```

Note: Initializing submodules downloads 2–3GB.

## Building the Project

Ubuntu setup:

```bash
# Find latest gcc
GCC_VER=$(apt list 2>/dev/null | grep -E "^gcc-[0-9]+/" | cut -f1 -d/ | cut -f2 -d- | sort -nr | head -1)
echo "Latest GCC version: $GCC_VER"
sudo apt install -y g{cc,++}-$GCC_VER ninja-build build-essential
pip install "cmake<4"  # Latest 3.x CMake

# For CUDA builds: install CUDA Toolkit (see NVIDIA archive)
```

### Linking Modes

This project supports two linking modes, controlled by the `LIBTORCH_LINK_TYPE` CMake option:

- **SHARED (Dynamic)** - Default for fast development
  - Faster compilation and linking
  - Smaller binaries (~2-10MB)
  - Requires LibTorch shared libraries at runtime
  - Ideal for iterative development

- **STATIC** - For production and distribution
  - Slower compilation (first build)
  - Larger binaries (~159MB CPU, ~2.2GB CUDA)
  - Self-contained, no runtime dependencies
  - Portable across similar systems

### CPU-Only Build

**Dynamic linking (recommended for development):**
```bash
cmake -GNinja -Bbuild-dynamic
cmake --build build-dynamic -j
```

**Static linking (for production/distribution):**
```bash
cmake -GNinja -Bbuild-static -DLIBTORCH_LINK_TYPE=STATIC
cmake --build build-static -j
```

Inspect the resulting binary:
```bash
# Dynamic build
du -sh build-dynamic/bin/libtorch-starter
ldd build-dynamic/bin/libtorch-starter  # Shows shared library dependencies

# Static build  
du -sh build-static/bin/libtorch-starter
ldd build-static/bin/libtorch-starter   # Minimal dependencies
```

### CUDA Build

PyTorch upstream does not fully support static linking of CUDA libs; a local patch is applied (copy `cmake/cuda.cmake` over `libs/pytorch/cmake/public/cuda.cmake`).

**Dynamic linking (faster iteration):**
```bash
cmake -GNinja -Bbuild-cuda-dynamic -DUSE_CUDA=ON
cmake --build build-cuda-dynamic -j
```

**Static linking (for deployment):**
```bash
cmake -GNinja -Bbuild-cuda-static -DUSE_CUDA=ON -DLIBTORCH_LINK_TYPE=STATIC
cmake --build build-cuda-static -j
```

**CUDA Configuration**:
- Targets: Volta (7.0), Ampere (8.0, 8.6)
- Requires CUDA Toolkit 11.0+ and cuDNN

**Build Notes**:
- First build: 30–60+ minutes (depends on core count)
- Incremental rebuilds: seconds to minutes (dynamic is faster)
- Use `-j` for all cores; reduce with `-j2` / `-j4` if memory constrained
- Dynamic builds are significantly faster for development

## Running

**Dynamic builds:**
```bash
# Dynamic builds need shared libraries in LD_LIBRARY_PATH
export LD_LIBRARY_PATH=$PWD/build-dynamic/lib:$LD_LIBRARY_PATH
./build-dynamic/bin/libtorch-starter
```

**Static builds:**
```bash
# Static builds are self-contained
./build-static/bin/libtorch-starter
```

## Configuration

**Linking Mode:**
- `LIBTORCH_LINK_TYPE=SHARED` (default) - Dynamic linking for fast development
- `LIBTORCH_LINK_TYPE=STATIC` - Static linking for production/distribution

**Other Options (CPU-only defaults):**
- CUDA disabled (enable with `-DUSE_CUDA=ON`)
- Optional backends disabled (MKL-DNN, NNPACK, FBGEMM, etc.)
- Python bindings off (`BUILD_PYTHON=OFF`)
- Tests off (`BUILD_TEST=OFF`)
- Distributed training off (`USE_DISTRIBUTED=OFF`)

When `-DUSE_CUDA=ON`, only Volta and Ampere architectures are targeted. Edit `CMakeLists.txt` to adjust.

**Recommended Workflow:**
1. **Development**: Use dynamic linking (`LIBTORCH_LINK_TYPE=SHARED`)
   - Much faster compile times
   - Quick iteration on code changes
   - Easier debugging
   
2. **Production**: Use static linking (`LIBTORCH_LINK_TYPE=STATIC`)
   - Self-contained binary
   - Easier deployment
   - No shared library version conflicts

## Project Structure

```
libtorch-starter/
├── CMakeLists.txt
├── README.md
├── src/
│   └── main.cpp
└── libs/
     └── pytorch/   # PyTorch source (submodule)
```

## Troubleshooting

### Compiler not found
Install toolchain:
- Ubuntu/Debian: `sudo apt-get install build-essential cmake`

### Out of memory
Lower parallelism:
```bash
cmake --build . -j2
```

## Next Steps

Apache License 2.0.

- Edit `src/main.cpp` to explore LibTorch
- Add more sources under `src/`
- Reference C++ API docs: https://pytorch.org/cppdocs/
- Implement custom models in C++

## Acknowledgements

Developed with coding assistants in VS Code.

