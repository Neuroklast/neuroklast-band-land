import type { Release } from '@/lib/app-types'
import { absoluteUrl, artistEntityId, type JsonLdObject } from '@/lib/structured-data'
import { sanitizeExternalHref } from '@/lib/sanitize-href'

/** Public releases use the existing immutable database UUID, never a title-derived URL. */
export function releaseDetailPath(id: string): string | null {
  return /^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$/i.test(id)
    ? '/releases/' + id.toLowerCase()
    : null
}

export function releaseExternalLinks(release: Release): Array<{ label: string; url: string }> {
  const links = [
    ...(release.streamingLinks ?? []).map(({ platform, url }) => ({ label: platform, url })),
    ...(release.customLinks ?? []),
  ]
  const seen = new Set<string>()
  return links.flatMap(({ label, url }) => {
    const safe = sanitizeExternalHref(url)
    if (!safe || !label.trim() || seen.has(safe)) return []
    seen.add(safe)
    return [{ label: label.trim(), url: safe }]
  })
}

export function buildReleaseSchema(release: Release, artistName: string, origin: string): JsonLdObject | null {
  const path = releaseDetailPath(release.id)
  if (!path || !release.title.trim() || !artistName.trim()) return null
  const url = absoluteUrl(origin, path)
  const artist = { '@type': 'MusicGroup', '@id': artistEntityId(origin), name: artistName.trim() }
  const credits = release.artists?.map(name => name.trim()).filter(Boolean) ?? []
  const byArtist = credits.length ? credits.map(name =>
    name.toLowerCase() === artistName.trim().toLowerCase() ? artist : { name }
  ) : [artist]
  const isRecording = release.type === 'song'
  const albumTypes: Record<string, string> = {
    album: 'AlbumRelease', ep: 'EPRelease', single: 'SingleRelease'
  }
  const schema: JsonLdObject = {
    '@context': 'https://schema.org',
    '@type': isRecording ? 'MusicRecording' : 'MusicAlbum',
    '@id': url + '#release',
    url,
    name: release.title.trim(),
    byArtist,
  }
  if (release.type && albumTypes[release.type]) {
    schema.albumReleaseType = 'https://schema.org/' + albumTypes[release.type]
  }
  if (release.type === 'compilation') schema.albumProductionType = 'https://schema.org/CompilationAlbum'
  if (release.type === 'remix') schema.albumProductionType = 'https://schema.org/RemixAlbum'
  if (release.description?.trim()) schema.description = release.description.trim()
  if (release.releaseDate && /^\d{4}-\d{2}-\d{2}$/.test(release.releaseDate)) schema.datePublished = release.releaseDate
  if (release.artwork) {
    const image = release.artwork.startsWith('/') && !release.artwork.startsWith('//') ? absoluteUrl(origin, release.artwork) : release.artwork
    if (sanitizeExternalHref(image)) schema.image = image
  }
  const platforms = (release.streamingLinks ?? []).map(link => sanitizeExternalHref(link.url))
    .filter((link): link is string => !!link && link.startsWith('https://'))
  if (platforms.length) schema.sameAs = [...new Set(platforms)]
  if (!isRecording && release.tracks?.length) {
    schema.track = release.tracks.map((track, index) => ({
      '@type': 'MusicRecording',
      '@id': url + '#track-' + (index + 1),
      name: track.title,
      inAlbum: { '@id': url + '#release' },
      ...(track.artist ? { byArtist: track.artist.trim().toLowerCase() === artistName.trim().toLowerCase() ? artist : { name: track.artist } } : {}),
    }))
    schema.numTracks = release.tracks.length
  }
  return schema
}
