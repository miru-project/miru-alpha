#include "gpu_pick.h"

#include <glib.h>
#include <glib/gstdio.h>

// <config>/miru.alpha/gpu: PCI address, written by lib/utils/core/graphics_card.dart
// <config>/miru.alpha/gpu.starting: there from here to the first frame
void apply_gpu_pick() {
  g_autofree gchar* dir =
      g_build_filename(g_get_user_config_dir(), "miru.alpha", nullptr);
  g_autofree gchar* pick = g_build_filename(dir, "gpu", nullptr);
  g_autofree gchar* starting = g_build_filename(dir, "gpu.starting", nullptr);

  g_autofree gchar* id = nullptr;
  if (!g_file_get_contents(pick, &id, nullptr, nullptr)) return;
  g_strstrip(id);

  // The last start never drew: back to automatic, or no window ever again.
  if (g_file_test(starting, G_FILE_TEST_EXISTS)) {
    g_warning("graphics card %s did not start, back to automatic", id);
    g_unlink(pick);
    g_unlink(starting);
    return;
  }

  if (!g_regex_match_simple("^[0-9a-f]{4}:[0-9a-f]{2}:[0-9a-f]{2}\\.[0-7]$", id,
                            static_cast<GRegexCompileFlags>(0),
                            static_cast<GRegexMatchFlags>(0))) {
    return;
  }
  g_autofree gchar* link =
      g_strdup_printf("/sys/bus/pci/devices/%s/driver", id);
  g_autofree gchar* target = g_file_read_link(link, nullptr);
  if (target == nullptr) return;  // card gone or without a driver
  g_autofree gchar* driver = g_path_get_basename(target);

  if (!g_file_set_contents(starting, "", 0, nullptr)) return;

  // Never over what the user set by hand.
  if (g_strcmp0(driver, "nvidia") == 0) {
    g_setenv("__NV_PRIME_RENDER_OFFLOAD", "1", FALSE);
    g_setenv("__GLX_VENDOR_LIBRARY_NAME", "nvidia", FALSE);
    return;
  }
  g_autofree gchar* prime = g_strdup_printf("pci-%s", id);
  g_strdelimit(prime + 4, ":.", '_');
  g_setenv("DRI_PRIME", prime, FALSE);
  g_setenv("__GLX_VENDOR_LIBRARY_NAME", "mesa", FALSE);
  const gchar* mesa = "/usr/share/glvnd/egl_vendor.d/50_mesa.json";
  if (g_file_test(mesa, G_FILE_TEST_EXISTS)) {
    g_setenv("__EGL_VENDOR_LIBRARY_FILENAMES", mesa, FALSE);
  }
}
