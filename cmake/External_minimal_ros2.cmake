# External_minimal_ros2.cmake
# Orchestrates the topological build of all minimal ROS 2 packages into CMAKE_INSTALL_PREFIX

find_package(Python3 COMPONENTS Interpreter REQUIRED)

set(MINIMAL_PREFIX_PATH "${CMAKE_INSTALL_PREFIX}")
if(MINIMAL_ROS2_BUILD_DEPS)
  list(APPEND MINIMAL_PREFIX_PATH
    "${CMAKE_INSTALL_PREFIX}/cmake"
    "${CMAKE_INSTALL_PREFIX}/share/eigen3/cmake"
  )
elseif(APPLE)
  if(EXISTS "/opt/homebrew")
    list(APPEND MINIMAL_PREFIX_PATH "/opt/homebrew")
  elseif(EXISTS "/usr/local")
    list(APPEND MINIMAL_PREFIX_PATH "/usr/local")
  endif()
endif()

if(WIN32)
  list(APPEND MINIMAL_PREFIX_PATH "${MINIMAL_ROS2_VENV_DIR}/Lib/site-packages/pybind11")
else()
  list(APPEND MINIMAL_PREFIX_PATH
    "${MINIMAL_ROS2_VENV_DIR}/lib/python${Python3_VERSION_MAJOR}.${Python3_VERSION_MINOR}/site-packages/pybind11"
  )
endif()

file(GLOB _PYBIND11_PREFIXES
  "${MINIMAL_ROS2_VENV_DIR}/lib/python*/site-packages/pybind11"
  "${MINIMAL_ROS2_VENV_DIR}/Lib/site-packages/pybind11"
)
foreach(_p ${_PYBIND11_PREFIXES})
  list(APPEND MINIMAL_PREFIX_PATH "${_p}" "${_p}/share/cmake/pybind11")
endforeach()

# Vendor packages (e.g. console_bridge_vendor) install external libraries into <prefix>/opt/<vendor_pkg>
list(APPEND MINIMAL_PREFIX_PATH
  "${CMAKE_INSTALL_PREFIX}/opt/console_bridge_vendor"
  "${CMAKE_INSTALL_PREFIX}/opt/spdlog_vendor"
)
if(WIN32)
  list(APPEND MINIMAL_PREFIX_PATH
    "${CMAKE_INSTALL_PREFIX}/opt/console_bridge_vendor/CMake"
  )
endif()

list(REMOVE_DUPLICATES MINIMAL_PREFIX_PATH)

string(REPLACE ";" "\\;" MINIMAL_PREFIX_ESCAPED "${MINIMAL_PREFIX_PATH}")
set(EXTRA_CMAKE_ARGS
  "-DCMAKE_PREFIX_PATH=${MINIMAL_PREFIX_ESCAPED}"
  "-DCMAKE_POLICY_VERSION_MINIMUM=3.5"
)
if(MINIMAL_ROS2_BUILD_DEPS)
  list(APPEND EXTRA_CMAKE_ARGS
    "-DFORCE_BUILD_VENDOR_PKG=ON"
    "-DSPDLOG_FMT_EXTERNAL=OFF"
    "-Dyaml_DIR=${CMAKE_INSTALL_PREFIX}/cmake"
    "-DEigen3_DIR=${CMAKE_INSTALL_PREFIX}/share/eigen3/cmake"
    "-DEIGEN3_INCLUDE_DIR=${CMAKE_INSTALL_PREFIX}/include/eigen3"
  )
endif()
if(NOT CYCLONEDDS_ENABLE_SSL)
  list(APPEND EXTRA_CMAKE_ARGS
    "-DENABLE_SSL=OFF"
    "-DENABLE_SECURITY=OFF"
  )
endif()
if(NOT WIN32)
  list(APPEND EXTRA_CMAKE_ARGS
    "-DCMAKE_INSTALL_RPATH_USE_LINK_PATH=TRUE"
    "-DCMAKE_POSITION_INDEPENDENT_CODE=ON"
  )
endif()
if(APPLE)
  list(APPEND EXTRA_CMAKE_ARGS "-DCMAKE_INSTALL_RPATH=@loader_path/../../..;@loader_path/..;@loader_path;@loader_path/../opt/spdlog_vendor/lib;@loader_path/../opt/console_bridge_vendor/lib")
elseif(UNIX)
  # Disable LTTng tracing on Linux (matches macOS/Windows defaults and avoids
  # requiring system liblttng-ust-dev for self-contained builds).
  list(APPEND EXTRA_CMAKE_ARGS
    "-DCMAKE_INSTALL_RPATH=$ORIGIN/../../..:$ORIGIN/..:$ORIGIN:$ORIGIN/../opt/spdlog_vendor/lib:$ORIGIN/../opt/console_bridge_vendor/lib"
    "-DTRACETOOLS_DISABLED=ON"
    "-DTRACETOOLS_STATUS_CHECKING_TOOL=OFF"
  )
