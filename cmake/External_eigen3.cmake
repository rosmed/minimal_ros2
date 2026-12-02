# External_eigen3.cmake
# Fetches and installs header-only Eigen3 into CMAKE_INSTALL_PREFIX

include(ExternalProject)

message(STATUS "[minimal_ros2] Layer: eigen3 (header-only linear algebra library)")

get_property(_eigen_multi_config GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
if(_eigen_multi_config)
  set(_eigen_config "$<CONFIG>")
elseif(CMAKE_BUILD_TYPE)
  set(_eigen_config "${CMAKE_BUILD_TYPE}")
else()
  set(_eigen_config "Release")
endif()

set(EIGEN3_EXTRA_ARGS)
if(DEFINED CMAKE_TOOLCHAIN_FILE)
  list(APPEND EIGEN3_EXTRA_ARGS "-DCMAKE_TOOLCHAIN_FILE=${CMAKE_TOOLCHAIN_FILE}")
endif()

ExternalProject_Add(eigen3
  GIT_REPOSITORY https://gitlab.com/libeigen/eigen.git
  GIT_TAG 3.4.0
  GIT_SHALLOW TRUE
  PREFIX "${CMAKE_BINARY_DIR}/eigen3-prefix"
  BINARY_DIR "${CMAKE_BINARY_DIR}/eigen3-build"
  INSTALL_DIR "${CMAKE_INSTALL_PREFIX}"
  BUILD_COMMAND ""
  INSTALL_COMMAND ${CMAKE_COMMAND} --install <BINARY_DIR> --config ${_eigen_config}
  CMAKE_ARGS
    -DCMAKE_INSTALL_PREFIX=${CMAKE_INSTALL_PREFIX}
    -DCMAKE_BUILD_TYPE=${_eigen_config}
    -DCMAKE_POLICY_VERSION_MINIMUM=3.5
    -DBUILD_TESTING=OFF
    -DEIGEN_BUILD_DOC=OFF
    -DEIGEN_BUILD_PKGCONFIG=OFF
    -DEIGEN_BUILD_TESTING=OFF
    ${EIGEN3_EXTRA_ARGS}
)
