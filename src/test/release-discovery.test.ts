import { describe, expect, it } from 'vitest'
import type { Release } from '@/lib/app-types'
import { buildReleaseSchema, releaseDetailPath, releaseExternalLinks } from '@/lib/release-discovery'
import { artistEntityId } from '@/lib/structured-data'
const origin = 'https://neuroklast.net'
const id = '12345678-1234-1234-1234-123456789abc'
const base: Release = { id, title: 'Release', artwork: '', year: '2026', type: 'ep' }
describe('release discovery', () => {
  it('uses stable, validated UUID paths', () => {
    expect(releaseDetailPath(id)).toBe('/releases/' + id)
    expect(releaseDetailPath('../admin')).toBeNull()
  })
  it('links real tracks and the canonical artist, without invented data', () => {
    expect(buildReleaseSchema({ ...base, tracks: [{ title: 'Track' }] }, 'NEUROKLAST', origin)).toMatchObject({
      '@type': 'MusicAlbum', albumReleaseType: 'https://schema.org/EPRelease', numTracks: 1,
      byArtist: [{ '@id': artistEntityId(origin) }],
      track: [{ '@type': 'MusicRecording', name: 'Track', inAlbum: { '@id': origin + '/releases/' + id + '#release' } }]
    })
    expect(buildReleaseSchema(base, 'NEUROKLAST', origin)).not.toHaveProperty('track')
    expect(buildReleaseSchema({ ...base, type: 'song' }, 'NEUROKLAST', origin)).toMatchObject({ '@type': 'MusicRecording' })
    expect(buildReleaseSchema({ ...base, id: 'invalid' }, 'NEUROKLAST', origin)).toBeNull()
  })
  it('keeps credits and external sources distinct from artist identity', () => {
    const release = { ...base, artists: ['Guest', 'NEUROKLAST'], streamingLinks: [{ platform: 'Spotify', url: 'https://open.spotify.com/album/example' }], customLinks: [{ label: 'Review', url: 'https://example.org/review' }, { label: 'Bad', url: 'javascript:alert(1)' }] }
    expect(releaseExternalLinks(release)).toHaveLength(2)
    expect(buildReleaseSchema(release, 'NEUROKLAST', origin)).toMatchObject({
      sameAs: ['https://open.spotify.com/album/example'],
      byArtist: [{ name: 'Guest' }, { '@id': artistEntityId(origin) }]
    })
  })
})
