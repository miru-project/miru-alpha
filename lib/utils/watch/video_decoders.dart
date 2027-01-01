/// Who decodes the video, tried in this order: graphics hardware first, the
/// processor (FFmpeg) when none of it can.
List<String> videoDecoders(String system, Map<String, String> environment) =>
    switch (system) {
      'android' => const ['AMediaCodec', 'FFmpeg'],
      // MFT is mdk's own and lighter than FFmpeg's D3D11; it needs a Store
      // extension for HEVC and AV1, which D3D11 does not
      'windows' => const ['MFT:d3d=11', 'D3D11', 'DXVA', 'NVDEC', 'FFmpeg'],
      // Drawn by NVIDIA (picked in the settings, see linux/gpu_pick.cc, or
      // prime-run): decoded there too, or every frame changes cards. VAAPI is
      // Intel and AMD, and lets a laptop's NVIDIA card sleep.
      'linux' =>
        environment['__GLX_VENDOR_LIBRARY_NAME'] == 'nvidia'
            ? const ['NVDEC', 'VAAPI', 'FFmpeg']
            : const ['VAAPI', 'NVDEC', 'FFmpeg'],
      _ => const ['FFmpeg'],
    };
