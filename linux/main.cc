#include "gpu_pick.h"
#include "my_application.h"

int main(int argc, char** argv) {
  apply_gpu_pick();
  g_autoptr(MyApplication) app = my_application_new();
  return g_application_run(G_APPLICATION(app), argc, argv);
}
