import { act, render } from '@testing-library/react'
import { describe, expect, it, vi } from 'vitest'

vi.mock('@/lib/device-capability', () => ({
  shouldDisableVideoBackground: () => false,
  prefersReducedMotion: () => false,
}))

vi.mock('@/contexts/LenisContext', () => ({
  useLenisContext: () => ({ lenis: null }),
}))

vi.mock('@/lib/scroll-video-sync', () => ({
  attachScrollVideoSync: () => () => {},
}))

import { SiteBgVideo } from '@/app/_components/public/SiteBgVideo'

describe('SiteBgVideo opacity', () => {
  it('applies the configured opacity to the video wrapper', async () => {
    const { container } = render(<SiteBgVideo opacity={0.8} />)
    await act(async () => {})
    const wrap = container.querySelector('[data-draft-target="bg-video-wrap"]') as HTMLElement
    expect(wrap).toBeTruthy()
    expect(wrap.style.opacity).toBe('0.8')
  })

  it('uses the custom video src when provided', async () => {
    const { container } = render(<SiteBgVideo src="https://cdn.example/custom.mp4" />)
    await act(async () => {})
    const video = container.querySelector('[data-draft-target="bg-video"]') as HTMLVideoElement
    expect(video).toBeTruthy()
    expect(video.getAttribute('src')).toBe('https://cdn.example/custom.mp4')
  })

  it('does not render when disabled', async () => {
    const { container } = render(<SiteBgVideo src="https://cdn.example/custom.mp4" enabled={false} />)
    await act(async () => {})
    expect(container.querySelector('[data-draft-target="bg-video"]')).toBeNull()
  })
  it('shows the stored image when video is disabled', () => {
    const { container } = render(<SiteBgVideo enabled={false} imageUrl="/brand/new-backdrop.webp" imageOpacity={0.65} />)
    const image = container.querySelector<HTMLElement>('[data-draft-target="bg-image"]')
    expect(image).toBeVisible()
    expect(image?.style.backgroundImage).toContain('/brand/new-backdrop.webp')
    expect(image?.style.opacity).toBe('0.65')
    expect(container.querySelector('video')).toBeNull()
  })

  it('does not replace the stored image with the bundled video', () => {
    const { container } = render(<SiteBgVideo imageUrl="/brand/new-backdrop.webp" />)
    expect(container.querySelector('[data-draft-target="bg-image"]')).toBeVisible()
    expect(container.querySelector('video')).toBeNull()
  })

  it('shows the stored image if explicitly configured video fails', () => {
    const { container } = render(<SiteBgVideo src="/brand/custom.mp4" imageUrl="/brand/new-backdrop.webp" />)
    const video = container.querySelector('video')
    expect(video).toBeTruthy()
    act(() => video?.dispatchEvent(new Event('error')))
    expect(container.querySelector('video')).toBeNull()
    expect(container.querySelector('[data-draft-target="bg-image"]')).toBeVisible()
  })

  it('uses the image on a compact phone without requesting desktop video', () => {
    const previous = window.matchMedia
    try {
      window.matchMedia = vi.fn().mockImplementation((query: string) => ({
        matches: query === '(max-width: 767px)',
        addEventListener: vi.fn(),
        removeEventListener: vi.fn(),
      }))
      const { container } = render(<SiteBgVideo src="/brand/custom.mp4" imageUrl="/brand/new-backdrop.webp" />)
      expect(container.querySelector('[data-draft-target="bg-image"]')).toBeVisible()
      expect(container.querySelector('video')).toBeNull()
    } finally {
      window.matchMedia = previous
    }
  })

})
