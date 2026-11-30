{ writers, python3Packages }:

writers.writePython3Bin "fetch-lrc"
  {
    libraries = [ python3Packages.mutagen ];
    flakeIgnore = [
      "E501"
      "E203"
      "W503"
    ];
  }
  ''
    """Download a synced .lrc lyrics file for an MP3, using its tags and duration.

    The .lrc is written next to the MP3 with the same base name.
    Lyrics come from LRCLIB (https://lrclib.net), which needs no API key.
    """
    import argparse
    import json
    import sys
    import urllib.error
    import urllib.parse
    import urllib.request
    from pathlib import Path

    import mutagen

    API = "https://lrclib.net/api"
    USER_AGENT = "fetch-lrc/0.1.0 (https://lrclib.net)"


    def read_metadata(path: Path) -> tuple[str, str, int]:
        """Return (artist, title, duration_seconds) from the MP3."""
        audio = mutagen.File(path, easy=True)
        if audio is None or audio.info is None:
            raise ValueError(f"Could not read audio metadata from {path}")

        def first(key: str) -> str:
            values = audio.tags.get(key) if audio.tags else None
            return values[0].strip() if values else ""

        artist, title = first("artist"), first("title")
        if not artist or not title:
            raise ValueError(
                f"Missing artist/title tag (artist={artist!r}, title={title!r})"
            )
        return artist, title, round(audio.info.length)


    def api_get(endpoint: str, params: dict):
        """GET a JSON endpoint; returns None on 404."""
        url = f"{API}/{endpoint}?{urllib.parse.urlencode(params)}"
        req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
        try:
            with urllib.request.urlopen(req, timeout=15) as resp:
                return json.load(resp)
        except urllib.error.HTTPError as e:
            if e.code == 404:
                return None
            raise


    def find_synced_lyrics(artist: str, title: str, duration: int, tolerance: int):
        # 1. Exact lookup (LRCLIB matches duration within +/- 2 seconds).
        hit = api_get(
            "get",
            {"artist_name": artist, "track_name": title, "duration": duration},
        )
        if hit and hit.get("syncedLyrics"):
            return hit["syncedLyrics"]

        # 2. Fuzzy search, pick the closest duration that has synced lyrics.
        results = api_get("search", {"artist_name": artist, "track_name": title}) or []
        candidates = [
            r
            for r in results
            if r.get("syncedLyrics")
            and r.get("duration") is not None
            and abs(r["duration"] - duration) <= tolerance
        ]
        if candidates:
            best = min(candidates, key=lambda r: abs(r["duration"] - duration))
            return best["syncedLyrics"]
        return None


    def main(argv=None) -> int:
        p = argparse.ArgumentParser(description="Download a synced .lrc lyrics file for an MP3 using its tags and duration.")
        p.add_argument("mp3", type=Path, help="Path to the MP3 file")
        p.add_argument("-f", "--force", action="store_true",
                       help="Overwrite an existing .lrc file")
        p.add_argument("-t", "--tolerance", type=int, default=5,
                       help="Max duration difference in seconds for fuzzy matches (default: 5)")
        args = p.parse_args(argv)

        mp3: Path = args.mp3
        if not mp3.is_file():
            print(f"error: {mp3} is not a file", file=sys.stderr)
            return 1

        lrc = mp3.with_suffix(".lrc")
        if lrc.exists() and not args.force:
            print(f"{lrc} already exists (use --force to overwrite)", file=sys.stderr)
            return 1

        try:
            artist, title, duration = read_metadata(mp3)
            print(f"Looking up: {artist} - {title} ({duration}s)")
            lyrics = find_synced_lyrics(artist, title, duration, args.tolerance)
        except (ValueError, urllib.error.URLError, mutagen.MutagenError) as e:
            print(f"error: {e}", file=sys.stderr)
            return 1

        if not lyrics:
            print("No synced lyrics found.", file=sys.stderr)
            return 2

        lrc.write_text(lyrics, encoding="utf-8")
        print(f"Saved {lrc}")
        return 0


    if __name__ == "__main__":
        sys.exit(main())
  ''
