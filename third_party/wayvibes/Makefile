TARGET = wayvibes
SRC = src/main.cpp src/audio.cpp src/miniaudio.cpp src/device.cpp src/config.cpp src/analytics.cpp src/secure_file.cpp
OBJ = $(SRC:src/%.cpp=.build/%.o)
CXXFLAGS = -std=c++17 -O2 -Isrc -MMD -MP
LIBS = -levdev -lpthread -ldl
all: $(TARGET)
$(TARGET): $(OBJ)
	g++ -o $@ $(OBJ) $(LIBS)
.build/%.o: src/%.cpp
	@mkdir -p .build
	g++ $(CXXFLAGS) -c $< -o $@
-include $(OBJ:.o=.d)
clean:
	rm -rf .build $(TARGET)
install: $(TARGET)
	install -Dm755 $(TARGET) -t /usr/local/bin
uninstall:
	rm -f /usr/local/bin/$(TARGET)
.PHONY: all install clean uninstall
