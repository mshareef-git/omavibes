#ifndef AUDIO_H
#define AUDIO_H

#include "miniaudio.h"
#include <string>
#include <unordered_map>

extern ma_engine engine;

ma_result initializeAudioEngine();
void uninitializeAudioEngine();

void playSound(const std::string &soundFile);
void setVolume(float volume);
void requestAudioStop(int signal);

void runMainLoop(
    const std::string &devicePath,
    const std::unordered_map<int, std::string> &keySoundMap,
    float volume,
    const std::string &soundpackPath,
    bool analyticsOnly = false,
    bool analyticsEnabled = true,
    const std::string &variationStatePath = "",
    const std::string &packName = "");

#endif // AUDIO_H
