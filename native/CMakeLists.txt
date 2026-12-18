cmake_minimum_required(VERSION 3.21)

project(DimensionMenuNative LANGUAGES CXX)

set(RED4EXT_SDK_REVISION "a8387fdd343564c0d5bf6fe6e0b9d9dc666ba551")
set(RED4EXT_SDK_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../.local/native-deps/RED4ext.SDK-${RED4EXT_SDK_REVISION}" CACHE PATH "Path to RED4ext.SDK")
if(NOT EXISTS "${RED4EXT_SDK_DIR}/CMakeLists.txt")
    message(FATAL_ERROR "RED4ext.SDK was not found at ${RED4EXT_SDK_DIR}")
endif()

set(RED4EXT_BUILD_EXAMPLES OFF CACHE BOOL "" FORCE)
add_subdirectory("${RED4EXT_SDK_DIR}" "${CMAKE_BINARY_DIR}/red4ext-sdk")

add_library(DimensionMenuNative SHARED
    src/DimensionMenuNative.cpp
    src/LanguageFiles.cpp
    src/LanguageFiles.hpp
)

target_link_libraries(DimensionMenuNative PRIVATE RED4ext::SDK)
target_compile_features(DimensionMenuNative PRIVATE cxx_std_20)
target_compile_definitions(DimensionMenuNative PRIVATE WIN32_LEAN_AND_MEAN NOMINMAX)

set_target_properties(DimensionMenuNative PROPERTIES
    PREFIX ""
    OUTPUT_NAME "DimensionMenuNative"
)
