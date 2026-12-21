import { type NextRequest, NextResponse } from 'next/server'
import { createServerClient } from '@supabase/ssr'
import { shouldForceInsecureCookies } from '@/lib/supabaseServer'
import { isBlockedCrawlerUserAgent } from '@/lib/crawler-blocklist'
import { httpsRedirectLocation } from '@/lib/force-https'
import { requiresAdminMfaChallenge, requiresAdminMfaPage } from '@/lib/admin-mfa-policy'

/**
 * Canonical admin auth "proxy" (the active protection file per this Next.js version's convention).
 * Next 16 + Turbopack in this project treats proxy.ts as the auth gate (middleware.ts deprecated).
 * Exports both a default function and named `proxy` (for tests) + `config`.
 *
 * Also acts as an edge bot shield: blocked crawlers get 403 BEFORE any route
 * render, so they can never touch Supabase (postgREST egress amplification).
 *
 * See AGENTS.md for cookie rules this implements.
 */
export async function proxy(request: NextRequest) {
  const { pathname } = request.nextUrl

  // Edge-level crawler shield — cheap string test on every path. Blocked bots
  // never start a function instance nor hit the database.
  // MCP relies on OAuth bearer tokens and a fail-closed rate limiter.
  // A ChatGPT connector must reach the OAuth challenge regardless of user-agent.
  const isMcpAuthPath = pathname === '/api/mcp' || pathname.startsWith('/.well-known/oauth-protected-resource')
  if (!isMcpAuthPath && isBlockedCrawlerUserAgent(request.headers.get('user-agent'))) {
    return new NextResponse(null, { status: 403 })
  }

  const httpsLocation = httpsRedirectLocation(
    request.url,
    request.headers.get('x-forwarded-proto'),
  )
  if (httpsLocation) {
    return NextResponse.redirect(httpsLocation, 308)
  }

  // Always allow login/logout (and non-admin). Login form must reach the submit handler.
  if (
    pathname === '/admin/login' || pathname.startsWith('/admin/login/') ||
    pathname === '/admin/logout' || pathname.startsWith('/admin/logout/')
  ) {
    return NextResponse.next()
  }

  // Protect only /admin/*
  if (pathname !== '/admin' && !pathname.startsWith('/admin/')) {
    return NextResponse.next()
  }

  const url = process.env.NEXT_PUBLIC_SUPABASE_URL
  const anonKey = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY

  if (!url || !anonKey) {
    return NextResponse.redirect(new URL('/admin/login?error=config', request.url))
  }

  // === CANONICAL @supabase/ssr PATTERN (per AGENTS.md) ===
  let supabaseResponse = NextResponse.next({ request: { headers: request.headers } })

  const supabase = createServerClient(url, anonKey, {
    cookies: {
      getAll() {
        return request.cookies.getAll()
      },
      setAll(cookiesToSet, headers) {
        // Propagate refreshed cookies to the downstream request as well as the browser.
        cookiesToSet.forEach(({ name, value }) => request.cookies.set(name, value))
        // Recreate response so that setAll can mutate cookies safely
        supabaseResponse = NextResponse.next({
          request: { headers: request.headers },
        })

        // Pass Supabase options THROUGH UNCHANGED (enables chunked cookies, no silent drop)
        // Use canonical shared helper for secure flag.
        cookiesToSet.forEach(({ name, value, options }) => {
          const finalOptions = { ...options }
          if (shouldForceInsecureCookies(request.url)) {
            finalOptions.secure = false
          }
          supabaseResponse.cookies.set(name, value, finalOptions)
        })

        // Forward ssr>=0.12 headers (Cache-Control: private, no-cache..., Expires, Pragma)
        if (headers) {
          Object.entries(headers).forEach(([key, value]) =>
            supabaseResponse.headers.set(key, value),
          )
        }
      },
    },
  })

  // IMPORTANT: call getUser() immediately after createServerClient (refreshes tokens + triggers setAll)
  const {
    data: { user },
    error: authError,
  } = await supabase.auth.getUser()

  // Helper: always copy refreshed cookies + headers from supabaseResponse onto redirect responses.
  // Per AGENTS.md: "Every NextResponse.redirect() returned from proxy.ts must copy..."
  // Use explicit 303 (See Other) to force GET after auth decisions, matching the login submit handler.
  function redirectWithCookies(targetUrl: URL) {
    const redirectResponse = NextResponse.redirect(targetUrl, 303)
    supabaseResponse.cookies.getAll().forEach((cookie) => {
      // Clean copy: do not pass the raw cookie descriptor (it contains name/value) as options.
      // eslint-disable-next-line @typescript-eslint/no-explicit-any
      const { name, value, ...opts } = cookie as any
      redirectResponse.cookies.set(name, value, opts)
    })
    // Also propagate any Cache-Control/no-cache headers from ssr
    // Only auth cache headers; middleware request overrides can contain raw cookies.
    for (const key of ['cache-control', 'expires', 'pragma']) {
      const value = supabaseResponse.headers.get(key)
      if (value !== null) redirectResponse.headers.set(key, value)
    }
    return redirectResponse
  }

  if (authError || !user) {
    const loginUrl = new URL('/admin/login', request.url)
    // Preserve OAuth authorization_id across the login round-trip. The login
    // handler's safeAdminRedirect validates the resulting same-origin path.
    loginUrl.searchParams.set('redirect', `${pathname}${request.nextUrl.search ?? ''}`)
    return redirectWithCookies(loginUrl)
  }

  // Missing row or a failed lookup is not admin. Role is set in Supabase, never inferred.
  const forbiddenUrl = new URL('/admin/login?error=forbidden', request.url)
  try {
    const { data, error } = await supabase
      .from('profiles')
      .select('role')
      .eq('id', user.id)
      .single()
    if (error || (data as { role?: string } | null)?.role !== 'admin') {
      return redirectWithCookies(forbiddenUrl)
    }
  } catch {
    return redirectWithCookies(forbiddenUrl)
  }

  // Every admin page requires AAL2, after verifying admin role.
  // Do not redirect JSON APIs or form submissions: their own guards retain control.
  if (requiresAdminMfaPage(pathname, request.method)) {
    let needsChallenge = true
    try {
      const { data: assurance, error: mfaError } = await supabase.auth.mfa.getAuthenticatorAssuranceLevel()
      needsChallenge = requiresAdminMfaChallenge(assurance, mfaError, user.factors)
    } catch {
      // Auth service failures must not accidentally allow a protected page.
    }
    if (needsChallenge) {
      const mfaUrl = new URL('/admin/mfa', request.url)
      mfaUrl.searchParams.set('returnTo', pathname + request.nextUrl.search)
      return redirectWithCookies(mfaUrl)
    }
  }

  return supabaseResponse
}

export const config = {
  matcher: [
    // Shield runs on every navigable path except static assets, images,
    // fonts and the robots file. /admin stays inside this pattern.
    '/((?!_next|assets/|favicon.ico|robots.txt|sitemap.xml).*)',
  ],
}

// Default export for the runtime "proxy" / middleware loader (and named via declaration)
export default proxy
