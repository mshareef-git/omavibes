#include "audio.h"
#include "analytics.h"
#include "variation.h"
#include "release.h"
#include "output.h"
#include <filesystem>
#include <csignal>
#include <unordered_set>
#include "secure_file.h"
#include <nlohmann/json.hpp>

#include <fcntl.h>
#include <poll.h>
#include <iostream>
#include <linux/input.h>
#include <unistd.h>

#include <chrono>
#include <cerrno>
#include <memory>
#include <string>
#include <unordered_map>
#include <vector>

ma_engine engine;
namespace {
volatile std::sig_atomic_t stopRequested = 0;
OutputLimiter outputLimiter;
void processOutput(void*,float *frames,ma_uint64 count) {
  outputLimiter.process(frames,count,ma_engine_get_channels(&engine),ma_engine_get_sample_rate(&engine));
}
}
void requestAudioStop(int) { stopRequested=1; }

ma_result initializeAudioEngine() {
  ma_engine_config config = ma_engine_config_init();
  outputLimiter=OutputLimiter{};
  config.onProcess=processOutput;
  config.periodSizeInFrames = 128; // ~2.67 ms at 48 kHz, with more scheduling headroom.
  return ma_engine_init(&config, &engine);
}

void uninitializeAudioEngine() {
  ma_engine_uninit(&engine);
}

void playSound(const std::string &soundFile) {
  if (ma_engine_play_sound(&engine, soundFile.c_str(), NULL) != MA_SUCCESS) {
    std::cerr << "Error playing sound: " << soundFile << std::endl;
  }
}

void setVolume(float volume) {
  ma_engine_set_volume(&engine, volume);
}

namespace {

struct PlaybackPreferences {
  variation::Mode mode = variation::Mode::Classic;
  bool release = false;
  float gain = -1;
};
PlaybackPreferences readPlaybackPreferences(const std::string &path, PlaybackPreferences current, const std::string &packName = "") {
  const auto data = nlohmann::json::parse(readFileSecure(path), nullptr, false);
  if (data.is_discarded() || !data.is_object()) return current;
  const auto value = data.find("soundVariation");
  const auto release = data.find("keyReleaseSound");
  float gain=current.gain;
  if (!packName.empty()) {
    gain=6;
    auto volumes=data.find("packVolumes");
    if (volumes!=data.end() && volumes->is_object()) {
      auto level=volumes->find(packName);
      if (level!=volumes->end() && level->is_number()) {
        const float raw=level->get<float>();
        if (std::isfinite(raw)) gain=std::clamp(raw,1.0f,10.0f)*2;
      }
    }
  }
  return {value != data.end() && value->is_string()
      ? variation::parse(value->get<std::string>()) : variation::Mode::Classic,
      release != data.end() && release->is_boolean() && release->get<bool>(),gain};
}
variation::Mode readVariationMode(const std::string &path, variation::Mode current) {
  return readPlaybackPreferences(path, {current, false}).mode;
}

struct SoundVoicePool {
  static constexpr size_t POOL_SIZE = 16;
  ma_sound voices[POOL_SIZE];
  ma_sound variedVoices[POOL_SIZE];
  ma_sound releaseVoices[POOL_SIZE];
  ma_sound pairedPressVoices[POOL_SIZE];
  size_t pairedCount = 0, nextPairedVoice = 0;
  ReleaseRegion releaseRegion;
  ma_uint32 sourceRate = 0;
  size_t releaseCount = 0;
  size_t nextReleaseVoice = 0;
  size_t variedCount = 0;
  size_t nextVariedVoice = 0;
  size_t voiceCount = 0;
  size_t nextVoice = 0;
  float activeRms = 0;

  size_t targetVoices() {
    ma_uint64 frames=0;ma_uint32 rate=0;
    ma_sound_get_length_in_pcm_frames(&voices[0],&frames);
    ma_sound_get_data_format(&voices[0],nullptr,nullptr,&rate,nullptr,0);
    return rate ? std::clamp<size_t>(static_cast<size_t>(std::ceil(frames*20.0/rate)),4,POOL_SIZE) : 4;
  }
  ma_sound *available(ma_sound *array,size_t count,size_t &next) {
    for(size_t offset=0;offset<count;++offset) {
      size_t index=(next+offset)%count;
      if(!ma_sound_is_playing(&array[index])) {next=(index+1)%count;return &array[index];}
    }
    return nullptr; // Preserve ringing voices rather than cutting off their tails.
  }

