# Linking Configuration Module
# Handles static vs dynamic linking setup for LibTorch

# Apply linking configuration based on LIBTORCH_LINK_TYPE
function(configure_libtorch_linking TARGET_NAME)
    if(LIBTORCH_LINK_TYPE STREQUAL "STATIC")
        message(STATUS "Configuring STATIC linking for ${TARGET_NAME}")
        
        # Static linking requires large memory model for huge binaries
        target_compile_options(${TARGET_NAME} PRIVATE -mcmodel=large)
        target_link_options(${TARGET_NAME} PRIVATE -mcmodel=large)
        
        # Static link C++ runtime
        target_link_options(${TARGET_NAME} PRIVATE 
            -static-libgcc
            -static-libstdc++
        )
        
        # Optimization: remove unused sections and strip symbols
        target_link_options(${TARGET_NAME} PRIVATE
            -Wl,--gc-sections
            -Wl,--strip-all
            -no-pie
            -Wl,--no-relax
        )
        
        # Override PyTorch's dynamic gcc_s with static version
        target_link_options(${TARGET_NAME} PRIVATE 
            "LINKER:--push-state,--as-needed"
            "LINKER:--static"
            "LINKER:-lgcc"
            "LINKER:-lgcc_eh"
            "LINKER:--pop-state"
        )
        
        # Link static libnuma AFTER torch to override PyTorch's dynamic version
        find_library(NUMA_STATIC_LIB NAMES libnuma.a PATHS /usr/lib/x86_64-linux-gnu /usr/lib64 /usr/lib)
        if(NUMA_STATIC_LIB)
            message(STATUS "Found static libnuma: ${NUMA_STATIC_LIB}")
            target_link_libraries(${TARGET_NAME} PRIVATE ${NUMA_STATIC_LIB})
        else()
            message(WARNING "Static libnuma not found. Install with: sudo apt install libnuma-dev")
        endif()
        
    elseif(LIBTORCH_LINK_TYPE STREQUAL "SHARED")
        message(STATUS "Configuring SHARED (dynamic) linking for ${TARGET_NAME}")
        
        # Dynamic linking: much simpler, rely on system libraries
        # No special flags needed - CMake defaults work well
        
        # Optional: Set RPATH for finding shared libraries
        set_target_properties(${TARGET_NAME} PROPERTIES
            INSTALL_RPATH_USE_LINK_PATH TRUE
            BUILD_WITH_INSTALL_RPATH FALSE
        )
        
    else()
        message(FATAL_ERROR "Invalid LIBTORCH_LINK_TYPE: ${LIBTORCH_LINK_TYPE}. Must be STATIC or SHARED.")
    endif()
endfunction()

# Configure CUDA static libraries for static linking
# This must be called BEFORE add_subdirectory(pytorch) so the variables
# are available to PyTorch's cmake/cuda.cmake
macro(configure_cuda_static_libraries)
    if(NOT USE_CUDA OR NOT LIBTORCH_LINK_TYPE STREQUAL "STATIC")
        return()
    endif()
    
    message(STATUS "Configuring static CUDA libraries")
    
    # Find CUDA toolkit to get library paths
    find_package(CUDAToolkit REQUIRED)
    
    # Define CUDA libraries to find (automatically adds _static suffix except for special cases)
    set(CUDA_STATIC_LIBS
        "cudart"
        "culibos"
        "cudnn_ops"
        "cudnn_cnn"
        "cudnn_engines_runtime_compiled"
        "cudnn_engines_precompiled"
        "cublas"
        "cublasLt"
        "cusparse"
        "cufft"
        "curand"
        "cusolver"
        "cusolver_lapack"
        "cusolver_metis"
        "nvJitLink"
    )
    
    # Initialize list for external static libraries
    set(EXT_STATIC_LIBS "")
    
    # Start linker group to resolve circular dependencies between static libraries
    list(APPEND EXT_STATIC_LIBS "-Wl,--start-group")
    
    # Find all libraries (force static by specifying .a extension)
    foreach(LIBNAME ${CUDA_STATIC_LIBS})
        # Most libraries have _static suffix, except culibos which is already static
        if(LIBNAME STREQUAL "culibos")
            set(LIBNAME_FULL "${LIBNAME}")
        else()
            set(LIBNAME_FULL "${LIBNAME}_static")
        endif()
        
        # Set search hints - cuDNN may be in /usr/lib/x86_64-linux-gnu
        set(LIB_HINTS ${CUDAToolkit_LIBRARY_DIR})
        if(LIBNAME_FULL MATCHES "^cudnn")
            list(APPEND LIB_HINTS /usr/lib/x86_64-linux-gnu)
        endif()

        # Search for the .a file explicitly to ensure we get static version
        find_library(${LIBNAME_FULL} NAMES lib${LIBNAME_FULL}.a HINTS ${LIB_HINTS})
        
        # Add library if found
        if(${LIBNAME_FULL})
            list(APPEND EXT_STATIC_LIBS ${${LIBNAME_FULL}})
            message(STATUS "Static link: ${LIBNAME_FULL}")
            
            # Export individual library variables for PyTorch's cmake/cuda.cmake
            # Convert library name to uppercase for variable name
            string(TOUPPER ${LIBNAME} LIBNAME_UPPER)
            set(${LIBNAME_UPPER}_STATIC ${${LIBNAME_FULL}} CACHE FILEPATH "Static ${LIBNAME} library" FORCE)
        endif()
    endforeach()
    
    # End linker group
    list(APPEND EXT_STATIC_LIBS "-Wl,--end-group")
    
    # Find zlib and nvrtc (needed by cuDNN graph) and add to CUDA static libs
    find_library(ZLIB_STATIC_LIB libz.a)
    if(ZLIB_STATIC_LIB)
        message(STATUS "Found static zlib: ${ZLIB_STATIC_LIB}")
        list(APPEND EXT_STATIC_LIBS ${ZLIB_STATIC_LIB})
    endif()
    
    find_library(NVRTC_LIB libnvrtc.so PATHS ${CUDA_TOOLKIT_ROOT_DIR}/lib64 /usr/local/cuda/lib64)
    if(NVRTC_LIB)
        message(STATUS "Found nvrtc: ${NVRTC_LIB}")
        list(APPEND EXT_STATIC_LIBS ${NVRTC_LIB})
    endif()
    
    list(APPEND EXT_STATIC_LIBS dl)  # dynamic linking loader
    
    # Note: EXT_STATIC_LIBS is now set in the calling scope because we use macro instead of function
endmacro()
