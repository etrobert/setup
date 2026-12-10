import json

from yt_dlp.extractor.common import InfoExtractor


class BoyFriendTVIE(InfoExtractor):
    _VALID_URL = r"https?://(?:www\.)?boyfriendtv\.com/videos/(?P<id>\d+)"

    def _real_extract(self, url):
        video_id = self._match_id(url)
        # Cloudflare challenges non-browser TLS fingerprints
        webpage = self._download_webpage(url, video_id, impersonate=True)
        hls_template = json.loads(
            self._search_regex(r'"hlsAuto"\s*:\s*("[^"]+")', webpage, "HLS URL")
        )
        return {
            "id": video_id,
            "title": self._og_search_title(webpage),
            "formats": self._extract_m3u8_formats(
                f"{hls_template}.m3u8", video_id, "mp4"
            ),
        }
