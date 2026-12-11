import { render, screen } from '@testing-library/react'
import type { ReactElement } from 'react'
import { beforeAll, describe, expect, it } from 'vitest'
import { LocaleProvider } from '@/contexts/LocaleContext'
import { BioSection } from '@/app/_components/public/BioSection'
import { CreditsSection } from '@/app/_components/public/CreditsSection'
import { GallerySection } from '@/app/_components/public/GallerySection'
import { GigsSection } from '@/app/_components/public/GigsSection'
import { MerchandiseSection } from '@/app/_components/public/MerchandiseSection'
import { MusicHighlightsSection } from '@/app/_components/public/MusicHighlightsSection'
import { ReleasesSection } from '@/app/_components/public/ReleasesSection'
import { SoundpacksSection } from '@/app/_components/public/SoundpacksSection'
import { MediaSection } from '@/app/_components/public/MediaSection'

function renderWithLocale(ui: ReactElement) {
  return render(<LocaleProvider>{ui}</LocaleProvider>)
}

beforeAll(() => {
  class MockIntersectionObserver implements IntersectionObserver {
    readonly root = null
    readonly rootMargin = '0px'
    readonly thresholds = [0]

    disconnect() {}
    observe() {}
    takeRecords() {
      return []
    }
    unobserve() {}
  }

  Object.defineProperty(window, 'IntersectionObserver', {
    writable: true,
    configurable: true,
    value: MockIntersectionObserver,
  })
  Object.defineProperty(globalThis, 'IntersectionObserver', {
    writable: true,
    configurable: true,
    value: MockIntersectionObserver,
  })
})

describe('public section empty states', () => {
  it('keeps the bio section visible when biography content is empty', () => {
    renderWithLocale(<BioSection content="" />)

    expect(screen.getByRole('heading', { name: /^biography/i })).toBeInTheDocument()
    expect(screen.getByText(/biography coming soon/i)).toBeInTheDocument()
  })

  it('does not crash when bio content is null or undefined', () => {
    const { unmount } = renderWithLocale(<BioSection content={null} />)
    expect(screen.getByText(/biography coming soon/i)).toBeInTheDocument()
    unmount()

    renderWithLocale(<BioSection content={undefined} />)
    expect(screen.getByText(/biography coming soon/i)).toBeInTheDocument()
  })

  it('does not crash when bio content is a non-string (malformed data)', () => {
    // Runtime/API shape guards — TypeScript allows only string|null|undefined, but
    // clients can still receive bad serialized data from cache/import paths.
    renderWithLocale(
      <BioSection content={{ story: 'x' } as unknown as string} />,
    )
    expect(screen.getByText(/biography coming soon/i)).toBeInTheDocument()
  })

  it('keeps content sections visible with empty placeholder states', () => {
    renderWithLocale(
      <>
        <CreditsSection credits={[]} endorsements={[]} />
        <GallerySection items={[]} />
        <MusicHighlightsSection highlights={[]} />
        <ReleasesSection releases={[]} />
        <GigsSection upcoming={[]} past={[]} />
        <MerchandiseSection items={[]} footerText="" />
        <SoundpacksSection items={[]} />
        <MediaSection items={[]} />
      </>,
    )

    expect(screen.getByText(/credits coming soon/i)).toBeInTheDocument()
    expect(screen.getByText(/no images found in gallery/i)).toBeInTheDocument()
    expect(screen.getAllByText(/coming soon/i).length).toBeGreaterThanOrEqual(2)
    expect(screen.getByText(/no releases yet/i)).toBeInTheDocument()
    expect(screen.getByText(/no upcoming events/i)).toBeInTheDocument()
    expect(screen.getByText(/open archive/i)).toBeInTheDocument()
  })
})

describe('public member sections', () => {
  const member = (id: string, membershipStatus: 'current' | 'former') => ({
    id, name: id, membershipStatus, role: 'Vocals', bio: null, photoUrl: null,
  })

  it('lists former profiles separately without duplicating them in the current line-up', () => {
    renderWithLocale(<BioSection content="Band bio" members={[
      member('Current Artist', 'current'), member('Former Artist', 'former'),
    ]} />)
    const formerHeading = screen.getByRole('heading', { name: /Former Members|Ehemalige Mitglieder/i })
    const currentHeading = screen.getByRole('heading', { name: 'Line-up' })
    expect(formerHeading.parentElement).toContainElement(screen.getByRole('button', { name: 'Open Former Artist' }))
    expect(currentHeading.parentElement).not.toContainElement(screen.getByRole('button', { name: 'Open Former Artist' }))
    expect(currentHeading.parentElement).toContainElement(screen.getByRole('button', { name: 'Open Current Artist' }))
  })

  it('does not render a former-members section when there are no visible former profiles', () => {
    renderWithLocale(<BioSection content="Band bio" members={[member('Current Artist', 'current')]} />)
    expect(screen.queryByRole('heading', { name: /Former Members|Ehemalige Mitglieder/i })).not.toBeInTheDocument()
  })
})
