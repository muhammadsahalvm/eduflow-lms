import { VIDEO_PROVIDERS, type VideoProvider } from '../constants/enums';

export interface NormalizedVideo {
  url: string | null;
  provider: VideoProvider;
}

const DRIVE_HOSTS = new Set(['drive.google.com', 'docs.google.com']);
const YOUTUBE_HOSTS = new Set(['www.youtube.com', 'youtube.com', 'm.youtube.com', 'youtu.be']);

function driveFileId(value: string, host: string): string | null {
  if (!DRIVE_HOSTS.has(host)) return null;

  const pathMatch = value.match(/\/file\/d\/([A-Za-z0-9_-]+)/);
  if (pathMatch) return pathMatch[1];

  const idMatch = value.match(/[?&]id=([A-Za-z0-9_-]+)/);
  return idMatch ? idMatch[1] : null;
}

function youtubeId(value: string, host: string): string | null {
  if (host === 'youtu.be') {
    const match = value.match(/^\/([A-Za-z0-9_-]+)/);
    return match ? match[1] : null;
  }
  if (!YOUTUBE_HOSTS.has(host)) return null;

  const watch = value.match(/[?&]v=([A-Za-z0-9_-]+)/);
  if (watch) return watch[1];

  const short = value.match(/\/(?:embed|shorts|live)\/([A-Za-z0-9_-]+)/);
  return short ? short[1] : null;
}

/**
 * Normalises lesson video links so clients can render the right player.
 * Google Drive share links become embeddable preview URLs; YouTube watch links
 * become embed URLs. Other URLs are left untouched and marked DIRECT.
 */
export const normalizeVideoUrl = (input: unknown): NormalizedVideo => {
  if (typeof input !== 'string' || !input.trim()) {
    return { url: null, provider: VIDEO_PROVIDERS.DIRECT };
  }

  const raw = input.trim();
  if (raw.includes('<iframe') || raw.startsWith('<')) {
    return { url: raw, provider: VIDEO_PROVIDERS.DIRECT };
  }

  try {
    const parsed = new URL(raw);
    const host = parsed.hostname.toLowerCase();

    const driveId = driveFileId(`${parsed.pathname}${parsed.search}`, host);
    if (driveId) {
      return {
        url: `https://drive.google.com/file/d/${driveId}/preview`,
        provider: VIDEO_PROVIDERS.GOOGLE_DRIVE,
      };
    }
    if (host === 'drive.google.com' && parsed.pathname.startsWith('/embeddedplayer/')) {
      return { url: raw, provider: VIDEO_PROVIDERS.GOOGLE_DRIVE };
    }

    const ytId = youtubeId(`${parsed.pathname}${parsed.search}`, host);
    if (ytId) {
      return {
        url: `https://www.youtube.com/embed/${ytId}`,
        provider: VIDEO_PROVIDERS.YOUTUBE,
      };
    }
  } catch {
    // Not a full URL - leave it as-is for clients that support local paths.
  }

  return { url: raw, provider: VIDEO_PROVIDERS.DIRECT };
};
