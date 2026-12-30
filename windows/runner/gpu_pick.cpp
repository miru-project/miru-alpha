#include "gpu_pick.h"

#include <windows.h>

#include <string>

// "GpuPreference=2;" under the path of this program, written by
// lib/utils/core/graphics_card.dart and by Windows' own Graphics page.
flutter::GpuPreference PickedGpu() {
  wchar_t path[32768];
  const DWORD length = ::GetModuleFileNameW(nullptr, path, ARRAYSIZE(path));
  if (length == 0 || length >= ARRAYSIZE(path)) {
    return flutter::GpuPreference::NoPreference;
  }
  wchar_t value[512] = L"";
  DWORD size = sizeof(value);
  if (::RegGetValueW(HKEY_CURRENT_USER,
                     L"Software\\Microsoft\\DirectX\\UserGpuPreferences", path,
                     RRF_RT_REG_SZ, nullptr, value, &size) != ERROR_SUCCESS) {
    return flutter::GpuPreference::NoPreference;
  }
  const std::wstring settings = value;
  const std::wstring key = L"GpuPreference=";
  const size_t at = settings.find(key);
  if (at == std::wstring::npos) {
    return flutter::GpuPreference::NoPreference;
  }
  switch (settings.c_str()[at + key.size()]) {
    case L'1':
      return flutter::GpuPreference::LowPowerPreference;
    case L'2':
      return flutter::GpuPreference::HighPerformancePreference;
    default:
      return flutter::GpuPreference::NoPreference;
  }
}
