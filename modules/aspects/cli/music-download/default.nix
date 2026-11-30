{ den, ... }:
{
  den.aspects.music-download.homeManager =
    { config, lib, pkgs, ... }:
    let
      fetchLrc = pkgs.callPackage ../fetch-lrc/_package.nix { };
      makeDownloader =
        { name, album ? false }:
        pkgs.writeShellApplication {
          inherit name;
          runtimeInputs = [
            pkgs.yt-dlp
            fetchLrc
          ];
          text = ''
            usage() {
              printf 'Usage: %s [--no-lyrics] <URL>\n' "''${0##*/}"
            }

            no_lyrics=false
            url=""
            while (($#)); do
              case "$1" in
                --no-lyrics)
                  no_lyrics=true
                  ;;
                -h|--help)
                  usage
                  exit 0
                  ;;
                --*)
                  printf 'error: unknown option: %s\n' "$1" >&2
                  usage >&2
                  exit 2
                  ;;
                *)
                  if [[ -n "$url" ]]; then
                    printf 'error: expected one URL\n' >&2
                    usage >&2
                    exit 2
                  fi
                  url="$1"
                  ;;
              esac
              shift
            done

            if [[ -z "$url" ]]; then
              printf 'error: a URL is required\n' >&2
              usage >&2
              exit 2
            fi

            music_dir=${lib.escapeShellArg config.xdg.userDirs.music}
            mkdir -p "$music_dir"

            yt_dlp_args=(
              -x
              --audio-format mp3
              --embed-thumbnail
              --embed-metadata
              --cookies-from-browser firefox
              -P "$music_dir"
              --print after_move:filepath
            )
            ${
              if album then
                ''
                  yt_dlp_args+=(
                    --parse-metadata "playlist_index:%(track_number)s"
                    --parse-metadata "playlist_title:%(album)s"
                    -o "%(album_artist|artist)s - %(playlist_title)s/%(playlist_index)02d - %(title)s.%(ext)s"
                  )
                ''
              else
                ''
                  yt_dlp_args+=(
                    -o "%(artist)s - %(title)s.%(ext)s"
                  )
                ''
            }

            downloaded="$(yt-dlp "''${yt_dlp_args[@]}" "$url")"
            if [[ "$no_lyrics" == true ]]; then
              printf '%s\n' "$downloaded"
              exit 0
            fi

            lyrics_failed=false
            while IFS= read -r mp3; do
              [[ -n "$mp3" ]] || continue
              case "$mp3" in
                *.mp3|*.MP3) ;;
                *) continue ;;
              esac
              if ! fetch-lrc "$mp3"; then
                lyrics_failed=true
              fi
            done <<< "$downloaded"

            if [[ "$lyrics_failed" == true ]]; then
              exit 1
            fi
          '';
        };
    in
    {
      home.packages = [
        (makeDownloader { name = "download-track"; })
        (makeDownloader {
          name = "download-album";
          album = true;
        })
      ];
    };
}
