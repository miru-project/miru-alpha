// Download-merge engine: concatenates HLS segments into one MP4 by
// stream-copying packets. Exposed to Dart through `start(argc, argv)`,
// `merge_check_input(path)` and `merge_last_error(...)`.
#include <algorithm>
#include <cstdint>
#include <cstdlib>
#include <iostream>
#include <string>

extern "C" {
#include "libavutil/error.h"
}

#include "common.h"

EXPORT int start(int input_file_num, char *files[]);
EXPORT int merge_check_input(const char *path);
EXPORT int merge_last_error(char *buf, int cap);

// Why the last merge failed, and which input (0-based) caused it. -1 means
// the failure is not tied to one input. Merges are serialized by the Dart
// side, which reads these right after `start` returns.
static std::string last_error;
static int last_bad_input = -1;

static int fail(int ret, const std::string &what, int bad_input) {
  char detail[AV_ERROR_MAX_STRING_SIZE] = {0};
  av_strerror(ret, detail, sizeof(detail));
  last_error = what + ": " + detail;
  last_bad_input = bad_input;
  std::cerr << last_error << std::endl;
  return ret;
}

namespace {

// A jump larger than this between two segments is a new timeline.
constexpr int64_t kDiscontinuityUs = AV_TIME_BASE;

struct Track {
  AVStream *out = nullptr;
  int64_t last_dts = AV_NOPTS_VALUE;
};

struct Merger {
  AVFormatContext *in = nullptr;
  AVFormatContext *out = nullptr;
  Track video, audio;

  // The segments of one HLS stream already share a continuous timeline, so
  // the source timestamps are kept and ONE offset is applied to both tracks.
  // Rebuilding every segment's position from its estimated duration made
  // neighbours overlap (the muxer rejects a DTS that goes backwards, which
  // failed the whole conversion) and let the length drift.
  int64_t offset_us = 0;
  int64_t src_start_us = 0;
  int64_t src_end_us = 0;
  bool first = true;

  ~Merger() {
    if (in) avformat_close_input(&in);
    if (out) {
      if (out->pb) avio_closep(&out->pb);
      avformat_free_context(out);
    }
  }

  int open(const char *path, int index) {
    if (in) avformat_close_input(&in);
    int ret = avformat_open_input(&in, path, nullptr, nullptr);
    if (ret < 0) return fail(ret, "Could not open segment", index);
    ret = avformat_find_stream_info(in, nullptr);
    if (ret < 0) return fail(ret, "Could not read segment streams", index);
    return 0;
  }

  AVStream *find(AVMediaType type) const {
    for (unsigned int i = 0; i < in->nb_streams; i++) {
      if (in->streams[i]->codecpar->codec_type == type) return in->streams[i];
    }
    return nullptr;
  }

  int add_track(Track &track, AVStream *source) {
    if (!source) return 0;
    track.out = avformat_new_stream(out, nullptr);
    if (!track.out) return fail(AVERROR(ENOMEM), "Could not add stream", -1);
    int ret = avcodec_parameters_copy(track.out->codecpar, source->codecpar);
    if (ret < 0) return fail(ret, "Could not copy stream parameters", -1);
    track.out->time_base = source->time_base;
    track.out->codecpar->codec_tag = 0;
    return 0;
  }

  int write(AVPacket *packet, const AVStream *source, Track &track) {
    const AVRational from = source->time_base;
    const AVRational to = track.out->time_base;
    const int64_t shift = av_rescale_q(offset_us, AV_TIME_BASE_Q, to);

    const int64_t src_ts =
        packet->pts != AV_NOPTS_VALUE ? packet->pts : packet->dts;
    if (src_ts != AV_NOPTS_VALUE) {
      const int64_t end = av_rescale_q(
          src_ts + std::max<int64_t>(packet->duration, 0), from,
          AV_TIME_BASE_Q);
      src_end_us = std::max(src_end_us, end);
    }

    av_packet_rescale_ts(packet, from, to);
    if (packet->pts != AV_NOPTS_VALUE) packet->pts += shift;
    if (packet->dts != AV_NOPTS_VALUE) packet->dts += shift;
    if (packet->dts == AV_NOPTS_VALUE) packet->dts = packet->pts;

    // The muxer needs strictly increasing DTS; nudge the odd overlapping
    // packet instead of failing the file, as the ffmpeg CLI does.
    if (track.last_dts != AV_NOPTS_VALUE &&
        (packet->dts == AV_NOPTS_VALUE || packet->dts <= track.last_dts)) {
      packet->dts = track.last_dts + 1;
    }
    if (packet->dts != AV_NOPTS_VALUE) {
      if (packet->pts == AV_NOPTS_VALUE || packet->pts < packet->dts) {
        packet->pts = packet->dts;
      }
      track.last_dts = packet->dts;
    }

    packet->stream_index = track.out->index;
    packet->pos = -1;
    return av_interleaved_write_frame(out, packet);
  }

