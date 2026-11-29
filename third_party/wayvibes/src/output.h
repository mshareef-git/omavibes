#ifndef OMAVIBES_OUTPUT_H
#define OMAVIBES_OUTPUT_H
#include <algorithm>
#include <cstddef>
#include <cmath>

// Stereo-linked peak protection after mixing. No look-ahead, allocations, or locks.
class OutputLimiter {
  float gain = 1;
public:
  void process(float *samples, size_t frames, unsigned channels, unsigned rate) {
    const float recovery = 1-std::exp(-1.0f/(std::max(1u,rate)*0.05f));
    for (size_t frame=0; frame<frames; ++frame) {
      float peak=0;
      for (unsigned ch=0; ch<channels; ++ch) {
        float &value=samples[frame*channels+ch];
        if (!std::isfinite(value)) value=0;
        peak=std::max(peak,std::abs(value));
      }
      gain=std::min(gain+(1-gain)*recovery,peak>0.95f ? 0.95f/peak : 1.0f);
      for (unsigned ch=0; ch<channels; ++ch) samples[frame*channels+ch]*=gain;
    }
  }
};
#endif
