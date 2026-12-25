pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Shared PipeWire audio state for the bar volume widget, the control center
// and the output-device page.
Singleton {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource

    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false

    // PipeWire can report the sink as the default source when no input exists.
    readonly property bool micAvailable: !!source && !!source.audio && !source.isSink
    readonly property real micVolume: micAvailable ? source.audio.volume : 0
    readonly property bool micMuted: micAvailable ? source.audio.muted : false

    // Hardware output sinks, sorted by their display name.
    readonly property var outputs: {
        const all = Pipewire.nodes.values;
        const list = [];
        for (let i = 0; i < all.length; i++) {
            const node = all[i];
            if (!node.isSink || node.isStream || !node.audio)
                continue;
            list.push(node);
        }
        list.sort((a, b) => {
            const an = root.displayName(a).toLowerCase();
            const bn = root.displayName(b).toLowerCase();
            return an.localeCompare(bn) || (a.id - b.id);
        });
        return list;
    }

    readonly property var tracked: {
        const list = [];
        const add = node => {
            if (node && list.indexOf(node) < 0)
                list.push(node);
        };
        add(root.sink);
        add(root.source);
        for (let i = 0; i < root.outputs.length; i++)
            add(root.outputs[i]);
        return list;
    }

    readonly property string outputName: root.sink
        ? root.displayName(root.sink) : "No output device"

    PwObjectTracker {
        objects: root.tracked
    }

    function displayName(node) {
        if (!node)
            return "";
        return node.description || node.nickname || node.name || "Unknown audio device";
    }

    function setOutput(node) {
        if (node && node.isSink)
            Pipewire.preferredDefaultAudioSink = node;
    }

    function setVolume(v) {
        if (root.sink && root.sink.audio)
            root.sink.audio.volume = Math.max(0, Math.min(1, v));
    }

    function toggleMute() {
        if (root.sink && root.sink.audio)
            root.sink.audio.muted = !root.sink.audio.muted;
    }

    function setMicVolume(v) {
        if (root.micAvailable)
            root.source.audio.volume = Math.max(0, Math.min(1, v));
    }

    function toggleMicMute() {
        if (root.micAvailable)
            root.source.audio.muted = !root.source.audio.muted;
    }
}
