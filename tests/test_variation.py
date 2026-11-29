#!/usr/bin/env python3
"""Deterministic mode-selection and miniaudio voice regression tests; no devices."""
from pathlib import Path
import subprocess
import tempfile
import wave
import struct
import math
ROOT = Path(__file__).resolve().parent.parent
with tempfile.TemporaryDirectory(prefix='omavibes-variation-') as directory:
    tmp = Path(directory)
    with wave.open(str(tmp / 'sample.wav'), 'wb') as wav:
        wav.setparams((1, 2, 48000, 0, 'NONE', 'not compressed'))
        wav.writeframes(b''.join(struct.pack('<h', int(3000 * math.sin(i * 0.1))) for i in range(4800)))
    source = tmp / 'test.cpp'
    source.write_text(r'''
#include "audio.cpp"
#include <cassert>
#include <cmath>
#include <fstream>
#include <thread>
#include <filesystem>
#include <sys/stat.h>
int main(int argc, char **argv) {
  using namespace variation;
  assert(parse("unknown") == Mode::Classic);
  assert(parse("classic") == Mode::Classic);
  assert(parse("roundRobin") == Mode::RoundRobin);
  assert(parse("dynamic") == Mode::Dynamic);
  assert(parse("natural") == Mode::Natural);
  for (int code : {14, 15, 28, 29, 42, 54, 56, 57, 58, 96, 97, 100, 125, 126}) assert(!ordinary(code));
  std::unordered_map<int,std::string> map = {{30,"a.wav"},{31,"b.wav"},{32,"a.wav"},
      {33,"space.wav"},{57,"space.wav"},{28,"enter.wav"},{14,"back.wav"}};
  auto files = compatible(map);
  assert((files == std::vector<std::string>{"a.wav","b.wav"}));
  std::mt19937 rng(123);
  Selector selector;
  selector.reset(3);
  for (int i=0;i<30;++i) assert(selector.next(Mode::RoundRobin,rng) == size_t(i%3));
  selector.reset(3);
  size_t last = size_t(-1);
  for (int batch=0;batch<100;++batch) {
    std::unordered_set<size_t> seen;
    for(int i=0;i<3;++i) {auto next=selector.next(Mode::Natural,rng); assert(next!=last); seen.insert(next); last=next;}
    assert(seen.size()==3);
  }
  selector.reset(1);
  for(int i=0;i<100;++i) assert(selector.next(Mode::Natural,rng)==0);
  selector.reset(0); assert(selector.next(Mode::Natural,rng)==size_t(-1));
  float minPitch=1,maxPitch=1,minGain=1,maxGain=1;
  for(int i=0;i<10000;++i) {
    float p=pitch(rng),g=gain(rng);
    assert(p>=0.93f && p<=1.07f && g>=0.92f && g<=1.08f);
    minPitch=std::min(minPitch,p);maxPitch=std::max(maxPitch,p);
    minGain=std::min(minGain,g);maxGain=std::max(maxGain,g);
  }
  assert(minPitch<0.94f && maxPitch>1.06f && minGain<0.93f && maxGain>1.07f);
  std::string statePath=std::string(argv[1])+".json";
  // The live reader consumes the same atomic state format the UI persists.
  Mode live=Mode::Classic;
  for (auto value : {"roundRobin", "dynamic", "natural", "classic"}) {
    assert(writeFileAtomically(statePath, std::string("{\"soundVariation\":\"")+value+"\"}"));
    live=readPlaybackPreferences(statePath,{live,false}).mode;assert(live==parse(value));
  }
  assert(writeFileAtomically(statePath,"{broken"));assert(readPlaybackPreferences(statePath,{Mode::Natural,false}).mode==Mode::Natural);
  assert(writeFileAtomically(statePath,"{}"));assert(readPlaybackPreferences(statePath,{Mode::Natural,false}).mode==Mode::Classic);
  assert(writeFileAtomically(statePath,"{\"soundVariation\":\"unknown\"}"));assert(readPlaybackPreferences(statePath,{Mode::Natural,false}).mode==Mode::Classic);
  // Persistence and live preference parsing preserve defaults and reject non-booleans.
  assert(writeFileAtomically(statePath,"{\"keyReleaseSound\":true,\"soundVariation\":\"natural\"}"));
  auto prefs=readPlaybackPreferences(statePath,{});assert(prefs.release && prefs.mode==Mode::Natural);
  assert(writeFileAtomically(statePath,"{broken"));assert(readPlaybackPreferences(statePath,prefs).release);
  assert(writeFileAtomically(statePath,"{\"keyReleaseSound\":false}"));assert(!readPlaybackPreferences(statePath,prefs).release);
  assert(writeFileAtomically(statePath,"{\"keyReleaseSound\":1}"));assert(!readPlaybackPreferences(statePath,prefs).release);
  KeyReleaseTracker<int> held;
  int first=1,second=2;
  for (auto mode : {Mode::Classic,Mode::RoundRobin,Mode::Dynamic,Mode::Natural}) {
    for (unsigned code : {30u,57u,28u,14u,42u,125u,96u}) {
      assert(!held.release(code).sample); // Release without observed press.
      held.press(code,&first,.95f,1.06f);
      held.press(31,&second,1,1); // Another key must not replace a held key.
      auto press=held.release(code);assert(press.sample==&first && press.pitch==.95f && press.gain==1.06f);
      assert(!held.release(code).sample); // One release per press, not repeat events.
    }
  }
  held.press(57,&first,1,1);held.clear();assert(!held.release(57).sample);
  held.press(9999,&first,1,1);assert(!held.release(9999).sample);
  // A quiet click before the actual attack must not steal the main sound.
  std::vector<float> weakLead(12000,0);
  for(int i=0;i<800;++i)weakLead[i]=.01f*std::sin(i*.1f);
  for(int i=4800;i<7200;++i)weakLead[i]=.5f*std::sin(i*.1f);
  assert(!analyzeRelease(weakLead.data(),weakLead.size(),1,48000).split);
  std::vector<float> longNote(48000,.1f);
  auto longRegion=analyzeRelease(longNote.data(),longNote.size(),1,48000);
  assert(!longRegion.split && longRegion.shortened && longRegion.end-longRegion.begin<=12000);
  OutputLimiter limiter;
  float loud[]={10,-20,.1f,-.1f};limiter.process(loud,2,2,48000);
  for(float value:loud)assert(std::isfinite(value) && std::abs(value)<=.951f);
  assert(std::abs(loud[0]/loud[1]+.5f)<.0001f);
  ma_engine_config cfg=ma_engine_config_init(); cfg.noDevice=MA_TRUE;cfg.channels=2;cfg.sampleRate=48000;
  assert(ma_engine_init(&cfg,&engine)==MA_SUCCESS);
  SoundVoicePool pool;
  assert(ma_sound_init_from_file(&engine,argv[1],MA_SOUND_FLAG_DECODE | MA_SOUND_FLAG_NO_SPATIALIZATION | MA_SOUND_FLAG_NO_PITCH,nullptr,nullptr,&pool.voices[0])==MA_SUCCESS);
  pool.voiceCount=1;pool.prepareVariation();assert(pool.variedCount==4);
  pool.play(); assert(ma_sound_get_pitch(&pool.voices[0])==1.0f); assert(ma_sound_get_volume(&pool.voices[0])==1.0f);
  pool.playVaried(rng);
  assert(ma_sound_get_pitch(&pool.variedVoices[0])>=0.93f && ma_sound_get_pitch(&pool.variedVoices[0])<=1.07f);
  assert(ma_sound_get_volume(&pool.variedVoices[0])>=0.92f && ma_sound_get_volume(&pool.variedVoices[0])<=1.08f);
  // Returning to Classic and special-key playback always uses untouched voices.
  pool.play();assert(ma_sound_get_pitch(&pool.voices[0])==1.0f);assert(ma_sound_get_volume(&pool.voices[0])==1.0f);
  float output[512];assert(ma_engine_read_pcm_frames(&engine,output,256,nullptr)==MA_SUCCESS);
  // Saturated voice pools skip new triggers instead of seeking a ringing voice.
  ma_uint64 before=0,after=0;ma_sound_get_cursor_in_pcm_frames(&pool.voices[0],&before);
  assert(!pool.play());ma_sound_get_cursor_in_pcm_frames(&pool.voices[0],&after);assert(before==after && before>0);
  pool.prepareRelease();assert(pool.releaseCount==4);
  ma_sound_stop(&pool.voices[0]);ma_sound_stop(&pool.variedVoices[0]);
  pool.playRelease(.95f,1.06f);
  assert(std::abs(ma_sound_get_pitch(&pool.releaseVoices[0])-.95f)<.0001f);
  assert(std::abs(ma_sound_get_volume(&pool.releaseVoices[0])-1.06f*.70f)<.0001f);
  float releaseOutput[16384]{};
  assert(ma_engine_read_pcm_frames(&engine,releaseOutput,8192,nullptr)==MA_SUCCESS);
  double energy=0,tail=0;
  for(int i=0;i<2048;++i) energy+=releaseOutput[i]*releaseOutput[i];
  for(int i=12000;i<16384;++i) tail+=releaseOutput[i]*releaseOutput[i];
  assert(energy>0 && tail<1e-8); // Audible shortened sound, then actual silence.
  double decay=0;
  for(int i=5000;i<7000;++i) decay+=releaseOutput[i]*releaseOutput[i];
  assert(decay>0); // A release still rings past 45 ms instead of being chopped.
  // Rapid reuse and overlapping releases use a bounded pool, independent of presses.
  for(int i=0;i<50;++i) {pool.playRelease(1,1);ma_engine_read_pcm_frames(&engine,output,256,nullptr);}
  assert(pool.releaseCount==4 && ma_sound_get_pitch(&pool.voices[0])==1);
  pool.uninit();
  // Real NK Cream contains a downstroke and a later upstroke in the same file.
  SoundVoicePool nk;
  assert(ma_sound_init_from_file(&engine,argv[2],MA_SOUND_FLAG_DECODE | MA_SOUND_FLAG_NO_SPATIALIZATION | MA_SOUND_FLAG_NO_PITCH,nullptr,nullptr,&nk.voices[0])==MA_SUCCESS);
  nk.voiceCount=1;nk.prepareRelease();
  assert(nk.releaseRegion.split && nk.pairedCount==4);
  assert(nk.releaseRegion.begin>nk.sourceRate*.05 && nk.releaseRegion.pressEnd<nk.releaseRegion.begin);
  auto lateEnergy=[&](){float frames[24000]{};ma_engine_read_pcm_frames(&engine,frames,12000,nullptr);double energy=0;for(int i=8000;i<14000;++i)energy+=frames[i]*frames[i];return energy;};
  nk.play(false);assert(lateEnergy()>0); // Original recording's second click.
  nk.play(true);assert(lateEnergy()<1e-8); // Key-down no longer contains that click.
  nk.playRelease(1,1);
  float nkRelease[24000]{};ma_engine_read_pcm_frames(&engine,nkRelease,12000,nullptr);
  double nkEnergy=0;for(int i=0;i<4000;++i)nkEnergy+=nkRelease[i]*nkRelease[i];assert(nkEnergy>0);
  nk.uninit();
  // A padded single sample must start at its audible onset, not its silence.
  std::vector<float> padded(9600,0);
  for(int i=2400;i<7200;++i)padded[i]=.1f*std::sin(i*.1f);
  auto region=analyzeRelease(padded.data(),padded.size(),1,48000);
  assert(!region.split && region.begin>=2300 && region.begin<2500 && region.end>=7200);
  // Exercise the production event loop with a FIFO and a real, device-free engine.
  std::string fifo=std::string(argv[1])+".fifo";
  assert(mkfifo(fifo.c_str(),0600)==0);
  int writer=open(fifo.c_str(),O_RDWR|O_NONBLOCK);assert(writer>=0);
  assert(writeFileAtomically(statePath,"{\"keyReleaseSound\":true}"));
  std::unordered_map<int,std::string> loopMap;
  for(int key : {30,57,28,14,42}) loopMap[key]="sample.wav";
  std::thread loop([&](){runMainLoop(fifo,loopMap,1,std::filesystem::path(argv[1]).parent_path().string(),false,false,statePath,"test");});
  auto wait=[](){std::this_thread::sleep_for(std::chrono::milliseconds(40));};
  auto send=[&](int code,int value){input_event ev{};ev.type=EV_KEY;ev.code=code;ev.value=value;assert(write(writer,&ev,sizeof(ev))==sizeof(ev));wait();};
  auto render=[&](){float frames[16384]{};assert(ma_engine_read_pcm_frames(&engine,frames,8192,nullptr)==MA_SUCCESS);double sum=0;for(float f:frames)sum+=f*f;return sum;};
  std::this_thread::sleep_for(std::chrono::milliseconds(200));
  for(auto mode : {"classic","roundRobin","dynamic","natural"}) {
    assert(writeFileAtomically(statePath,std::string("{\"keyReleaseSound\":true,\"soundVariation\":\"")+mode+"\"}"));
    std::this_thread::sleep_for(std::chrono::milliseconds(300));
    for(int key : {30,57,28,14,42}) {
      send(key,0);assert(render()<1e-8); // Unobserved release is silent.
      send(key,1);assert(render()>0);
      send(key,2);assert(render()<1e-8); // Held-key repeat is ignored.
      send(key,0);assert(render()>0); // Including special keys, in every mode.
      send(key,0);assert(render()<1e-8); // No second release.
    }
  }
  send(30,1);render();
  assert(writeFileAtomically(statePath,"{\"keyReleaseSound\":false}"));
  std::this_thread::sleep_for(std::chrono::milliseconds(300));
  send(30,0);assert(render()<1e-8);
  assert(writeFileAtomically(statePath,"{\"keyReleaseSound\":true}"));
  std::this_thread::sleep_for(std::chrono::milliseconds(300));
  send(30,0);assert(render()<1e-8); // Enabling does not invent a press.
  const float oldVolume=ma_engine_get_volume(&engine);
  assert(writeFileAtomically(statePath,"{\"packVolumes\":{\"test\":6}}"));
  std::this_thread::sleep_for(std::chrono::milliseconds(300));
  assert(std::abs(ma_engine_get_volume(&engine)-oldVolume*2)<.001f); // Same process, live gain.
  close(writer);loop.join();unlink(fifo.c_str());
  ma_engine_uninit(&engine);
}
''')
    src = ROOT / 'third_party/wayvibes/src'
    subprocess.run(['g++','-std=c++17','-O0','-I'+str(src),str(source),str(src/'miniaudio.cpp'),str(src/'analytics.cpp'),str(src/'secure_file.cpp'),'-lpthread','-ldl','-o',str(tmp/'test')],check=True)
    subprocess.run([str(tmp/'test'),str(tmp/'sample.wav'),str(ROOT/'packs/nk-cream/a.wav')],check=True)
    print('PASS: modes, sequential cycling, shuffle boundaries, protected keys, single/empty pools, variation ranges, live release preferences, held/special keys, adaptive release tails, NK Cream double-click separation, leading-silence trimming, rapid reuse, real miniaudio voice isolation')
