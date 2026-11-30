.pragma library

function localLyricsPath(url) {
    const value = String(url || "");
    if (!value.startsWith("file://"))
        return "";

    try {
        const path = decodeURIComponent(value.slice("file://".length));
        if (!path.startsWith("/"))
            return "";
        return path.replace(/\.[^/.]+$/, "") + ".lrc";
    } catch (error) {
        return "";
    }
}

function parse(text) {
    const entries = [];
    let offset = 0;
    const rows = String(text || "").replace(/\r/g, "").split("\n");

    for (const row of rows) {
        const offsetMatch = row.match(/^\[offset:([+-]?\d+)\]/i);
        if (offsetMatch) {
            offset = Number(offsetMatch[1]);
            continue;
        }

        const timestamps = [];
        const pattern = /\[(\d+):([0-5]\d)(?:[.:](\d{1,3}))?\]/g;
        let match;
        while ((match = pattern.exec(row)) !== null) {
            const fraction = match[3] || "";
            const milliseconds = fraction.length === 1
                ? Number(fraction) * 100
                : fraction.length === 2
                    ? Number(fraction) * 10
                    : Number(fraction || 0);
            timestamps.push(
                (Number(match[1]) * 60 + Number(match[2])) * 1000 + milliseconds
            );
        }

        if (!timestamps.length)
            continue;

        const lyric = row.replace(pattern, "").trim();
        if (!lyric)
            continue;
        for (const timeMs of timestamps)
            entries.push({ timeMs: Math.max(0, timeMs + offset), text: lyric });
    }

    entries.sort((a, b) => a.timeMs - b.timeMs);
    return entries;
}

function lineIndexAt(lines, positionMs) {
    let low = 0;
    let high = lines.length - 1;
    let result = -1;

    while (low <= high) {
        const middle = Math.floor((low + high) / 2);
        if (lines[middle].timeMs <= positionMs) {
            result = middle;
            low = middle + 1;
        } else {
            high = middle - 1;
        }
    }
    return result;
}
