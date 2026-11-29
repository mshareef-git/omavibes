#ifndef OMAVIBES_RELEASE_H
#define OMAVIBES_RELEASE_H
#include <array>
#include <cstddef>

#include <algorithm>
#include <cmath>
#include <vector>

struct ReleaseRegion {
  size_t pressEnd = 0, begin = 0, end = 0;
  float gainScale = 1;
  bool split = false;
  bool shortened = false;
};

// Run once at preload. Require a quiet gap and a substantial second transient.
inline ReleaseRegion analyzeRelease(const float *pcm, size_t frames, unsigned channels, unsigned rate) {
  ReleaseRegion result{frames, 0, frames, 1, false};
  if (!frames || !channels || !rate) return result;
  const size_t window = std::max<size_t>(1, rate / 500); // 2 ms RMS windows.
  std::vector<float> envelope;
  for (size_t start = 0; start < frames; start += window) {
    double energy = 0;
    const auto end = std::min(frames, start + window);
    for (size_t i = start * channels; i < end * channels; ++i) energy += pcm[i] * pcm[i];
    envelope.push_back(std::sqrt(energy / ((end-start)*channels)));
  }
  const float peak = *std::max_element(envelope.begin(), envelope.end());
  if (peak < 0.00001f) return result;
  const float threshold = peak * 0.12f;
  size_t first = 0, last = envelope.size()-1;
  while (first < envelope.size() && envelope[first] < threshold) ++first;
  while (last > first && envelope[last] < threshold) --last;
  const size_t padding = std::max<size_t>(1, rate / 500);
  result.begin = first * window > padding ? first * window - padding : 0;
  result.end = std::min(frames, (last+1)*window + rate/50); // Preserve decay, plus 20 ms.
  // Never replay an entire long note/effect as its simulated key-up.
  if (result.end-result.begin > rate/4) {
    result.end=result.begin+rate/4;
    result.shortened=true;
  }
  // Long effects/notes need their full character on key-down.
  if (frames > rate * 0.6) return result;
  double totalEnergy=0;
  for (float value:envelope) totalEnergy+=value*value;
  size_t quietStart = first;
  double precedingEnergy = 0;
  float precedingPeak = 0;
  for (size_t i = first; i <= last; ++i) {
    if (envelope[i] < threshold) continue;
    const size_t gap = i - quietStart;
    if (gap*window >= rate/50 && (i-first)*window >= rate*35/1000) {
      double followingEnergy = 0; float followingPeak = 0;
      for (size_t j = i; j <= last; ++j) {
        followingEnergy += envelope[j]*envelope[j];
        followingPeak = std::max(followingPeak,envelope[j]);
      }
      if (precedingEnergy >= totalEnergy * 0.85 &&
          followingEnergy >= precedingEnergy * 0.015 && followingPeak >= peak * 0.08f &&
          precedingPeak >= peak * 0.8f) {
        result.split = true;
        result.pressEnd = std::min(frames, quietStart*window + rate*8/1000);
        result.begin = i*window > padding ? i*window-padding : 0;
        result.end = std::min(frames,(last+1)*window+rate/50);
        result.shortened=false;
        // Existing release transients can be much quieter than their downstroke.
        result.gainScale = std::clamp(precedingPeak/followingPeak,1.0f,4.0f);
        break;
      }
    }
    precedingEnergy += envelope[i]*envelope[i];
    precedingPeak = std::max(precedingPeak,envelope[i]);
    quietStart = i+1;
  }
  return result;
}

// Fixed-size per-key history: no allocation or selection work on key-up.
template<class Sample> class KeyReleaseTracker {
public:
  struct Press { Sample *sample = nullptr; float pitch = 1; float gain = 1; };
  void press(unsigned code, Sample *sample, float pitch, float gain) {
    if (code < held.size()) held[code] = {sample, pitch, gain};
  }
  Press release(unsigned code) {
    if (code >= held.size()) return {};
    auto result = held[code]; held[code] = {}; return result;
  }
  void clear() { held.fill({}); }
private:
  std::array<Press, 1024> held{};
};
#endif
