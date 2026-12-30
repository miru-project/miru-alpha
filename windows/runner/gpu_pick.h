#ifndef RUNNER_GPU_PICK_H_
#define RUNNER_GPU_PICK_H_

#include <flutter/dart_project.h>

// The graphics card picked in the settings, for the engine and the video
// player, which follows its adapter.
flutter::GpuPreference PickedGpu();

#endif  // RUNNER_GPU_PICK_H_