  void prepareVariation() {
    if (!voiceCount) return;
    for (size_t i = 0; i < targetVoices(); ++i) {
      if (ma_sound_init_copy(&engine, &voices[0], MA_SOUND_FLAG_NO_SPATIALIZATION,
                            nullptr, &variedVoices[i]) != MA_SUCCESS) break;
      ++variedCount;
    }
  }

  void prepareRelease() {
    if (!voiceCount) return;
    auto *source = ma_sound_get_data_source(&voices[0]);
    ma_format format; ma_uint32 channels = 0; ma_uint64 length = 0;
    if (ma_data_source_get_data_format(source,&format,&channels,&sourceRate,nullptr,0) != MA_SUCCESS ||
        ma_data_source_get_length_in_pcm_frames(source,&length) != MA_SUCCESS || !length || !sourceRate) return;
    releaseRegion = {static_cast<size_t>(length),0,static_cast<size_t>(length),1,false};
    // Inspect the already decoded source; no new files or decoding on key events.
    if (channels > 0 && channels <= 8) {
      const ma_uint64 inspectFrames=std::min<ma_uint64>(length,sourceRate*2);
      std::vector<unsigned char> raw(inspectFrames*channels*ma_get_bytes_per_sample(format));
      std::vector<float> pcm(inspectFrames*channels);
      ma_uint64 read = 0;
      ma_data_source_seek_to_pcm_frame(source,0);
      const auto status = ma_data_source_read_pcm_frames(source,raw.data(),inspectFrames,&read);
      if ((status == MA_SUCCESS || status == MA_AT_END) && read) {
        ma_convert_pcm_frames_format(pcm.data(),ma_format_f32,raw.data(),format,read,channels,ma_dither_mode_none);
        releaseRegion = analyzeRelease(pcm.data(),read,channels,sourceRate);
        float peak=0;for(float value:pcm)peak=std::max(peak,std::abs(value));
        double energy=0;size_t active=0;
        for(float value:pcm) if(std::abs(value)>peak*0.1f) {energy+=value*value;++active;}
        if(active) activeRms=std::sqrt(energy/active);
      }
      ma_data_source_seek_to_pcm_frame(source,0);
    }
    for (size_t i = 0; i < targetVoices(); ++i) {
      if (ma_sound_init_copy(&engine, &voices[0], MA_SOUND_FLAG_NO_SPATIALIZATION,
                            nullptr, &releaseVoices[i]) != MA_SUCCESS) break;
      ma_data_source_set_range_in_pcm_frames(ma_sound_get_data_source(&releaseVoices[i]),releaseRegion.begin,releaseRegion.end);
      ++releaseCount;
    }
    if (releaseRegion.split && releaseCount) {
      for (size_t i = 0; i < targetVoices(); ++i) {
        if (ma_sound_init_copy(&engine,&voices[0],MA_SOUND_FLAG_NO_SPATIALIZATION,nullptr,&pairedPressVoices[i]) != MA_SUCCESS) break;
        ma_data_source_set_range_in_pcm_frames(ma_sound_get_data_source(&pairedPressVoices[i]),0,releaseRegion.pressEnd);
        ++pairedCount;
      }
    }
  }

  void playRegion(ma_sound *sound, float pitch, float gain, size_t frames, bool shortened = false) {
    ma_sound_stop(sound);
    ma_sound_seek_to_pcm_frame(sound,0);
    ma_sound_set_pitch(sound,pitch);
    ma_sound_set_volume(sound,gain);
    const auto duration = std::max<ma_uint64>(1,frames*double(ma_engine_get_sample_rate(&engine))/(sourceRate*pitch));
    const auto fade = std::min<ma_uint64>(duration,ma_engine_get_sample_rate(&engine)*(shortened?50:6)/1000);
    const auto end = ma_engine_get_time_in_pcm_frames(&engine)+duration;
    // A short end fade, rather than fading away the entire release transient.
    ma_sound_set_fade_start_in_pcm_frames(sound,1,0,fade,end-fade);
    ma_sound_set_stop_time_in_pcm_frames(sound,end);
    ma_sound_start(sound);
  }

