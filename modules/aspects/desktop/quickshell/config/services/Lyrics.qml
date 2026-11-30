pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import "Lyrics.js" as LyricsParser

Singleton {
    id: root

    readonly property var player: {
        const players = Mpris.players.values;
        return players.find(p => p.isPlaying) || players[0] || null;
    }
    readonly property string sourceUrl: {
        if (!player || !player.metadata)
            return "";
        return String(player.metadata["xesam:url"] || "");
    }
    readonly property string lyricsPath: LyricsParser.localLyricsPath(sourceUrl)
    property var lines: []
    readonly property bool isPlaying: player !== null && player.isPlaying
    readonly property int lineIndex: player
        ? LyricsParser.lineIndexAt(lines, Number(player.position) * 1000)
        : -1
    readonly property var currentLine: lineIndex >= 0 ? lines[lineIndex] : null

    function reloadLyrics() {
        lines = [];
        if (lyricsPath)
            lyricFile.reload();
    }

    onLyricsPathChanged: reloadLyrics()
    Component.onCompleted: reloadLyrics()

    Timer {
        running: root.player !== null && root.isPlaying
        interval: 500
        repeat: true
        onTriggered: root.player.positionChanged()
    }

    FileView {
        id: lyricFile
        path: root.lyricsPath

        onLoaded: root.lines = LyricsParser.parse(text())
        onLoadFailed: error => {
            root.lines = [];
            if (root.lyricsPath)
                console.warn("[lyrics] Could not load", root.lyricsPath, error);
        }
    }
}
