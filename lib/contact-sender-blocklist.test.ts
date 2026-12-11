import { describe, expect, it } from 'vitest'
import { senderBlockTargets } from './contact-sender-blocklist'

describe('contact sender targets', () => {
  it('normalizes email and extracts its exact domain', () => {
    expect(senderBlockTargets('  Name+Tag@Sub.Example.COM ')).toEqual({
      email: 'name+tag@sub.example.com', domain: 'sub.example.com',
    })
  })
  it('rejects malformed sender identities', () => {
    expect(() => senderBlockTargets('not-an-email')).toThrow()
  })
})