  void playRelease(float pitch, float gain) {
    if (!releaseCount) return;
    auto *sound=available(releaseVoices,releaseCount,nextReleaseVoice);
    if(sound) playRegion(sound,pitch,gain * 0.70f * releaseRegion.gainScale,releaseRegion.end-releaseRegion.begin,releaseRegion.shortened);
  }

  bool playPaired(float pitch, float gain) {
    auto *sound=available(pairedPressVoices,pairedCount,nextPairedVoice);
    if(!sound) return false;
    playRegion(sound,pitch,gain,releaseRegion.pressEnd);return true;
  }

  std::pair<float, float> playVaried(std::mt19937 &rng, bool release = false) {
    if (release && pairedCount) {
      const float pitch=variation::pitch(rng), gain=variation::gain(rng);
      return {pitch,playPaired(pitch,gain)?gain:0};
    }
    if (!variedCount) return {1,play(release)?1.0f:0.0f};
    ma_sound *sound=available(variedVoices,variedCount,nextVariedVoice);
    if(!sound) return {1,0};
    ma_sound_stop(sound);
    ma_sound_seek_to_pcm_frame(sound, 0);
    const float pitch = variation::pitch(rng), gain = variation::gain(rng);
    ma_sound_set_pitch(sound, pitch);
    ma_sound_set_volume(sound, gain);
    ma_sound_start(sound);
    return {pitch, gain};
  }

  bool play(bool release = false) {
    if (release && pairedCount) return playPaired(1,1);
    auto *sound=available(voices,voiceCount,nextVoice);
    if(!sound) return false;
    ma_sound_seek_to_pcm_frame(sound,0);ma_sound_start(sound);return true;
  }

  void uninit() {
    for (size_t i = 0; i < pairedCount; ++i) ma_sound_uninit(&pairedPressVoices[i]);
    pairedCount = 0;
    for (size_t i = 0; i < releaseCount; ++i) ma_sound_uninit(&releaseVoices[i]);
    releaseCount = 0;
    for (size_t i = 0; i < variedCount; ++i) ma_sound_uninit(&variedVoices[i]);
    variedCount = 0;
    for (size_t i = 0; i < voiceCount; ++i) {
      ma_sound_uninit(&voices[i]);
    }
    voiceCount = 0;
  }
};

} // namespace

