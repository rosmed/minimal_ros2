# External_libyaml.cmake
# Builds libyaml from source and installs it into CMAKE_INSTALL_PREFIX

include(ExternalProject)

message(STATUS "[minimal_ros2] Layer: libyaml (YAML 1.1 C parser/emitter)")

include(ProcessorCount)
ProcessorCount(_libyaml_ncores)
if(_libyaml_ncores EQUAL 0)
  set(_libyaml_ncores 4)
endif()

get_property(_libyaml_multi_config GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
if(_libyaml_multi_config)
  set(_libyaml_config "$<CONFIG>")
elseif(CMAKE_BUILD_TYPE)
  set(_libyaml_config "${CMAKE_BUILD_TYPE}")
else()
  set(_libyaml_config "Release")
endif()

set(LIBYAML_EXTRA_ARGS)
if(DEFINED CMAKE_TOOLCHAIN_FILE)
  list(APPEND LIBYAML_EXTRA_ARGS "-DCMAKE_TOOLCHAIN_FILE=${CMAKE_TOOLCHAIN_FILE}")
endif()
if(DEFINED CMAKE_C_COMPILER)
  list(APPEND LIBYAML_EXTRA_ARGS "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}")
endif()
if(APPLE)
  list(APPEND LIBYAML_EXTRA_ARGS
    "-DCMAKE_MACOSX_RPATH=ON"
    "-DCMAKE_INSTALL_RPATH=@loader_path"
  )
endif()

ExternalProject_Add(libyaml
  GIT_REPOSITORY https://github.com/yaml/libyaml.git
  GIT_TAG 0.2.5
  GIT_SHALLOW TRUE
  PREFIX "${CMAKE_BINARY_DIR}/libyaml-prefix"
  BINARY_DIR "${CMAKE_BINARY_DIR}/libyaml-build"
  INSTALL_DIR "${CMAKE_INSTALL_PREFIX}"
  BUILD_COMMAND ${CMAKE_COMMAND} --build <BINARY_DIR> --config ${_libyaml_config} --parallel ${_libyaml_ncores}
  INSTALL_COMMAND ${CMAKE_COMMAND} --install <BINARY_DIR> --config ${_libyaml_config}
  CMAKE_ARGS
    -DCMAKE_INSTALL_PREFIX=${CMAKE_INSTALL_PREFIX}
    -DCMAKE_BUILD_TYPE=${_libyaml_config}
    -DCMAKE_POLICY_VERSION_MINIMUM=3.5
    -DBUILD_SHARED_LIBS=ON
    -DBUILD_TESTING=OFF
    -DCMAKE_POSITION_INDEPENDENT_CODE=ON
    ${LIBYAML_EXTRA_ARGS}
)
