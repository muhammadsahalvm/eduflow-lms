import { describe, expect, it } from 'vitest';
import { normalizeVideoUrl } from './videoUrl';

describe('normalizeVideoUrl', () => {
  it('converts a Google Drive share link to a preview URL', () => {
    const result = normalizeVideoUrl(
      'https://drive.google.com/file/d/1AbC123_xY/view?usp=sharing'
    );
    expect(result).toEqual({
      url: 'https://drive.google.com/file/d/1AbC123_xY/preview',
      provider: 'GOOGLE_DRIVE',
    });
  });

  it('converts a Drive open?id link', () => {
    const result = normalizeVideoUrl('https://drive.google.com/open?id=abcDEF-123');
    expect(result.provider).toBe('GOOGLE_DRIVE');
    expect(result.url).toBe('https://drive.google.com/file/d/abcDEF-123/preview');
  });

  it('converts YouTube watch links to embed URLs', () => {
    expect(normalizeVideoUrl('https://www.youtube.com/watch?v=dQw4w9WgXcQ')).toEqual({
      url: 'https://www.youtube.com/embed/dQw4w9WgXcQ',
      provider: 'YOUTUBE',
    });
  });

  it('keeps other URLs as direct links', () => {
    expect(normalizeVideoUrl('https://example.com/lesson.mp4')).toEqual({
      url: 'https://example.com/lesson.mp4',
      provider: 'DIRECT',
    });
  });

  it('handles empty input', () => {
    expect(normalizeVideoUrl(undefined)).toEqual({ url: null, provider: 'DIRECT' });
    expect(normalizeVideoUrl('   ')).toEqual({ url: null, provider: 'DIRECT' });
  });
});
