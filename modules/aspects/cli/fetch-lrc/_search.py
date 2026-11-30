import re
import unicodedata


ARTIST_SEPARATOR = re.compile(r"[,，;；、]+")


def artist_candidates(artist: str) -> list[str]:
    """Return the full artist tag followed by unique separated artist names."""
    full_artist = str(artist or "").strip()
    if not full_artist:
        return []

    candidates = [full_artist]
    seen = {full_artist.casefold()}
    for candidate in ARTIST_SEPARATOR.split(full_artist):
        candidate = candidate.strip()
        if candidate and candidate.casefold() not in seen:
            candidates.append(candidate)
            seen.add(candidate.casefold())
    return candidates


def normalize_title(title: str) -> str:
    """Normalize case, compatibility forms, and punctuation for title matching."""
    normalized = unicodedata.normalize("NFKC", str(title or "")).casefold()
    words = [
        character if unicodedata.category(character)[0] in {"L", "N"} else " "
        for character in normalized
    ]
    return " ".join("".join(words).split())


def _best_synced_result(
    results: list[dict],
    title: str,
    duration: int,
    tolerance: int,
    artists: list[str],
):
    normalized_title = normalize_title(title)
    normalized_artists = {
        candidate
        for artist in artists
        for candidate in artist_candidates(artist)
    }
    candidates = []

    for result in results:
        lyrics = result.get("syncedLyrics")
        result_title = result.get("trackName")
        result_duration = result.get("duration")
        if not lyrics or not result_title:
            continue
        if normalize_title(result_title) != normalized_title:
            continue
        try:
            duration_difference = abs(float(result_duration) - duration)
        except (TypeError, ValueError):
            continue
        if duration_difference > tolerance:
            continue

        result_artists = artist_candidates(result.get("artistName", ""))
        artist_match = bool(
            normalized_artists.intersection(
                normalize_title(candidate) for candidate in result_artists
            )
        )
        candidates.append((not artist_match, duration_difference, lyrics))

    if candidates:
        return min(candidates, key=lambda candidate: candidate[:2])[2]
    return None


def find_synced_lyrics(
    artist: str,
    title: str,
    duration: int,
    tolerance: int,
    api_get,
):
    """Try artist variants first, then a constrained title-only fallback."""
    artists = artist_candidates(artist)
    for artist_name in artists:
        hit = api_get(
            "get",
            {
                "artist_name": artist_name,
                "track_name": title,
                "duration": duration,
            },
        )
        if hit and hit.get("syncedLyrics"):
            return hit["syncedLyrics"]

    for artist_name in artists:
        results = api_get(
            "search",
            {"artist_name": artist_name, "track_name": title},
        ) or []
        lyrics = _best_synced_result(results, title, duration, tolerance, artists)
        if lyrics:
            return lyrics

    results = api_get("search", {"track_name": title}) or []
    return _best_synced_result(results, title, duration, tolerance, artists)
