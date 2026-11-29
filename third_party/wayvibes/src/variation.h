#ifndef OMAVIBES_VARIATION_H
#define OMAVIBES_VARIATION_H

#include <algorithm>
#include <random>
#include <string>
#include <unordered_map>
#include <unordered_set>
#include <vector>

namespace variation {
enum class Mode { Classic, RoundRobin, Dynamic, Natural };
inline Mode parse(const std::string &value) {
  if (value == "roundRobin") return Mode::RoundRobin;
  if (value == "dynamic") return Mode::Dynamic;
  if (value == "natural") return Mode::Natural;
  return Mode::Classic;
}
inline bool ordinary(int code) {
  return (code >= 2 && code <= 13) || (code >= 16 && code <= 27) ||
         (code >= 30 && code <= 41) || (code >= 43 && code <= 53);
}
// Only use mapped ordinary samples; keep recordings used by special keys out.
inline std::vector<std::string> compatible(const std::unordered_map<int, std::string> &map) {
  std::unordered_set<std::string> protectedFiles;
  for (int code : {14, 15, 28, 29, 42, 54, 56, 57, 58, 96, 97, 100, 125, 126}) {
    auto it = map.find(code);
    if (it != map.end()) protectedFiles.insert(it->second);
  }
  std::vector<std::string> files;
  for (const auto &[code, file] : map)
    if (ordinary(code) && !file.empty() && !protectedFiles.count(file)) files.push_back(file);
  std::sort(files.begin(), files.end());
  files.erase(std::unique(files.begin(), files.end()), files.end());
  return files;
}
class Selector {
  std::vector<size_t> bag;
  size_t cursor = 0;
  size_t last = static_cast<size_t>(-1);
  size_t round = 0;
public:
  void reset(size_t count) {
    bag.resize(count);
    for (size_t i = 0; i < count; ++i) bag[i] = i;
    cursor = count; round = 0; last = static_cast<size_t>(-1);
  }
  size_t next(Mode mode, std::mt19937 &rng) {
    if (bag.empty()) return static_cast<size_t>(-1);
    if (mode == Mode::RoundRobin) { size_t result = round; round = (round + 1) % bag.size(); return result; }
    if (cursor == bag.size()) {
      std::shuffle(bag.begin(), bag.end(), rng);
      if (bag.size() > 1 && bag[0] == last) std::swap(bag[0], bag[1]);
      cursor = 0;
    }
    last = bag[cursor++];
    return last;
  }
};
inline float pitch(std::mt19937 &rng) { return std::uniform_real_distribution<float>(0.93f, 1.07f)(rng); }
inline float gain(std::mt19937 &rng) { return std::uniform_real_distribution<float>(0.92f, 1.08f)(rng); }
}
#endif
