import QtQuick
import QtTest
import "../config/services/Lyrics.js" as Lyrics

TestCase {
    name: "Lyrics"

    function test_local_lyrics_path() {
        compare(Lyrics.localLyricsPath("file:///music/Artist%20-%20Song.mp3"),
                "/music/Artist - Song.lrc");
        compare(Lyrics.localLyricsPath("https://example.invalid/song.mp3"), "");
        compare(Lyrics.localLyricsPath("file://server/music/song.mp3"), "");
    }

    function test_parse_timestamped_lines() {
        const lines = Lyrics.parse("[ar:Artist]\n[offset:-100]\n[00:01.2][00:02.34] First line\n[00:03.456]Second line");
        compare(lines.length, 3);
        compare(lines[0].timeMs, 1100);
        compare(lines[0].text, "First line");
        compare(lines[1].timeMs, 2240);
        compare(lines[2].timeMs, 3356);
    }

    function test_line_selection_by_position() {
        const lines = Lyrics.parse("[00:01.00]First\n[00:02.00]Second\n[00:05.00]Third");
        compare(Lyrics.lineIndexAt(lines, 999), -1);
        compare(Lyrics.lineIndexAt(lines, 1000), 0);
        compare(Lyrics.lineIndexAt(lines, 4999), 1);
        compare(Lyrics.lineIndexAt(lines, 5000), 2);
    }
}
