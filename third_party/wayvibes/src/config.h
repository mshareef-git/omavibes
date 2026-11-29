#ifndef CONFIG_H
#define CONFIG_H

#include <string>
#include <unordered_map>

// Function to load the key-sound mappings from a JSON configuration file
std::unordered_map<int, std::string> loadKeySoundMappings(const std::string &configPath);

std::unordered_map<int,std::string> loadPackSoundMappings(const std::string &bundled,const std::string &user);

#endif // CONFIG_H