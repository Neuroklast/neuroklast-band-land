'use client'

import { useEffect, useRef, useState } from 'react'
import {
  DEFAULT_BACKGROUND_VIDEO_OPACITY,
  DEFAULT_BACKGROUND_IMAGE_OPACITY,
  DEFAULT_SITE_BACKGROUND_VIDEO,
  parseBackgroundVideoOpacity,
} from '@/lib/background-config'
import { prefersReducedMotion, shouldDisableVideoBackground } from '@/lib/device-capability'
import { useLenisContext } from '@/contexts/LenisContext'
import { attachScrollVideoSync } from '@/lib/scroll-video-sync'

export function SiteBgVideo({
  src,
  opacity,
  enabled = true,
  imageUrl,
  imageOpacity,
}: {
  src?: string
  opacity?: number
  enabled?: boolean
  imageUrl?: string
  imageOpacity?: number
}) {
  const videoRef = useRef<HTMLVideoElement>(null)
  const { lenis } = useLenisContext()
  const [on, setOn] = useState(false)
  const [compact, setCompact] = useState(false)
  const [failedVideoSrc, setFailedVideoSrc] = useState<string>()
  const videoSrc = src?.trim() || (imageUrl ? undefined : DEFAULT_SITE_BACKGROUND_VIDEO)
  const showVideo = Boolean(enabled && on && videoSrc && failedVideoSrc !== videoSrc)
  const staticOpacity = parseBackgroundVideoOpacity(imageOpacity, DEFAULT_BACKGROUND_IMAGE_OPACITY)
  const videoOpacity = parseBackgroundVideoOpacity(opacity, DEFAULT_BACKGROUND_VIDEO_OPACITY)

  useEffect(() => {
    // Scrubbing a full-resolution MP4 downloads multiple large byte ranges.
    // Narrow mobile viewports get a CSS-only cinematic background instead.
    const media = typeof window.matchMedia === 'function'
      ? window.matchMedia('(max-width: 767px)')
      : null
    const update = () => {
      const isCompact = media?.matches ?? false
      setCompact(isCompact)
      setOn(enabled && !isCompact && !shouldDisableVideoBackground() && !prefersReducedMotion())
    }
    update()
    media?.addEventListener?.('change', update)
    return () => media?.removeEventListener?.('change', update)
  }, [enabled])

  useEffect(() => {
    if (!showVideo) return
    const video = videoRef.current
    if (!video) return

    const detach = attachScrollVideoSync({
      video,
      lenis: lenis
        ? {
            on: (e, cb) => {
              lenis.on(e, cb as (instance: { scroll: number; progress: number }) => void)
            },
            off: (e, cb) => {
              lenis.off(e, cb as (instance: { scroll: number; progress: number }) => void)
            },
            getScroll: () => lenis.scroll,
            getProgress: () => lenis.progress,
          }
        : null,
      minDeltaSec: 1 / 30,
    })

    return detach
  }, [showVideo, videoSrc, lenis])

  return (
    <>
      <div
        aria-hidden
        data-draft-target="bg-image"
        className="pointer-events-none fixed inset-0 bg-cover bg-center bg-no-repeat"
        style={{
          zIndex: 'var(--z-bg-image)',
          display: imageUrl && !showVideo ? undefined : 'none',
          backgroundImage: imageUrl ? `url(${JSON.stringify(imageUrl)})` : undefined,
          opacity: staticOpacity,
        }}
      />
      {compact && enabled && !imageUrl ? (
        <div
          aria-hidden
          data-draft-target="bg-mobile-static"
          className="pointer-events-none fixed inset-0 sm:hidden"
          style={{
            zIndex: 'var(--z-bg-video, 1)',
            opacity: videoOpacity,
            background: 'radial-gradient(ellipse 85% 60% at 50% 40%, rgba(93, 7, 17, 0.25), transparent 80%), linear-gradient(145deg, #0a080a, #030305 75%)',
          }}
        />
      ) : null}
      {showVideo ? <div
      aria-hidden
      className="pointer-events-none fixed inset-0"
      data-draft-target="bg-video-wrap"
      style={{ zIndex: 'var(--z-bg-video, 1)', contain: 'layout paint', opacity: videoOpacity }}
    >
      <video
        key={videoSrc}
        ref={videoRef}
        src={videoSrc}
        onError={() => setFailedVideoSrc(videoSrc)}
        muted
        playsInline
        preload="metadata"
        disablePictureInPicture
        data-draft-target="bg-video"
        className="absolute inset-0 h-full w-full object-cover"
        style={{ transform: 'translateZ(0)', backfaceVisibility: 'hidden' }}
      />
      <div
        className="absolute inset-0"
        style={{
          background:
            'radial-gradient(ellipse 70% 65% at 50% 45%, transparent 35%, rgb(0 0 0 / 0.42) 100%)',
        }}
      />
    </div> : null}
    </>
  )
}