void runMainLoop(
    const std::string &devicePath,
    const std::unordered_map<int, std::string> &keySoundMap,
    float volume,
    const std::string &soundpackPath,
    bool analyticsOnly,
    bool analyticsEnabled,
    const std::string &variationStatePath,
    const std::string &packName) {

  int fd = open(devicePath.c_str(), O_RDONLY | O_NONBLOCK);

  if (fd < 0) {
    std::cerr << "Failed to open input device: " << devicePath << std::endl;
    return;
  }

  std::unordered_map<std::string, std::unique_ptr<SoundVoicePool>> soundPools;
  std::vector<SoundVoicePool*> keyToPool(1024, nullptr);
  SoundVoicePool *defaultPool = nullptr;

  if (!analyticsOnly) {
    setVolume(volume);
    std::cout << "Listening for key events on: " << devicePath << std::endl;

    // Preload and pre-decode all unique sound clips into RAM
    for (const auto &[code, filename] : keySoundMap) {
      if (filename.empty()) continue;
      if (soundPools.find(filename) == soundPools.end()) {
        const std::string fullPath = std::filesystem::path(filename).is_absolute() ? filename : (soundpackPath.empty() || soundpackPath.back() == '/')
                                         ? soundpackPath + filename
                                         : soundpackPath + "/" + filename;
        auto pool = std::make_unique<SoundVoicePool>();

        ma_result res = ma_sound_init_from_file(
            &engine,
            fullPath.c_str(),
            MA_SOUND_FLAG_DECODE | MA_SOUND_FLAG_NO_SPATIALIZATION | MA_SOUND_FLAG_NO_PITCH,
            NULL,
            NULL,
            &pool->voices[0]);

        if (res == MA_SUCCESS) {
          pool->voiceCount = 1;
          // Pre-clone voices for polyphony so fast repeats don't cut off or allocate
          for (size_t i = 1; i < pool->targetVoices(); ++i) {
            ma_result copyRes = ma_sound_init_copy(
                &engine,
                &pool->voices[0],
                MA_SOUND_FLAG_NO_SPATIALIZATION | MA_SOUND_FLAG_NO_PITCH,
                NULL,
                &pool->voices[i]);
            if (copyRes == MA_SUCCESS) {
              pool->voiceCount++;
            } else {
              // Keep initialized voices contiguous if a copy cannot be made.
              break;
            }
          }
          soundPools[filename] = std::move(pool);
        } else {
          std::cerr << "Warning: Failed to preload sound file: " << fullPath << std::endl;
          soundPools[filename] = nullptr;
        }
      }
    }

    // Populate direct O(1) lookup table
    for (const auto &[code, filename] : keySoundMap) {
      if (code >= 0 && static_cast<size_t>(code) < keyToPool.size()) {
        auto it = soundPools.find(filename);
        if (it != soundPools.end() && it->second) {
          keyToPool[code] = it->second.get();
        }
      }
    }

    // Find a default fallback pool for any keys not explicitly defined in the soundpack
    const int candidateFallbacks[] = {30, 16, 18, 31, 57, 28}; // Prefer ordinary clicks over special effects.
    for (int cand : candidateFallbacks) {
      if (cand < (int)keyToPool.size() && keyToPool[cand] != nullptr) {
        defaultPool = keyToPool[cand];
        break;
      }
    }
    if (!defaultPool) {
      for (const auto &pair : soundPools) {
        if (pair.second && pair.second->voiceCount > 0) {
          defaultPool = pair.second.get();
          break;
        }
      }
    }
  }

  std::mt19937 random(std::random_device{}());
  std::vector<SoundVoicePool*> ordinaryPools;
  variation::Selector selector;
  variation::Mode mode = variation::Mode::Classic;
  bool releaseEnabled = false;
  KeyReleaseTracker<SoundVoicePool> heldKeys;
  if (!analyticsOnly && !variationStatePath.empty()) {
    for (const auto &file : variation::compatible(keySoundMap)) {
      auto it = soundPools.find(file);
      if (it != soundPools.end() && it->second) ordinaryPools.push_back(it->second.get());
    }
    // Copies share decoded PCM data. Original voices keep their Classic flags.
    for (const auto &[code, file] : keySoundMap) {
      if (!variation::ordinary(code)) continue;
      auto it = soundPools.find(file);
      if (it != soundPools.end() && it->second && !it->second->variedCount)
        it->second->prepareVariation();
    }
  }
  // Release clones share decoded samples and never interrupt press voices.
  if (!analyticsOnly && !variationStatePath.empty()) {
    for (auto &entry : soundPools) if (entry.second) entry.second->prepareRelease();
  }
  float packGain=1;
  if(!analyticsOnly && !variationStatePath.empty()) {
    std::vector<float> levels;std::unordered_set<SoundVoicePool*> seen;
    for(const auto &[code,file]:keySoundMap) if(variation::ordinary(code)) {
      auto it=soundPools.find(file);
      if(it!=soundPools.end() && it->second && seen.insert(it->second.get()).second && it->second->activeRms>0.0001f)
        levels.push_back(it->second->activeRms);
    }
    if(!levels.empty()) {std::sort(levels.begin(),levels.end());packGain=std::clamp(0.06f/levels[levels.size()/2],0.25f,4.0f);}
    setVolume(volume*packGain);
    if(!defaultPool) {std::cerr<<"No playable recordings in this soundpack"<<std::endl;close(fd);return;}
  }
  selector.reset(ordinaryPools.size());
  auto refreshMode = [&]() {
    if (analyticsOnly || variationStatePath.empty()) return;
    const auto next = readPlaybackPreferences(variationStatePath, {mode, releaseEnabled,volume},packName);
    if(next.gain>=0 && next.gain!=volume) {volume=next.gain;setVolume(volume*packGain);}
    if (next.mode != mode) { mode = next.mode; selector.reset(ordinaryPools.size()); }
    if (next.release != releaseEnabled) { releaseEnabled = next.release; heldKeys.clear(); }
  };
  refreshMode();
  auto lastModeRefresh = std::chrono::steady_clock::now();

  AnalyticsTracker analytics;
  analytics.setEnabled(analyticsEnabled);

  struct pollfd pfd{};
  pfd.fd = fd;
  pfd.events = POLLIN;

  auto lastFlush = std::chrono::steady_clock::now();

  std::cout<<"OMAVIBES_READY"<<std::endl;
  while (!stopRequested) {
    const auto beforePoll = std::chrono::steady_clock::now();
    if (beforePoll - lastModeRefresh >= std::chrono::milliseconds(250)) {
      refreshMode();
      lastModeRefresh = beforePoll;
    }
    int ret = poll(&pfd, 1, variationStatePath.empty() || analyticsOnly ? 1000 : 250);

    if (ret < 0) {
      if (errno == EINTR) continue;
      std::cerr << "Failed to poll input device" << std::endl;
      break;
    }
    if (pfd.revents & (POLLHUP | POLLERR | POLLNVAL)) {
      std::cerr << "Input device disconnected or unavailable" << std::endl;
      break;
    }

    if (ret > 0 && (pfd.revents & POLLIN)) {
      struct input_event ev{};
      ssize_t bytesRead;
      while ((bytesRead = read(fd, &ev, sizeof(ev))) == static_cast<ssize_t>(sizeof(ev))) {
        if (ev.type == EV_SYN && ev.code == SYN_DROPPED) heldKeys.clear();
        if (ev.type == EV_KEY && ev.value == 0) {
          const auto press = heldKeys.release(ev.code);
          if (!analyticsOnly && releaseEnabled && press.sample)
            press.sample->playRelease(press.pitch, press.gain);
        }
        if (ev.type == EV_KEY && ev.value == 1) {
          // Play sound FIRST for lowest possible latency!
          if (!analyticsOnly) {
            SoundVoicePool *pool = nullptr;
            if (static_cast<size_t>(ev.code) < keyToPool.size()) {
              pool = keyToPool[ev.code];
            }
            if (!pool && keySoundMap.find(ev.code)==keySoundMap.end()) pool=defaultPool;
            if (pool) {
              const bool normal = variation::ordinary(ev.code);
              if (normal && (mode == variation::Mode::RoundRobin || mode == variation::Mode::Natural)
                  && !ordinaryPools.empty()) pool = ordinaryPools[selector.next(mode, random)];
              std::pair<float, float> parameters{1, 1};
              if (normal && (mode == variation::Mode::Dynamic || mode == variation::Mode::Natural))
                parameters = pool->playVaried(random,releaseEnabled);
              else if(!pool->play(releaseEnabled)) parameters.second=0;
              if (releaseEnabled && parameters.second>0) heldKeys.press(ev.code, pool, parameters.first, parameters.second);
            }
          }

          if (analyticsEnabled) {
            analytics.recordKeyPress(static_cast<unsigned int>(ev.code));
          }
        }
      }
      if (bytesRead >= 0 || (errno != EAGAIN && errno != EWOULDBLOCK && errno != EINTR)) {
        std::cerr << "Input device stopped providing complete events" << std::endl;
        break;
      }
    }

    if (analyticsEnabled) {
      const auto now = std::chrono::steady_clock::now();

      if (now - lastFlush >= std::chrono::seconds(5)) {
        analytics.flush();
        lastFlush = now;
      }
    }
  }

  for (auto &pair : soundPools) {
    if (pair.second) {
      pair.second->uninit();
    }
  }

  analytics.shutdown();
  close(fd);
}