  int append(int index) {
    const int64_t start_us =
        in->start_time != AV_NOPTS_VALUE ? in->start_time : 0;
    if (first) {
      offset_us = -start_us;
      first = false;
    } else if (start_us <= src_start_us ||
               std::llabs(start_us - src_end_us) > kDiscontinuityUs) {
      // Timestamps restarted or jumped: continue where the output ended.
      offset_us += src_end_us - start_us;
    }
    src_start_us = start_us;
    src_end_us = start_us;

    const AVStream *v = video.out ? find(AVMEDIA_TYPE_VIDEO) : nullptr;
    const AVStream *a = audio.out ? find(AVMEDIA_TYPE_AUDIO) : nullptr;

    AVPacket *packet = av_packet_alloc();
    if (!packet) return fail(AVERROR(ENOMEM), "Could not allocate packet", -1);
    int ret = 0;
    while ((ret = av_read_frame(in, packet)) >= 0) {
      if (v && packet->stream_index == v->index) {
        ret = write(packet, v, video);
      } else if (a && packet->stream_index == a->index) {
        ret = write(packet, a, audio);
      }
      av_packet_unref(packet);
      if (ret < 0) {
        av_packet_free(&packet);
        return fail(ret, "Could not write packet", -1);
      }
    }
    av_packet_free(&packet);
    if (ret != AVERROR_EOF) {
      return fail(ret, "Could not read segment", index);
    }
    return 0;
  }

  int run(const char *output, char *inputs[], int count) {
    int ret = avformat_alloc_output_context2(&out, nullptr, nullptr, output);
    if (ret < 0) return fail(ret, "Could not create output", -1);
    if ((ret = open(inputs[0], 0)) < 0) return ret;

    AVStream *v = find(AVMEDIA_TYPE_VIDEO);
    AVStream *a = find(AVMEDIA_TYPE_AUDIO);
    if (!v && !a) {
      return fail(AVERROR_STREAM_NOT_FOUND, "No video or audio in segment", 0);
    }
    if ((ret = add_track(video, v)) < 0) return ret;
    if ((ret = add_track(audio, a)) < 0) return ret;

    ret = avio_open(&out->pb, output, AVIO_FLAG_WRITE);
    if (ret < 0) return fail(ret, "Could not open output file", -1);
    ret = avformat_write_header(out, nullptr);
    if (ret < 0) return fail(ret, "Could not write header", -1);

    for (int i = 0; i < count; i++) {
      if (i > 0 && (ret = open(inputs[i], i)) < 0) return ret;
      if ((ret = append(i)) < 0) return ret;
    }

    ret = av_write_trailer(out);
    if (ret < 0) return fail(ret, "Could not finish output file", -1);
    ret = avio_closep(&out->pb);
    if (ret < 0) return fail(ret, "Could not close output file", -1);
    return 0;
  }
};

} // namespace

// files[0] is the output, the rest are the segments in order.
int start(int input_file_num, char *files[]) {
  last_error.clear();
  last_bad_input = -1;
  if (input_file_num < 2) {
    return fail(AVERROR(EINVAL), "No segments to merge", -1);
  }
  Merger merger;
  return merger.run(files[0], files + 1, input_file_num - 1);
}

// Copies the reason of the last failed merge into `buf` and returns the
// 0-based segment that caused it, or -1.
int merge_last_error(char *buf, int cap) {
  if (buf && cap > 0) {
    const size_t n = std::min(last_error.size(), static_cast<size_t>(cap - 1));
    last_error.copy(buf, n);
    buf[n] = '\0';
  }
  return last_bad_input;
}

// Returns 0 when `path` opens as media and reads to its end with at least
// one audio/video packet; a negative FFmpeg error otherwise.
int merge_check_input(const char *path) {
  AVFormatContext *in = nullptr;
  int ret = avformat_open_input(&in, path, nullptr, nullptr);
  if (ret < 0) return ret;
  AVPacket *packet = av_packet_alloc();
  bool has_media = false;
  while (packet && (ret = av_read_frame(in, packet)) >= 0) {
    const auto type = in->streams[packet->stream_index]->codecpar->codec_type;
    has_media |= (type == AVMEDIA_TYPE_VIDEO || type == AVMEDIA_TYPE_AUDIO) &&
                 packet->size > 0;
    av_packet_unref(packet);
  }
  av_packet_free(&packet);
  avformat_close_input(&in);
  if (ret != AVERROR_EOF) return ret < 0 ? ret : AVERROR(ENOMEM);
  return has_media ? 0 : AVERROR_INVALIDDATA;
}
