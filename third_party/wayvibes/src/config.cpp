#include <fstream>
#include <filesystem>
#include <iostream>
#include <nlohmann/json.hpp>
#include <string>
#include <unordered_map>

using json = nlohmann::json;

namespace {

// Translation table from Mechvibes / libuiohook virtual keycodes to Linux evdev keycodes
const std::unordered_map<int, int> uiohookToEvdev = {
    // Windows / Meta keys
    {3675, 125}, // KEY_LEFTMETA (Super_L)
    {3676, 126}, // KEY_RIGHTMETA (Super_R)
    {3677, 127}, // KEY_COMPOSE (Menu)

    // Editing & Navigation keys
    {3667, 111}, // KEY_DELETE
    {3666, 110}, // KEY_INSERT
    {3655, 102}, // KEY_HOME
    {3663, 107}, // KEY_END
    {3657, 104}, // KEY_PAGEUP
    {3665, 109}, // KEY_PAGEDOWN

    // Cursor / Arrow keys
    {57416, 103}, // KEY_UP
    {57424, 108}, // KEY_DOWN
    {57419, 105}, // KEY_LEFT
    {57421, 106}, // KEY_RIGHT

    // Modifiers & special
    {3613, 97},  // KEY_RIGHTCTRL
    {3640, 100}, // KEY_RIGHTALT
    {3612, 96},  // KEY_KPENTER
    {3637, 98},  // KEY_KPSLASH
    {3639, 99},  // KEY_SYSRQ / PrintScreen
    {3653, 119}, // KEY_PAUSE
    {3597, 140}, // KEY_CALC

    // Numpad navigation variants (when NumLock is off or shifted)
    // evdev identifies the physical keypad key regardless of NumLock.
    {60999, 71}, // KEY_KP7
    {61000, 72}, // KEY_KP8
    {61001, 73}, // KEY_KP9
    {61003, 75}, // KEY_KP4
    {61005, 77}, // KEY_KP6
    {61007, 79}, // KEY_KP1
    {61008, 80}, // KEY_KP2
    {61009, 81}, // KEY_KP3
    {61010, 82}, // KEY_KP0
    {61011, 83}, // KEY_KPDOT
};

} // namespace

std::unordered_map<int, std::string> loadKeySoundMappings(const std::string &configPath) {
  std::unordered_map<int, std::string> keySoundMap;

  std::ifstream configFile(configPath);
  if (!configFile.is_open()) {
    std::cerr << "Could not open config.json file! Is the soundpack path correct?"
              << std::endl;
    exit(1);
    return keySoundMap;
  }

  try {
    json configJson;
    configFile >> configJson;

    if (configJson.contains("defines")) {
      for (auto &[key, value] : configJson["defines"].items()) {
        int keyCode = std::stoi(key);
        if (value.is_null() || (value.is_string() && value.get<std::string>().empty())) {
          keySoundMap[keyCode] = "";
        } else {
          std::string soundFile = value.get<std::string>();
          keySoundMap[keyCode] = soundFile;

          // If this key is a Mechvibes/uiohook keycode, also map its Linux evdev equivalent
          auto it = uiohookToEvdev.find(keyCode);
          if (it != uiohookToEvdev.end()) {
            if (keySoundMap.find(it->second) == keySoundMap.end()) {
              keySoundMap[it->second] = soundFile;
            }
          }
        }
      }
    }

    // Common key fallbacks if missing:
    // Super_R falls back to Super_L
    if (keySoundMap.find(125) != keySoundMap.end() && keySoundMap.find(126) == keySoundMap.end()) {
      keySoundMap[126] = keySoundMap[125];
    }
    // Delete falls back to Backspace (14) if not defined
    if (keySoundMap.find(14) != keySoundMap.end() && keySoundMap.find(111) == keySoundMap.end()) {
      keySoundMap[111] = keySoundMap[14];
    }
    // Insert falls back to Delete or Backspace
    if (keySoundMap.find(111) != keySoundMap.end() && keySoundMap.find(110) == keySoundMap.end()) {
      keySoundMap[110] = keySoundMap[111];
    }
  } catch (const std::exception &e) {
    std::cerr << "Error parsing config.json: " << e.what() << std::endl;
  }

  return keySoundMap;
}

std::unordered_map<int,std::string> loadPackSoundMappings(const std::string &bundled,const std::string &user) {
  namespace fs=std::filesystem;
  auto base=loadKeySoundMappings(bundled+"/config.json");
  auto result=base;
  const bool overridden=!user.empty() && fs::is_regular_file(fs::path(user)/"config.json");
  auto custom=overridden?loadKeySoundMappings(user+"/config.json"):base;
  for(const auto &[code,file]:custom) result[code]=file;
  for(auto &[code,file]:result) {
    if(file.empty()) continue;
    const fs::path local=fs::path(overridden?user:bundled)/file;
    const fs::path stock=fs::path(bundled)/file;
    if(fs::is_regular_file(local)) file=fs::absolute(local).string();
    else if(fs::is_regular_file(stock)) file=fs::absolute(stock).string();
    else {
      auto original=base.find(code);
      if(original!=base.end() && !original->second.empty() && fs::is_regular_file(fs::path(bundled)/original->second))
        file=fs::absolute(fs::path(bundled)/original->second).string();
      else {std::cerr<<"Warning: Missing mapped recording for key "<<code<<": "<<file<<std::endl;file.clear();}
    }
  }
  return result;
}
