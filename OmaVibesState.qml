pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: state

    readonly property string pluginDir: decodeURIComponent(
        Qt.resolvedUrl("./").toString().replace(/^file:\/\//, "").replace(/\/$/, "")
    )
    readonly property string pluginBin: pluginDir + "/bin/wayvibes"
    readonly property string pluginPacksDir: pluginDir + "/packs/"
    readonly property string userPacksDir: Quickshell.env("HOME") + "/wayvibes/"
    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/omarchy"
    readonly property string configDir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/wayvibes"
    readonly property string inputDeviceFile: configDir + "/input_device_path"
    readonly property string stateFile: stateDir + "/omavibes.json"
    readonly property string analyticsStateFile: stateDir + "/omavibes-analytics.json"
    readonly property string analyticsModeFile: stateDir + "/omavibes-analytics-mode"

    readonly property var packs: [
        { name: "akko lavender purples",                folder: "akko_lavender_purples" },
        { name: "nk cream",                             folder: "nk-cream" },
        { name: "cherrymx black abs",                   folder: "cherrymx-black-abs" },
        { name: "cherrymx black pbt",                   folder: "cherrymx-black-pbt" },
        { name: "cherrymx blue abs",                    folder: "cherrymx-blue-abs" },
        { name: "cherrymx blue pbt",                    folder: "cherrymx-blue-pbt" },
        { name: "cherrymx brown pbt",                   folder: "cherrymx-brown-pbt" },
        { name: "cherrymx red abs",                     folder: "cherrymx-red-abs" },
        { name: "cherrymx red pbt",                     folder: "cherrymx-red-pbt" },
        { name: "Chalks",                               folder: "chalks" },
        { name: "eg oreo",                              folder: "eg-oreo" },
        { name: "Lincoln Typewriter",                   folder: "Lincoln Typewriter" },
        { name: "gx-verdock",                           folder: "gx-verdock" },
        { name: "Razer Green (Blackwidow Elite)",       folder: "Razer Green (Blackwidow Elite) - Akira" },
        { name: "penumbra",                             folder: "penumbra" },
        { name: "Thocks",                               folder: "Thocks" },
        { name: "osu",                                  folder: "osu" },
        { name: "banana split lubed",                   folder: "banana split lubed" },
        { name: "Water",                                folder: "water" },
        { name: "boxjade",                              folder: "boxjade" },
        { name: "bullet_passing",                       folder: "bullet_passing" },
        { name: "Cloth",                                folder: "cloth" },
        { name: "horse",                                folder: "horse" },
        { name: "Trust GXT 865 ASTA",                   folder: "Trust_GXT_865_ASTA" },
        { name: "sine bumps 2",                         folder: "sine bumps 2" },
        { name: "Press",                                folder: "Press" },
        { name: "Dino Alpacas",                         folder: "Dino_Alpacas" },
        { name: "Farts",                                folder: "Farts" },
        { name: "Glitch",                               folder: "glitch" },
        { name: "Kalimba",                              folder: "Kalimba" },
        { name: "animal crossing nl",                   folder: "animal_crossing_nl" },
        { name: "tealios v2 Akira",                     folder: "tealios-v2_Akira" },
        { name: "Koala",                                folder: "Koala" },
        { name: "Piano",                                folder: "Piano" },
        { name: "Saber",                                folder: "Saber" },
        { name: "shadowgun",                            folder: "shadowgun" },
        { name: "shutter",                              folder: "shutter" },
        { name: "trails in the sky",                    folder: "trails-in-the-sky" },
        { name: "Sword",                                folder: "Sword" },
        { name: "8 bit",                                folder: "8 bit" },
        { name: "Glass",                                folder: "Glass" },
        { name: "Fight",                                folder: "Fight" },
        { name: "novelkeys-cream",                      folder: "novelkeys-cream" },
        { name: "kailh-box-navy",                       folder: "kailh-box-navy" },
        { name: "IBM-buckling-spring",                  folder: "IBM-buckling-spring" },
        { name: "gateron-turquoise-tealios",            folder: "gateron-turquoise-tealios" },
        { name: "gateron-ink-red",                      folder: "gateron-ink-red" },
        { name: "gateron-ink-black",                    folder: "gateron-ink-black" },
        { name: "durock-alpaca",                        folder: "durock-alpaca" },
        { name: "drop-holy-panda",                      folder: "drop-holy-panda" },
        { name: "alps-skcm-blue",                       folder: "alps-skcm-blue" },
        { name: "Aevrix 65", folder: "aevrix-65" },
        { name: "Velqora", folder: "velqora" },
        { name: "Nythera 80", folder: "nythera-80" },
        { name: "Orvexis", folder: "orvexis" },
        { name: "Bubble Wrap", folder: "bubble-wrap" },
        { name: "Zyphren 60", folder: "zyphren-60" },
        { name: "Kelvori", folder: "kelvori" },
        { name: "Xenthra 96", folder: "xenthra-96" },
        { name: "Vaeltrix", folder: "vaeltrix" },
        { name: "Nuvaryn 75", folder: "nuvaryn-75" },
        { name: "Qorvessa", folder: "qorvessa" },
        { name: "Elyndrix 68", folder: "elyndrix-68" },
        { name: "iPhone Keyboard", folder: "iphone-keyboard" },
        { name: "Zelquor", folder: "zelquor" },
        { name: "Thyvara 87", folder: "thyvara-87" },
        { name: "Orynvox", folder: "orynvox" },
        { name: "Vexalith 104", folder: "vexalith-104" },
        { name: "Auryxon", folder: "auryxon" },
        { name: "Kyrvane 82", folder: "kyrvane-82" },
        { name: "MacBook Keyboard", folder: "macbook-keyboard" },
        { name: "Nexyra", folder: "nexyra" },
        { name: "Ulthrex 65", folder: "ulthrex-65" },
        { name: "Sevrynt", folder: "sevrynt" },
        { name: "Vorylex 98", folder: "vorylex-98" },
        { name: "Qythera", folder: "qythera" },
        { name: "Aexorin 70", folder: "aexorin-70" },
        { name: "Zynvella", folder: "zynvella" },
        { name: "Kolvex 84", folder: "kolvex-84" },
        { name: "Ilythra", folder: "ilythra" },
        { name: "Zerqon 67", folder: "zerqon-67" },
        { name: "Vexora 87", folder: "vexora-87" },
        { name: "Othryx", folder: "othryx" },
        { name: "Cat", folder: "cat" },
        { name: "Nyqora 61", folder: "nyqora-61" },
        { name: "Velstrix", folder: "velstrix" },
        { name: "Aevyra 88", folder: "aevyra-88" },
        { name: "Threxali", folder: "threxali" },
        { name: "PS5", folder: "ps5" },
        { name: "Qalvex 72", folder: "qalvex-72" },
        { name: "Zovrith", folder: "zovrith" },
        { name: "Eryxon 64", folder: "eryxon-64" },
        { name: "Vylqen", folder: "vylqen" },
        { name: "Nethrix 90", folder: "nethrix-90" },
        { name: "Oxyvara", folder: "oxyvara" },
        { name: "Kezrion 76", folder: "kezrion-76" },
        { name: "Sylvexa", folder: "sylvexa" },
        { name: "Aethronix 62", folder: "aethronix-62" },
        { name: "Quenvara", folder: "quenvara" },
        { name: "Zyvral 108", folder: "zyvral-108" },
        { name: "Irxelia", folder: "irxelia" },
        { name: "Valthyra 69", folder: "valthyra-69" },
        { name: "Nyxavor", folder: "nyxavor" },
        { name: "Qevron 81", folder: "qevron-81" },
        { name: "Elzyra", folder: "elzyra" },
        { name: "Kytherix 66", folder: "kytherix-66" },
        { name: "Ovelqis", folder: "ovelqis" },
        { name: "Zarvexa 100", folder: "zarvexa-100" },
        { name: "Ylvoryn", folder: "ylvoryn" },
        { name: "Veqtra 74", folder: "veqtra-74" },
        { name: "Azyndra", folder: "azyndra" },
        { name: "Tholvex 92", folder: "tholvex-92" },
        { name: "Nyrqis", folder: "nyrqis" },
        { name: "Orzavyn 78", folder: "orzavyn-78" },
        { name: "Xevaris", folder: "xevaris" },
        { name: "Qynthra 63", folder: "qynthra-63" },
        { name: "Veloryx", folder: "veloryx" },
        { name: "Azqorin 86", folder: "azqorin-86" },
        { name: "Kynthora", folder: "kynthora" },
        { name: "Zevrali 71", folder: "zevrali-71" },
        { name: "Olyvex", folder: "olyvex" },
        { name: "Xyranth 97", folder: "xyranth-97" },
        { name: "Vaelqis", folder: "vaelqis" },
        { name: "Norzexa 83", folder: "norzexa-83" },
        { name: "Evyronix", folder: "evyronix" },
        { name: "Qalthera 73", folder: "qalthera-73" },
        { name: "Zylvori", folder: "zylvori" },
        { name: "Ithvex 95", folder: "ithvex-95" },
        { name: "Kezvara", folder: "kezvara" },
        { name: "Oryndex 79", folder: "oryndex-79" },
        { name: "Vuqora", folder: "vuqora" },
        { name: "Xelthrix 85", folder: "xelthrix-85" },
        { name: "Aenvori", folder: "aenvori" },
        { name: "Zeravyn 91", folder: "zeravyn-91" },
        { name: "Qyrvessa", folder: "qyrvessa" },
        { name: "Nexalith 77", folder: "nexalith-77" },
        { name: "Vorynth", folder: "vorynth" },
        { name: "Azvelor 89", folder: "azvelor-89" },
        { name: "Kelthyx", folder: "kelthyx" },
    ]

    property string currentPack: ""
    property bool isPlaying: false
    property var packVolumes: ({})
    property var favoritePacks: []
    property var keyboardDevices: []
    property string inputDevicePath: ""
    property bool stateLoaded: false
    property bool inputDeviceLoaded: false
    property bool playbackRestored: false
    readonly property int defaultVolume: 3

    property string appearance: "gradient"
    function setAppearance(value) {
        if (["gradient", "classic"].indexOf(value)<0 || appearance===value) return
        appearance=value
        save()
    }

    property string soundVariation: "classic"
    property bool keyReleaseSound: false
    function setKeyReleaseSound(enabled) {
        keyReleaseSound = enabled
        save()
    }

    property bool savePending: false

    function setSoundVariation(mode) {
        if (["classic", "roundRobin", "dynamic", "natural"].indexOf(mode) < 0) return
        soundVariation = mode
        save()
    }

    function volumeFor(packName) {
        return packVolumes[packName] !== undefined ? packVolumes[packName] : defaultVolume
    }

    function restorePlayback() {
        if (playbackRestored || !stateLoaded || !inputDeviceLoaded || !currentPack || !inputDevicePath)
            return

        playbackRestored = true
        play(currentPack)
    }

    function togglePack(packName) {
        if (requestedPack === packName || (isPlaying && currentPack === packName)) stop()
        else play(packName)
    }

    property string requestedPack: ""
    property string playbackError: ""
    property string playbackWarning: ""
    property string runtimeError: ""
    property bool soundBusy: false
    property bool restartSound: false
    property bool analyticsBusy: false
    property bool restartAnalytics: false
    property bool panelOpened: false

    function play(packName) {
        if (!packs.some(p => p.name === packName)) return
        requestedPack = packName
        playbackError = ""
        playbackWarning = ""
        if (soundBusy) {
            soundStartupTimer.stop()
            restartSound = true
            launchProc.running = false
        } else startSound()
    }

    function startSound() {
        if (!requestedPack || soundBusy) return
        if (trackingMode !== "always" && analyticsBusy) return
        if (!inputDeviceLoaded || !trackingModePreferenceLoaded) return
        if (!inputDevicePath) {
            playbackError = "Choose your keyboard in Settings → Keyboard input (check Settings → Guide if none appear)."
            requestedPack = ""
            return
        }
        const pack = packs.find(p => p.name === requestedPack)
        if (!pack) return
        runtimeError = ""
        const args = [pluginBin, pluginPacksDir + pack.folder,
                      "--override-pack", userPacksDir + pack.folder,
                      "--pack-name", pack.name, "-v", String(volumeFor(pack.name) * 2),
                      "--variation-state", stateFile,
                      "--device-path", inputDevicePath]
        if (trackingMode === "always") args.push("--no-analytics")
        launchProc.command = args
        soundBusy = true
        currentPack = ""
        isPlaying = false
        launchProc.running = true
        soundStartupTimer.restart()
    }

    function stop() {
        requestedPack = ""
        restartSound = false
        soundStartupTimer.stop()
        launchProc.running = false
        currentPack = ""
        isPlaying = false
        playbackError = ""
        save()
        if (trackingMode === "always") startAnalyticsProcess()
    }

    function setVolume(vol) {
        if (!currentPack || !isPlaying) return
        const next = Math.max(1, Math.min(10, Math.round(Number(vol) || defaultVolume)))
        if (packVolumes[currentPack] === next) return
        const updated = Object.assign({}, packVolumes)
        updated[currentPack] = next
        packVolumes = updated
        save() // The running engine reads this value; no process restart.
    }

    function randomPack() {
        const pool = randomFromFavorites ? packs.filter(p => favoritePacks.indexOf(p.name) >= 0) : packs
        if (pool.length === 0) return
        const p = pool[Math.floor(Math.random() * pool.length)]
        play(p.name)
    }

    property bool randomFromFavorites: false
    function toggleFavorite(packName) {
        let next = favoritePacks.slice()
        const index = next.indexOf(packName)
        if (index >= 0) next.splice(index, 1)
        else next.push(packName)
        favoritePacks = next
        save()
    }

    function loadKeyboardDevices() {
        keyboardDeviceProc.running = true
    }

    property string pendingInputDevicePath: ""

    function writeInputDevice(path) {
        if (writeInputDeviceProc.running) {
            pendingInputDevicePath = path
            return
        }
        writeInputDeviceProc.command = [
            state.pluginBin,
            "--write-file",
            state.inputDeviceFile,
            path
        ]
        writeInputDeviceProc.running = true
    }

    function selectInputDevice(path) {
        if (!path)
            return

        inputDevicePath = path
        writeInputDevice(path)

        if (trackingMode === "always" && analyticsOnlyProc.running)
            restartAnalyticsProcess()

        if (requestedPack || currentPack)
            play(requestedPack || currentPack)
    }

    property Timer soundStartupTimer: Timer {
        interval: 15000
        onTriggered: {
            state.playbackError = "Playback did not start. Check your keyboard and audio output."
            state.requestedPack = ""
            state.restartSound = false
            launchProc.running = false
            if (!launchProc.running) state.soundBusy = false
        }
    }

    property Process launchProc: Process {
        stdout: SplitParser {
            onRead: function(line) {
                if (line !== "OMAVIBES_READY" || !state.requestedPack || state.restartSound) return
                state.soundStartupTimer.stop()
                state.runtimeError = ""
                state.currentPack = state.requestedPack
                state.isPlaying = true
                state.save()
                if (state.trackingMode === "always") state.startAnalyticsProcess()
            }
        }
        stderr: SplitParser {
            onRead: function(line) {
                if (line.startsWith("Warning:")) state.playbackWarning = line
                else state.runtimeError = line
            }
        }
        onExited: function(exitCode) {
            state.soundStartupTimer.stop()
            state.soundBusy = false
            state.isPlaying = false
            if (state.restartSound && state.requestedPack) {
                state.restartSound = false
                state.startSound()
            } else if (state.requestedPack) {
                state.playbackError = state.runtimeError || "Playback stopped. Check the keyboard connection and audio output."
                state.requestedPack = ""
                state.currentPack = ""
                state.save()
            }
        }
    }

    property Process keyboardDeviceProc: Process {
        command: [state.pluginBin, "--list-devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                const devices = text.trim().split("\n").filter(Boolean).map(function(line) {
                    const parts = line.split("\t")
                    return { path: parts[0], name: parts.slice(1).join("\t") || parts[0] }
                })
                state.keyboardDevices = devices
            }
        }
        onExited: function(exitCode) {
            if (exitCode !== 0)
                console.warn("OmaVibes: failed to list keyboard devices (exit " + exitCode + ")")
        }
    }

    property Process inputDeviceReadProc: Process {
        command: ["bash", "-c", "cat \"$1\" 2>/dev/null || true", "_", state.inputDeviceFile]
        stdout: StdioCollector {
            onStreamFinished: {
                state.inputDevicePath = text.trim()
                state.inputDeviceLoaded = true
                state.restorePlayback()
                if (state.requestedPack && !state.soundBusy) state.startSound()
                if (state.trackingMode === "always") state.startAnalyticsProcess()
            }
        }
    }

    property Process writeInputDeviceProc: Process {
        onExited: function(exitCode) {
            if (exitCode !== 0) {
                console.warn("OmaVibes: failed to save keyboard input device path")
                if (!state.playbackWarning)
                    state.playbackWarning = "Warning: Could not persist keyboard selection to " + state.inputDeviceFile
            }
            if (state.pendingInputDevicePath) {
                const next = state.pendingInputDevicePath
                state.pendingInputDevicePath = ""
                state.writeInputDevice(next)
            }
        }
    }

    function load() {
        readProc.running = true
    }

    function save() {
        if (writeProc.running) { savePending = true; return }
        const payload = JSON.stringify({
            currentPack: currentPack,
            packVolumes: packVolumes,
            favoritePacks: favoritePacks,
            randomFromFavorites: randomFromFavorites,
            soundVariation: soundVariation,
            appearance: appearance,
            keyReleaseSound: keyReleaseSound
        })
        writeProc.command = [
            state.pluginBin,
            "--write-file",
            stateFile,
            payload
        ]
        writeProc.running = true
    }

    property Process writeProc: Process {
        onExited: function(exitCode) {
            if (exitCode !== 0)
                console.warn("OmaVibes: failed to save plugin state to", state.stateFile)
            if (state.savePending) { state.savePending = false; state.save() }
        }
    }

    property Process readProc: Process {
        id: readProc
        command: ["bash", "-c", "cat \"$1\" 2>/dev/null || echo '{}'", "_", state.stateFile]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text)
                    if (data.currentPack && state.packs.some(p => p.name === data.currentPack)) state.currentPack = data.currentPack
                    if (data.packVolumes) {
                        const volumes = {}
                        for (const name in data.packVolumes) if (state.packs.some(p => p.name === name)) volumes[name] = data.packVolumes[name]
                        state.packVolumes = volumes
                    }
                    if (Array.isArray(data.favoritePacks)) state.favoritePacks = data.favoritePacks.filter(name => state.packs.some(p => p.name === name))
                    if (data.randomFromFavorites !== undefined) state.randomFromFavorites = data.randomFromFavorites
                    if (["classic", "roundRobin", "dynamic", "natural"].indexOf(data.soundVariation) >= 0) state.soundVariation = data.soundVariation
                    if (["gradient", "classic"].indexOf(data.appearance)>=0) state.appearance=data.appearance
                    state.keyReleaseSound = data.keyReleaseSound === true
                    state.isPlaying = false
                    if (data.currentPack && !state.currentPack) state.stop()
                    else if ((Array.isArray(data.favoritePacks) && data.favoritePacks.length !== state.favoritePacks.length) ||
                             (data.packVolumes && Object.keys(data.packVolumes).length !== Object.keys(state.packVolumes).length)) state.save()
                } catch (e) {
                }
                state.stateLoaded = true
                state.restorePlayback()
            }
        }
    }

    // ─────────────────────────────────────────────────────────────
    // ANALYTICS
    // Data is local and stores only aggregate counts/timing.
    // The actual typed content is never stored.
    // ─────────────────────────────────────────────────────────────

    property var dailyWords: ({})
    property var dailyTypingSeconds: ({})
    property var dailyTrackedSeconds: ({})
    property var keyCounts: ({})
    property double totalKeyPresses: 0

    // onlyWhenSound = track while a soundpack is playing
    // always         = track whenever OmaVibes is loaded
    property string trackingMode: "onlyWhenSound"
    property bool trackingModePreferenceLoaded: false

    readonly property bool analyticsTrackingActive:
        trackingMode === "always" || (trackingMode === "onlyWhenSound" && isPlaying)

    function dateKeyFor(date) {
        const y = date.getFullYear()
        const m = String(date.getMonth() + 1).padStart(2, "0")
        const d = String(date.getDate()).padStart(2, "0")
        return y + "-" + m + "-" + d
    }

    function parseDateKey(key) {
        const parts = String(key).split("-")
        if (parts.length !== 3) return new Date()
        return new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2]))
    }

    function todayKey() {
        return dateKeyFor(new Date())
    }

    function dayStart(date) {
        return new Date(date.getFullYear(), date.getMonth(), date.getDate(), 0, 0, 0, 0)
    }

    function wordsOn(dayKey) {
        return Number(dailyWords[dayKey] || 0)
    }

    function todayWords() {
        return wordsOn(todayKey())
    }

    // Lifetime progression. These values are derived from the existing
    // daily aggregate data; no new persistent fields are required.
    // 25 lifetime word tiers. The progression is intentionally front-loaded
    // so early users get frequent unlocks, then spaces out for long-term play.
    readonly property var typingTiers: [
        { min: 0,        name: "Dust",               symbol: "◌" },
        { min: 500,      name: "Ember",              symbol: "◆" },
        { min: 1000,     name: "Twig",               symbol: "✦" },
        { min: 2000,     name: "Puddle",             symbol: "◇" },
        { min: 4000,     name: "Bronze I",           symbol: "●" },
        { min: 6000,     name: "Bronze II",          symbol: "●" },
        { min: 8000,     name: "Copper I",           symbol: "⬢" },
        { min: 10000,    name: "Iron I",             symbol: "⚙" },
        { min: 15000,    name: "Obsidian",            symbol: "⬟" },
        { min: 25000,    name: "Scout",               symbol: "⌖" },
        { min: 30000,    name: "Silver I",            symbol: "◇" },
        { min: 50000,    name: "Gold I",              symbol: "✪" },
        { min: 75000,    name: "Platinum II",         symbol: "◈" },
        { min: 100000,   name: "Emerald III",         symbol: "◆" },
        { min: 150000,   name: "Crystal I",           symbol: "❖" },
        { min: 250000,   name: "Warden",              symbol: "⬢" },
        { min: 400000,   name: "Diamond I",           symbol: "◇" },
        { min: 600000,   name: "Ruby III",            symbol: "◆" },
        { min: 1000000,  name: "Sapphire IV",         symbol: "◆" },
        { min: 1500000,  name: "Blademaster",         symbol: "✦" },
        { min: 2500000,  name: "Arcane Ranger",       symbol: "✧" },
        { min: 5000000,  name: "Grandmaster I",       symbol: "✪" },
        { min: 10000000, name: "Legend III",           symbol: "★" },
        { min: 15000000, name: "Ace Diamond",          symbol: "◇" },
        { min: 25000000, name: "Conqueror Platinum",  symbol: "❖" }
    ]

    function lifetimeWords() {
        let total = 0
        for (const key in dailyWords)
            total += Number(dailyWords[key] || 0)
        return total
    }

    function lifetimeTypingSeconds() {
        let total = 0
        for (const key in dailyTypingSeconds)
            total += Number(dailyTypingSeconds[key] || 0)
        return total
    }

    function lifetimeActiveDays() {
        let total = 0
        for (const key in dailyWords)
            if (Number(dailyWords[key] || 0) > 0) ++total
        return total
    }

    function lifetimeBestDay() {
        let bestWords = 0
        let bestDate = ""
        for (const key in dailyWords) {
            const words = Number(dailyWords[key] || 0)
            if (words > bestWords) {
                bestWords = words
                bestDate = key
            }
        }
        return { words: bestWords, date: bestDate }
    }

    function lifetimeLongestStreak() {
        const keys = Object.keys(dailyWords).filter(
            key => Number(dailyWords[key] || 0) > 0
        ).sort()

        if (keys.length === 0) return 0

        let best = 1
        let current = 1
        for (let i = 1; i < keys.length; ++i) {
            const prev = parseDateKey(keys[i - 1])
            const cur = parseDateKey(keys[i])
            const diff = Math.round((dayStart(cur) - dayStart(prev)) / 86400000)
            if (diff === 1) {
                ++current
                best = Math.max(best, current)
            } else {
                current = 1
            }
        }
        return best
    }

    function lifetimeTier() {
        const words = lifetimeWords()
        let current = typingTiers[0]
        for (let i = 0; i < typingTiers.length; ++i) {
            if (words >= typingTiers[i].min)
                current = typingTiers[i]
            else
                break
        }
        return current
    }

    function lifetimeTierIndex() {
        const words = lifetimeWords()
        let index = 0
        for (let i = 0; i < typingTiers.length; ++i) {
            if (words >= typingTiers[i].min) index = i
            else break
        }
        return index
    }

    function lifetimeNextTier() {
        const index = lifetimeTierIndex()
        return index + 1 < typingTiers.length
            ? typingTiers[index + 1]
            : null
    }

    function lifetimeTierProgress() {
        const words = lifetimeWords()
        const index = lifetimeTierIndex()
        const current = typingTiers[index]
        const next = lifetimeNextTier()
        if (!next) return 1
        const span = next.min - current.min
        if (span <= 0) return 1
        return Math.max(0, Math.min(1, (words - current.min) / span))
    }

    function lifetimeWordsToNextTier() {
        const next = lifetimeNextTier()
        return next ? Math.max(0, next.min - lifetimeWords()) : 0
    }

    // Lifetime key analytics. Only aggregate counts are used; no text or
    // key sequences are reconstructed here.
    // Every panel binding that shows a key figure calls these, so one data
    // update used to re-sum and re-sort keyCounts ~150 times. keyCounts is
    // only ever replaced, never edited, so compute once per object.
    readonly property var keyStatsCache: ({})

    function keyStats() {
        const cache = keyStatsCache
        if (cache.source !== keyCounts) {
            let total = 0
            const sorted = []
            for (const key in keyCounts) {
                const count = Number(keyCounts[key] || 0)
                total += count
                if (count > 0) sorted.push({ key: key, count: count })
            }
            sorted.sort(function(a, b) {
                if (b.count !== a.count) return b.count - a.count
                return a.key.localeCompare(b.key)
            })
            cache.source = keyCounts
            cache.total = total
            cache.sorted = sorted
        }
        return cache
    }

    function lifetimeKeyPresses() {
        return keyStats().total
    }

    function keyCount(keyLabel) {
        return Number(keyCounts[String(keyLabel).toUpperCase()] || 0)
    }

    function mostUsedKeys(limit) {
        return keyStats().sorted.slice(0, Math.max(0, Number(limit) || 0))
    }

    // One playful remark for today only. The bucket changes automatically
    // when today's word total crosses a threshold.
    function todayRemarkText() {
        const words = todayWords()
        const day = todayKey()

        const buckets = [
            // 0 words
            {
                max: 0,
                remarks: [
                    "Keyboard's feeling lonely today.",
                    "Not a single word. Ouch.",
                    "You really didn't need me today, huh?",
                    "The keys were waiting for you.",
                    "Absolutely nothing. Impressive!! Seeenior",
                    "Keyboard-sama has been abandoned.",
                    "Maybe tomorrow...",
                    "Not even one word? Seriously?",
                    "The keyboard has officially been ignored.",
                    "Fine. I'll pretend today never happened."
                ]
            },

            // 1–250
            {
                max: 250,
                remarks: [
                    "{words} words — Just warming up, huh?",
                    "That's... technically typing. {words} words.",
                    "{words} words — Baby steps, I guess.",
                    "We made some progress. {words} words.",
                    "{words} goblin words — a tiny little start.",
                    "Only {words} words? I'll allow it.",
                    "{words} words — The keyboard survived.",
                    "A respectable pile of potato words: {words}.",
                    "{words} words — Not terrible.",
                    "You showed up. Barely. {words} words."
                ]
            },

            // 251–500
            {
                max: 500,
                remarks: [
                    "{words} words — Okay, now we're talking.",
                    "That's actually respectable. {words} words.",
                    "{words} words — Look who's getting stuff done.",
                    "Not bad. {words} words.",
                    "{words} words — The keys are getting some exercise.",
                    "Hmm. {words} words. You're improving.",
                    "Fine. {words} words is pretty decent.",
                    "{words} words — That's a nice little banana pile.",
                    "You're becoming slightly useful. {words} words.",
                    "{words} words — Don't get too proud."
                ]
            },

            // 501–1000
            {
                max: 1000,
                remarks: [
                    "{words} words — Okay, you're cooking.",
                    "{words} words — Now we're getting somewhere.",
                    "DAMN. {words} words.",
                    "{words} words — The keyboard is putting in work.",
                    "You had a lot to say today. {words} words.",
                    "{words} words — That's some serious typing.",
                    "Alright... {words} words. I'm impressed. A little.",
                    "{words} words — That's an unhealthy amount of keyboard activity.",
                    "The keys are eating well today. {words} words.",
                    "{words} goblin words — now this is getting serious."
                ]
            },

            // 1001–1500
            {
                max: 1500,
                remarks: [
                    "{words} words — Well... someone had a lot to say.",
                    "Look at you go. {words} words.",
                    "{words} words — Keyboard-sama is getting nervous.",
                    "That's quite a workload. {words} words.",
                    "{words} words — You're starting to scare the keys.",
                    "I suppose {words} words isn't bad.",
                    "{words} words — Don't expect me to praise you too much.",
                    "{words} words — That's quite a mountain of carrot sentences.",
                    "You really kept going, huh? {words} words.",
                    "{words} words — Fine. I'm a little impressed."
                ]
            },

            // 1501–2000
            {
                max: 2000,
                remarks: [
                    "{words} words — Bro was NOT finished.",
                    "Seriously? {words} words?",
                    "{words} words — You're really keeping those keys busy.",
                    "The keyboard is working overtime for you.",
                    "{words} words — That's a whole lot of typing.",
                    "Hmm... {words} words. That's actually impressive.",
                    "{words} words — You really woke up and chose typing.",
                    "Fine. {words} words. I'll admit that's good.",
                    "{words} words — That's an entire basket of keyboard bananas.",
                    "You weren't typing. You were farming words. {words} of them."
                ]
            },

            // 2001–3000
            {
                max: 3000,
                remarks: [
                    "{words} words — Okay, commander, calm down.",
                    "{words} words — You really had things to say today.",
                    "Keyboard-sama requests a vacation. {words} words.",
                    "{words} words — You're turning this into a full-time job.",
                    "Senior... {words} words is getting ridiculous.",
                    "{words} words — I didn't say you could go this hard.",
                    "Alright, {words} words. That's genuinely impressive.",
                    "{words} words — Who gave you this much motivation?",
                    "You're on a mission today. {words} words.",
                    "{words} words — Don't look at me. I'm impressed too."
                ]
            },

            // 3001–4000
            {
                max: 4000,
                remarks: [
                    "{words} words — Bro is on a mission.",
                    "The keyboard is earning its salary. {words} words.",
                    "{words} words — Productivity buff activated.",
                    "You basically moved into the keyboard. {words} words.",
                    "{words} words — Those keys are working overtime.",
                    "Senior has entered serious typing mode. {words} words.",
                    "{words} words — Yeah... you're cooking HARD."
                ]
            },

            // 4001–10000
            {
                max: 10000,
                remarks: [
                    "BRO. {words} WORDS.",
                    "{words} words — The keyboard deserves a break.",
                    "This is getting concerning. {words} words.",
                    "{words} words — You have A LOT to say.",
                    "Keyboard abuse detected: {words} words.",
                    "{words} words — The keys need therapy.",
                    "Okay... {words} words is actually absurd."
                ]
            },

            // 10001–20000
            {
                max: 20000,
                remarks: [
                    "{words} words — Bro wrote an entire civilization.",
                    "You practically emptied the dictionary. {words} words.",
                    "{words} words — The keyboard fears you now.",
                    "This isn't typing anymore. It's warfare. {words} words.",
                    "{words} words — HOW are you still typing?",
                    "Your keyboard has entered survival mode. {words} words.",
                    "{words} words — Senior, please put the keyboard down."
                ]
            },

            // 20001–30000
            {
                max: 30000,
                remarks: [
                    "{words} words — This keyboard is fighting for its life.",
                    "{words} words — You are absolutely relentless.",
                    "Still typing? {words} words. Seriously?",
                    "{words} words — The keys have accepted their fate.",
                    "Commander, the keyboard cannot keep up. {words} words.",
                    "{words} words — At this point you're writing history.",
                    "I refuse to believe that number. {words} words."
                ]
            },

            // 30001–50000
            {
                max: 50000,
                remarks: [
                    "{words} words — Bro is writing the sequel too.",
                    "Your keyboard has officially surrendered. {words} words.",
                    "{words} words — This is no longer a normal workday.",
                    "Senior... what exactly are you writing? {words} words.",
                    "{words} words — Keyboard-sama has left the battlefield.",
                    "You didn't type all that... right? {words} words.",
                    "{words} words — This is getting legendary."
                ]
            },

            // 50001–100000
            {
                max: 100000,
                remarks: [
                    "{words} words — You didn't type. You conquered.",
                    "The keyboard deserves hazard pay. {words} words.",
                    "{words} words — At this point, you're generating literature.",
                    "Commander, the keyboard has officially surrendered. {words} words.",
                    "{words} words — You have transcended ordinary typing.",
                    "Senior... I have no idea how you did that. {words} words.",
                    "{words} words — That's not productivity anymore. That's domination."
                ]
            },

            // 100001+
            {
                max: Number.POSITIVE_INFINITY,
                remarks: [
                    "{words} words — I have no idea what to say anymore.",
                    "{words} words — The keyboard is now legally your employee.",
                    "You have broken the concept of 'a lot'. {words} words.",
                    "{words} words — Keyboard-sama requests retirement.",
                    "Senior... please. {words} words.",
                    "{words} words — This is no longer human-scale typing.",
                    "{words} words — I surrender."
                ]
            }
        ]

        let bucket = buckets[buckets.length - 1]

        for (let i = 0; i < buckets.length; ++i) {
            if (words <= buckets[i].max) {
                bucket = buckets[i]
                break
            }
        }

        let seed = 0

        for (let i = 0; i < day.length; ++i) {
            seed = ((seed * 31) + day.charCodeAt(i)) >>> 0
        }

        const remark = bucket.remarks[seed % bucket.remarks.length]

        return remark.replace(/\{words\}/g, words.toLocaleString())
    }

    // The bundled wayvibes binary owns keyboard analytics and persistence.
    // QML only controls the process mode and reads aggregate data for charts.

    function startAnalyticsProcess() {
        if (state.trackingMode !== "always") return
        if (analyticsBusy || !inputDeviceLoaded || !inputDevicePath || !trackingModePreferenceLoaded || (soundBusy && !isPlaying)) return
        analyticsBusy = true

        analyticsOnlyProc.command = [state.pluginBin, "--analytics-only", "--device-path", state.inputDevicePath]
        analyticsOnlyProc.running = true
    }

    function restartAnalyticsProcess() {
        if (state.trackingMode !== "always") return
        if (analyticsOnlyProc.running) {
            restartAnalytics = true
            analyticsOnlyProc.running = false
        } else {
            startAnalyticsProcess()
        }
    }

    function setTrackingMode(mode) {
        if (mode !== "onlyWhenSound" && mode !== "always") return
        if (trackingMode === mode) return

        trackingMode = mode

        analyticsModeWriteProc.command = [
            state.pluginBin,
            "--write-file",
            analyticsModeFile,
            mode
        ]
        analyticsModeWriteProc.running = true

        if (mode !== "always") {
            restartAnalytics = false
            analyticsOnlyProc.running = false
        }
        if (requestedPack || currentPack) {
            play(requestedPack || currentPack)
        } else if (mode === "always") {
            startAnalyticsProcess()
        } else {
            restartAnalytics = false
            analyticsOnlyProc.running = false
        }
    }

    function loadAnalytics() {
        if (!analyticsReadProc.running) analyticsReadProc.running = true
    }

    function loadTrackingMode() {
        analyticsModeReadProc.running = true
    }

    property Timer analyticsRefreshTimer: Timer {
        interval: 2000
        repeat: true
        running: state.panelOpened
        onTriggered: state.loadAnalytics()
    }

    property Process analyticsModeWriteProc: Process {
        onExited: function(exitCode) {
            if (exitCode !== 0)
                console.warn("OmaVibes: failed to save tracking mode to", state.analyticsModeFile)
        }
    }
    property Process analyticsOnlyProc: Process {
        onExited: {
            state.analyticsBusy = false
            if (state.restartAnalytics) {
                state.restartAnalytics = false
                state.startAnalyticsProcess()
            }
            if (state.requestedPack && !state.soundBusy) state.startSound()
        }
    }

    property Process analyticsModeReadProc: Process {
        id: analyticsModeReadProc
        command: ["bash", "-c", "cat \"$1\" 2>/dev/null || true", "_", state.analyticsModeFile]
        stdout: StdioCollector {
            onStreamFinished: {
                state.trackingModePreferenceLoaded = true
                const mode = String(text).trim()
                if (mode === "onlyWhenSound" || mode === "always") {
                    state.trackingMode = mode
                    if (mode === "always" && !state.isPlaying) state.startAnalyticsProcess()
                } else {
                    state.loadAnalytics()
                }
                if (state.requestedPack && !state.soundBusy) state.startSound()
            }
        }
    }

    property Process analyticsReadProc: Process {
        id: analyticsReadProc
        command: ["bash", "-c", "cat \"$1\" 2>/dev/null || echo '{}'", "_", state.analyticsStateFile]
        // Polled every 2 s. Each assignment below hands every chart and
        // figure a new object to recompute from, so skip unchanged reads.
        property string lastText: ""
        property string lastDay: ""
        stdout: StdioCollector {
            onStreamFinished: {
                // Date-dependent bindings also need a refresh after midnight,
                // even when tracking is off and the file has not changed.
                const day = state.todayKey()
                if (text === analyticsReadProc.lastText && day === analyticsReadProc.lastDay) return
                try {
                    const data = JSON.parse(text)
                    if (data.dailyWords) state.dailyWords = data.dailyWords
                    if (data.dailyTypingSeconds) state.dailyTypingSeconds = data.dailyTypingSeconds
                    if (data.dailyTrackedSeconds) state.dailyTrackedSeconds = data.dailyTrackedSeconds
                    if (data.keyCounts) state.keyCounts = data.keyCounts
                    state.totalKeyPresses = Number(data.totalKeyPresses || 0)
                    if (!state.totalKeyPresses)
                        state.totalKeyPresses = state.lifetimeKeyPresses()
                    if (!state.trackingModePreferenceLoaded &&
                        (data.trackingMode === "onlyWhenSound" || data.trackingMode === "always")) {
                        state.trackingMode = data.trackingMode
                        if (data.trackingMode === "always" && !state.isPlaying) state.startAnalyticsProcess()
                    }
                    analyticsReadProc.lastText = text
                    analyticsReadProc.lastDay = day
                } catch (e) {
                    console.log("OmaVibes analytics: could not read analytics state")
                }
            }
        }
    }

    Component.onCompleted: {
        load()
        loadKeyboardDevices()
        inputDeviceReadProc.running = true
        loadAnalytics()
        loadTrackingMode()
    }
}
