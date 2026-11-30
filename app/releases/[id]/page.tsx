import type { Metadata } from 'next'
import Link from 'next/link'
import { notFound } from 'next/navigation'
import { cache } from 'react'
import { LegalPageShell } from '@/app/_components/public/LegalPageShell'
import { CdnImage } from '@/app/_components/public/CdnImage'
import { JsonLd } from '@/app/_components/public/JsonLd'
import { fetchPublicArtistName, fetchPublicReleaseCardItems } from '@/lib/public-fetch'
import { displayReleaseType } from '@/lib/release-type'
import { getSiteOrigin } from '@/lib/og-share'
import { absoluteUrl, buildBreadcrumbSchema } from '@/lib/structured-data'
import { buildReleaseSchema, releaseDetailPath, releaseExternalLinks } from '@/lib/release-discovery'

export const revalidate = 60
type Params = { params: Promise<{ id: string }> }

const loadRelease = cache(async (id: string) => {
  if (!releaseDetailPath(id)) return null
  const releases = await fetchPublicReleaseCardItems()
  const item = releases.find(row => releaseDetailPath(row.id) === '/releases/' + id.toLowerCase())
  if (!item) return null
  return { item, artist: await fetchPublicArtistName() }
})

export async function generateMetadata({ params }: Params): Promise<Metadata> {
  const { id } = await params
  const result = await loadRelease(id)
  if (!result) return { title: 'Release not found', robots: { index: false, follow: false } }
  const { item, artist } = result
  const title = item.title + ' | ' + artist
  const description = item.overlayRelease.description?.trim() || [item.title, artist, displayReleaseType(item.type), item.release_date].filter(Boolean).join(' · ')
  const canonical = releaseDetailPath(item.id)!
  return {
    title, description, alternates: { canonical },
    openGraph: { title, description, type: 'website', url: canonical, ...(item.coverUrl ? { images: [item.coverUrl] } : {}) },
    twitter: { card: 'summary_large_image', title, description, ...(item.coverUrl ? { images: [item.coverUrl] } : {}) },
  }
}

export default async function ReleaseDetailPage({ params }: Params) {
  const { id } = await params
  const result = await loadRelease(id)
  if (!result) notFound()
  const { item, artist } = result
  const release = item.overlayRelease
  const origin = getSiteOrigin()
  const canonical = absoluteUrl(origin, releaseDetailPath(item.id)!)
  const links = releaseExternalLinks(release)
  const artists = release.artists?.length ? release.artists.join(', ') : artist
  return (
    <LegalPageShell>
      <JsonLd data={[buildReleaseSchema(release, artist, origin), buildBreadcrumbSchema([
        { name: 'Home', url: absoluteUrl(origin, '/') },
        { name: 'Releases', url: absoluteUrl(origin, '/releases') },
        { name: item.title, url: canonical },
      ])]} />
      <article className="mx-auto max-w-3xl px-card pt-[calc(var(--nk-nav-h)+1.5rem)] pb-section">
        <Link href="/releases" className="mb-8 inline-flex min-h-[44px] items-center font-mono text-xs uppercase tracking-widest text-muted-foreground">← All releases</Link>
        <h1 className="mb-4 text-3xl font-bold uppercase tracking-tight text-foreground md:text-4xl">{item.title}</h1>
        <p className="mb-4 text-lg text-foreground">{artists}</p>
        <p className="mb-6 font-mono text-sm text-muted-foreground">{[displayReleaseType(item.type), item.release_date].filter(Boolean).join(' · ')}</p>
        {item.coverUrl && <CdnImage src={item.coverUrl} alt={item.title} repairOnError widths={[480, 768]} sizes="(max-width: 768px) 100vw, 768px" priority className="mb-8 h-auto max-w-full border border-border object-contain" />}
        {release.description && <p className="mb-8 whitespace-pre-wrap leading-relaxed text-foreground">{release.description}</p>}
        {!!release.tracks?.length && <section className="mb-8"><h2 className="mb-3 text-xl font-bold">Tracklist</h2><ol className="list-decimal space-y-3 pl-6">{release.tracks.map((track, index) => <li key={index}>{track.title}{track.artist ? ' · ' + track.artist : ''}{track.duration ? ' · ' + track.duration : ''}</li>)}</ol></section>}
        {links.length > 0 && <section><h2 className="mb-3 text-xl font-bold">Listen and explore</h2><ul className="flex flex-wrap gap-3">{links.map(link => <li key={link.url}><a href={link.url} target="_blank" rel="noopener noreferrer" className="inline-flex min-h-[44px] items-center border border-border px-4 py-2 hover:border-primary">{link.label}</a></li>)}</ul></section>}
      </article>
    </LegalPageShell>
  )
}
