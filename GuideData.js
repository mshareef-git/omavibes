.pragma library

var topics = [
    {
        id: "playback", title: "Use OmaVibes", summary: "Playback, search, favorites, and volume",
        sections: [
            {heading: "Choose a sound", body: "Select a pack to start. Select it again, or use Turn Off, to stop. The status changes to Sound On only after playback starts."},
            {heading: "Search and test", body: "Search is focused when you open the panel. Choosing a pack moves focus away so you can type to hear it. Stopping playback returns focus to Search. Click Search whenever you want to filter again."},
            {heading: "Keep what you use", body: "Heart a pack to save it. The heart beside Settings filters the list to favorites. Settings → Random playback chooses whether Random uses all packs or favorites."},
            {heading: "Set the level", body: "Volume runs from 1 to 10 and is remembered for each pack. Changes apply during playback. Pack loudness is balanced, and peak protection limits distortion. Your system also has a separate Wayvibes application volume."}
        ]
    },
    {
        id: "sound", title: "Sound controls", summary: "Variation, release sounds, and custom packs",
        sections: [
            {heading: "Choose the behavior", body: "Classic keeps each key's original sample and pitch. Round Robin cycles through compatible ordinary-key samples. Dynamic keeps the mapping and varies pitch and volume. Natural shuffles samples without immediate repetition and adds the same variation. Pitch varies by up to ±7%; volume by up to ±8%."},
            {heading: "Preserve the key", body: "Variation leaves special-key mappings intact. A pack with one compatible sample reuses it. Loudness balancing and peak protection apply in every mode."},
            {heading: "Key Release Sound", body: "Off plays sounds on key-down only. On adds a simulated sound on key-up, including Space, Enter, Backspace, and modifiers. Only confidently detected two-click recordings are split. Other recordings keep the complete press. Release uses a 70% base level with balancing for quiet upstrokes; long effects receive a short, faded release."},
            {heading: "Know the source", body: "Custom packs under ~/wayvibes take precedence. Missing custom recordings fall back to the bundled pack. Custom recordings can therefore differ from files you open in the bundled packs folder. At extreme overlap, new triggers may be skipped so existing sounds can finish."}
        ]
    },
    {
        id: "activity", title: "Activity & Profile", summary: "Trends, the yearly calendar, letters, and milestones",
        sections: [
            {heading: "Read a period", body: "Activity → Overview has Week, Month, and Year views. Use the arrows to move through history. Today returns to the current period. Hover the trend chart for a value. Switch between Words and Time. In Year view, click a point to open that month."},
            {heading: "Read the calendar", body: "Each square is one day. Browse past years with the arrows. Hover for estimated words and typing time. Click a day to inspect its month. Color intensity is relative to the selected year; future days are left empty."},
            {heading: "Use Letter Lab", body: "The donut shows the five most-used letter keys and groups the rest as Other. Hover a segment or select its legend row. The leaderboard shows the top ten letters. These are lifetime physical A–Z key counts, separate from Overview's date filter."},
            {heading: "Read your progress", body: "Profile shows rank, progress to the next tier, current and best streaks, personal records, and milestones. Within reach highlights an unfinished milestone. Open All milestones for the full list. Rank is based on lifetime estimated words."}
        ]
    },
    {
        id: "metrics", title: "Measurements & privacy", summary: "What the numbers mean and what is stored",
        sections: [
            {heading: "Words are estimates", body: "OmaVibes counts physical key activity and word boundaries. It does not read actual text. Shortcuts, editing, keyboard layout, and input methods can affect the estimate. The app does not measure writing quality, accuracy, or completed work."},
            {heading: "Time is inferred", body: "Typing time is inferred from gaps between key-down events. Up to five seconds between presses counts toward active typing. Longer gaps up to sixty seconds include a short-pause portion. Breaks beyond sixty seconds are excluded. This is not total time spent at the computer."},
            {heading: "Compare the same span", body: "Active days mean days with estimated words. Averages exclude future calendar days. Period comparisons use matching elapsed portions of the current and previous period. There is no percentage when the comparison period has no words."},
            {heading: "Interpret the letter charts", body: "Letter Lab excludes Space, modifiers, and non-letter keys. Top-five share describes concentration. Letter diversity is Shannon entropy: zero means all recorded letters were the same key; about 4.70 bits is an equal distribution across all 26 keys. The rank–frequency curve uses logarithmic axes. These are descriptions of key use, not language or accuracy scores."},
            {heading: "Keep the boundary clear", body: "Statistics stay on the device. Actual text, key sequences, and per-key timestamps are not stored. The default statistics file is ~/.local/state/omarchy/omavibes-analytics.json. Settings → Tracking chooses collection while sounds are on or whenever OmaVibes is enabled. Key releases do not add to the counts."}
        ]
    },
    {
        id: "troubleshooting", title: "Troubleshoot sound", summary: "Keyboard access, low volume, and different recordings",
        sections: [
            {heading: "Check the simple things", body: "Choose your keyboard in Settings → Keyboard input. Select a pack. Check the pack volume, system output device, mute state, and the separate Wayvibes application volume. A low application volume can make OmaVibes quieter than a media player."},
            {heading: "Check input access", body: "If your user lacks keyboard input permissions, add it to the input group in a terminal:", command: "sudo usermod -aG input $USER"},
            {heading: "Start a fresh session", body: "Save your work, then log out through the Omarchy system menu and log back in. You can reboot instead. A shell restart alone does not refresh group membership. Return to Keyboard input and select your device."},
            {heading: "Compare deliberately", body: "For the closest comparison with a recording, choose Classic and turn Key Release Sound off. Loudness balancing and peak protection still apply. Check for a matching custom pack under ~/wayvibes. If a keyboard is disconnected, reconnect it and choose it again. Read any playback error shown on Home before changing other settings."}
        ]
    }
]
function topic(id) {
    for (var i=0;i<topics.length;i++) if(topics[i].id===id) return topics[i]
    return {title:"Guide",sections:[]}
}
