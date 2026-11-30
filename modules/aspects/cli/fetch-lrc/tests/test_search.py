import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from _search import artist_candidates, find_synced_lyrics


TITLE = "Никогда опять (feat. noa)"
ARTIST = "PHARAOH， NOA"


def result(
    track_name=TITLE,
    artist_name="PHARAOH",
    duration=194,
    synced_lyrics="[00:00.00]test fixture",
):
    return {
        "trackName": track_name,
        "artistName": artist_name,
        "duration": duration,
        "syncedLyrics": synced_lyrics,
    }


class SearchTests(unittest.TestCase):
    def test_artist_candidates_keep_full_tag_then_split_names(self):
        self.assertEqual(
            artist_candidates(ARTIST),
            ["PHARAOH， NOA", "PHARAOH", "NOA"],
        )
        self.assertEqual(artist_candidates("PHARAOH, PHARAOH"), ["PHARAOH, PHARAOH", "PHARAOH"])

    def test_exact_lookup_tries_split_artist(self):
        calls = []

        def api_get(endpoint, params):
            calls.append((endpoint, params))
            if endpoint == "get" and params["artist_name"] == "PHARAOH":
                return result()
            return None

        lyrics = find_synced_lyrics(ARTIST, TITLE, 194, 5, api_get)
        self.assertEqual(lyrics, "[00:00.00]test fixture")
        self.assertEqual(
            [call[1]["artist_name"] for call in calls],
            ["PHARAOH， NOA", "PHARAOH"],
        )

    def test_fuzzy_lookup_finds_regression_track_by_split_artist(self):
        def api_get(endpoint, params):
            if endpoint == "search" and params.get("artist_name") == "PHARAOH":
                return [result(track_name="Никогда Опять (feat. noa)")]
            return None

        self.assertEqual(
            find_synced_lyrics(ARTIST, TITLE, 194, 5, api_get),
            "[00:00.00]test fixture",
        )

    def test_title_only_fallback_normalizes_title_and_prefers_artist_match(self):
        def api_get(endpoint, params):
            if endpoint == "search" and "artist_name" not in params:
                return [
                    result(artist_name="Unrelated Artist"),
                    result(track_name="Different title", artist_name="PHARAOH"),
                    result(artist_name="PHARAOH"),
                ]
            return None

        self.assertEqual(
            find_synced_lyrics(ARTIST, TITLE, 194, 5, api_get),
            "[00:00.00]test fixture",
        )

    def test_title_only_fallback_rejects_mismatched_title_or_duration(self):
        def api_get(endpoint, params):
            if endpoint == "search" and "artist_name" not in params:
                return [
                    result(track_name="A different track"),
                    result(duration=200),
                ]
            return None

        self.assertIsNone(find_synced_lyrics(ARTIST, TITLE, 194, 5, api_get))


if __name__ == "__main__":
    unittest.main()
