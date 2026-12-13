# Project-level configuration.
cmake_minimum_required(VERSION 3.14)
project(miru_alpha LANGUAGES CXX)
add_definitions(-D_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS)

# The name of the executable created for the application. Change this to change
# the on-disk name of your application.
set(BINARY_NAME "miru_alpha")

# Explicitly opt in to modern CMake behaviors to avoid warnings with recent
# versions of CMake.
cmake_policy(VERSION 3.14...3.25)

# Define build configuration option.
get_property(IS_MULTICONFIG GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
if(IS_MULTICONFIG)
  set(CMAKE_CONFIGURATION_TYPES "Debug;Profile;Release"
    CACHE STRING "" FORCE)
else()
  if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    set(CMAKE_BUILD_TYPE "Debug" CACHE
      STRING "Flutter build mode" FORCE)
    set_property(CACHE CMAKE_BUILD_TYPE PROPERTY STRINGS
      "Debug" "Profile" "Release")
  endif()
endif()
# Define settings for the Profile build mode.
set(CMAKE_EXE_LINKER_FLAGS_PROFILE "${CMAKE_EXE_LINKER_FLAGS_RELEASE}")
set(CMAKE_SHARED_LINKER_FLAGS_PROFILE "${CMAKE_SHARED_LINKER_FLAGS_RELEASE}")
set(CMAKE_C_FLAGS_PROFILE "${CMAKE_C_FLAGS_RELEASE}")
set(CMAKE_CXX_FLAGS_PROFILE "${CMAKE_CXX_FLAGS_RELEASE}")

# Use Unicode for all projects.
add_definitions(-DUNICODE -D_UNICODE)

# Compilation settings that should be applied to most targets.
#
# Be cautious about adding new options here, as plugins use this function by
# default. In most cases, you should add new options to specific targets instead
# of modifying this function.
function(APPLY_STANDARD_SETTINGS TARGET)
  target_compile_features(${TARGET} PUBLIC cxx_std_17)
  # /utf-8: read sources AND third-party headers (fvp's mdk-sdk ships UTF-8
  # comments) as UTF-8. Without it a CP932-locale host misreads them, firing
  # C4819 — fatal here because of /WX below.
  target_compile_options(${TARGET} PRIVATE /W4 /WX /utf-8 /wd"4100")
  target_compile_options(${TARGET} PRIVATE /EHsc)
  target_compile_definitions(${TARGET} PRIVATE "_HAS_EXCEPTIONS=0")
  target_compile_definitions(${TARGET} PRIVATE "$<$<CONFIG:Debug>:_DEBUG>")
endfunction()

# Flutter library and tool build rules.
set(FLUTTER_MANAGED_DIR "${CMAKE_CURRENT_SOURCE_DIR}/flutter")
add_subdirectory(${FLUTTER_MANAGED_DIR})

# Application build; see runner/CMakeLists.txt.
add_subdirectory("runner")

# Generated plugin build rules, which manage building the plugins and adding
# them to the application.
include(flutter/generated_plugins.cmake)

# Custom native libraries - These must be added BEFORE the installation section
# so they can contribute to PLUGIN_BUNDLED_LIBRARIES.
# ffmpeg_merge is now built via hook/build.dart native assets (see NATIVE_ASSETS_DIR below),
# linking the avbuild split DLLs (avformat-63.dll etc.) registered as code assets there.
# add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/../src/ffmpeg_merge/windows ${CMAKE_BINARY_DIR}/lib)
# list(APPEND PLUGIN_BUNDLED_LIBRARIES ${ffmpeg_merge_bundled_libraries})

# miru_core is now built via hook/build.dart native assets (_buildMiruCore,
# like libmiru_core.so on Linux/Android), which also bundles the MinGW runtime
# DLLs (libgcc_s_seh-1.dll etc.) its import table needs. The old CMake custom
# command had no dependency on the Go sources, so core edits shipped a stale
# dll forever.
# add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/../src/miru_core/windows ${CMAKE_BINARY_DIR}/miru_core)
# list(APPEND PLUGIN_BUNDLED_LIBRARIES ${miru_core_bundled_libraries})

# fvp's mdk-sdk bundles its own FFmpeg build (ffmpeg-9.dll, picked by
# FindMDK.cmake's *ffmpeg*.* glob — no opt-out variable there). Nothing
# imports it: mdk.dll has no ffmpeg entry in its import table and probes
# only "libffmpeg" at runtime (verified with dumpbin), and playback routes
# through the avbuild split DLLs bundled by hook/build.dart
# (avformat-63.dll etc.). Drop it from the bundle to avoid shipping a
# second, unused FFmpeg copy.
list(FILTER PLUGIN_BUNDLED_LIBRARIES EXCLUDE REGEX "[/\\]ffmpeg(-[0-9]+)?\\.dll$")

# === Installation ===
# Support files are copied into place next to the executable, so that it can
# run in place. This is done instead of making a separate bundle (as on Linux)
# so that building and running from within Visual Studio will work.
set(BUILD_BUNDLE_DIR "$<TARGET_FILE_DIR:${BINARY_NAME}>")
# Make the "install" step default, as it's required to run.
set(CMAKE_VS_INCLUDE_INSTALL_TO_DEFAULT_BUILD 1)
if(CMAKE_INSTALL_PREFIX_INITIALIZED_TO_DEFAULT)
  set(CMAKE_INSTALL_PREFIX "${BUILD_BUNDLE_DIR}" CACHE PATH "..." FORCE)
endif()

set(INSTALL_BUNDLE_DATA_DIR "${CMAKE_INSTALL_PREFIX}/data")
set(INSTALL_BUNDLE_LIB_DIR "${CMAKE_INSTALL_PREFIX}")

install(TARGETS ${BINARY_NAME} RUNTIME DESTINATION "${CMAKE_INSTALL_PREFIX}"
  COMPONENT Runtime)

install(FILES "${FLUTTER_ICU_DATA_FILE}" DESTINATION "${INSTALL_BUNDLE_DATA_DIR}"
  COMPONENT Runtime)

install(FILES "${FLUTTER_LIBRARY}" DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
  COMPONENT Runtime)

if(PLUGIN_BUNDLED_LIBRARIES)
  install(FILES "${PLUGIN_BUNDLED_LIBRARIES}"
    DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
    COMPONENT Runtime)
endif()

# Copy the native assets provided by the build.dart from all packages.
set(NATIVE_ASSETS_DIR "${PROJECT_BUILD_DIR}native_assets/windows/")
install(DIRECTORY "${NATIVE_ASSETS_DIR}"
   DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
   COMPONENT Runtime)

# Fully re-copy the assets directory on each build to avoid having stale files
# from a previous install.
set(FLUTTER_ASSET_DIR_NAME "flutter_assets")
install(CODE "
  file(REMOVE_RECURSE \"${INSTALL_BUNDLE_DATA_DIR}/${FLUTTER_ASSET_DIR_NAME}\")
  " COMPONENT Runtime)
install(DIRECTORY "${PROJECT_BUILD_DIR}/${FLUTTER_ASSET_DIR_NAME}"
  DESTINATION "${INSTALL_BUNDLE_DATA_DIR}" COMPONENT Runtime)

# Install the AOT library on non-Debug builds only.
install(FILES "${AOT_LIBRARY}" DESTINATION "${INSTALL_BUNDLE_DATA_DIR}"
  CONFIGURATIONS Profile;Release
  COMPONENT Runtime)