endif()
if(CMAKE_TOOLCHAIN_FILE)
  list(APPEND EXTRA_CMAKE_ARGS "-DCMAKE_TOOLCHAIN_FILE=${CMAKE_TOOLCHAIN_FILE}")
endif()

set(COLCON_ENV_CMD ${CMAKE_COMMAND} -E env)
file(TO_NATIVE_PATH "${BUILD_VENV_BIN_DIR}" _native_venv_bin)
list(APPEND COLCON_ENV_CMD
  "CMAKE_POLICY_VERSION_MINIMUM=3.5"
  "--modify" "PATH=path_list_prepend:${_native_venv_bin}"
)

if(WIN32)
  if(DEFINED ENV{VisualStudioVersion})
    set(_vs_ver "$ENV{VisualStudioVersion}")
  elseif(CMAKE_GENERATOR MATCHES "Visual Studio 18")
    set(_vs_ver "18.0")
  elseif(CMAKE_GENERATOR MATCHES "Visual Studio 17")
    set(_vs_ver "17.0")
  elseif(CMAKE_GENERATOR MATCHES "Visual Studio 16")
    set(_vs_ver "16.0")
  elseif(MSVC_VERSION GREATER_EQUAL 1940)
    set(_vs_ver "18.0")
  elseif(MSVC_VERSION GREATER_EQUAL 1930)
    set(_vs_ver "17.0")
  elseif(MSVC_VERSION GREATER_EQUAL 1920)
    set(_vs_ver "16.0")
  else()
    set(_vs_ver "18.0")
  endif()
  file(TO_NATIVE_PATH "${CMAKE_INSTALL_PREFIX}/Lib/site-packages" _native_site_packages)
  list(APPEND COLCON_ENV_CMD "VisualStudioVersion=${_vs_ver}")
  list(APPEND COLCON_ENV_CMD "--modify" "PYTHONPATH=path_list_prepend:${_native_site_packages}")
endif()
list(APPEND COLCON_ENV_CMD "--")

# Packages ignored (test fixtures and optional plugins)
set(PACKAGES_TO_IGNORE
  orocos_kdl
  python_orocos_kdl
  tf2_bullet
  tf2_kdl
  tf2_eigen_kdl
  rosidl_buffer_backend_registry
  test_msgs
  test_rmw_implementation
  test_tf2
  rosidl_typesupport_tests
  rosidl_typesupport_introspection_tests
  rosidl_generator_tests
  test_tracetools
  test_tracetools_launch
  test_ros2trace
  examples_tf2_py
  lttngpy
  # Ignore non-interface rosbag2 packages
  lz4_cmake_module
  mcap_vendor
  ros2bag
  rosbag2
  rosbag2_compression
  rosbag2_compression_zstd
  rosbag2_cpp
  rosbag2_examples_cpp
  rosbag2_examples_py
  rosbag2_performance_benchmarking
  rosbag2_performance_benchmarking_msgs
  rosbag2_py
  rosbag2_storage
  rosbag2_storage_default_plugins
  rosbag2_storage_mcap
  rosbag2_storage_sqlite3
  rosbag2_test_common
  rosbag2_test_msgdefs
  rosbag2_tests
  rosbag2_transport
  zstd_cmake_module
)

include(ProcessorCount)
ProcessorCount(NCORES)
if(NCORES EQUAL 0)
  set(NCORES 4)
endif()

set(_minimal_ros2_deps python_build_env orocos_kdl)
if(MINIMAL_ROS2_BUILD_DEPS)
  list(APPEND _minimal_ros2_deps eigen3 libyaml)
endif()

add_custom_target(minimal_ros2_packages ALL
  COMMAND ${COLCON_ENV_CMD} "${BUILD_COLCON_EXECUTABLE}" build
    --base-paths "${CMAKE_SOURCE_DIR}/src"
    --merge-install
    --install-base "${CMAKE_INSTALL_PREFIX}"
    --parallel-workers ${NCORES}
    --packages-ignore ${PACKAGES_TO_IGNORE}
    --cmake-args
      -DCMAKE_BUILD_TYPE=${CMAKE_BUILD_TYPE}
      -DPython3_EXECUTABLE=${BUILD_PYTHON_EXECUTABLE}
      -DBUILD_TESTING=OFF
      ${EXTRA_CMAKE_ARGS}
  WORKING_DIRECTORY "${CMAKE_SOURCE_DIR}"
  DEPENDS ${_minimal_ros2_deps}
  VERBATIM
  COMMENT "Compiling minimal ROS 2 packages into ${CMAKE_INSTALL_PREFIX}..."
)

add_dependencies(minimal_ros2_packages ${_minimal_ros2_deps})
