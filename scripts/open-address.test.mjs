// The second address, `open.`, held to the built site (ADR 0411 on `main`; `ONLY_LINKS` in next.config.ts). Run by
// scripts/check.sh after the build. It serves the build on this machine and asks for things at each address, as a phone does.
import assert from 'node:assert/strict'
import { spawn } from 'node:child_process'
import { get } from 'node:http'
import { createServer } from 'node:net'
import { after, before, test } from 'node:test'
import { fileURLToPath } from 'node:url'
import { OPEN, SITE } from '../app/_practice/address.mjs'
import { WORDS } from '../app/_practice/link.mjs'

const NAMES_THE_APP = '/.well-known/apple-app-site-association'
const KINDS = ['/r', '/e', '/s', '/c', '/p', '/t', '/m']

let server, port

/** What `host` answers for `path`, without following a redirect. */
const ask = (host, path) => new Promise((resolve, reject) => {
  get({ host: '127.0.0.1', port, path, headers: { host } }, (answer) => {
    let body = ''
    answer.setEncoding('utf8').on('data', (more) => (body += more))
      .on('end', () => resolve({ status: answer.statusCode, to: answer.headers.location, type: answer.headers['content-type'], body }))
  }).on('error', reject)
})

before(async () => {
  port = await new Promise((resolve) => {
    const free = createServer().listen(0, '127.0.0.1', () => {
      const found = free.address().port
      free.close(() => resolve(found))
    })
  })
  const next = fileURLToPath(new URL('../node_modules/next/dist/bin/next', import.meta.url))
  server = spawn(process.execPath, [next, 'start', '-H', '127.0.0.1', '-p', String(port)], { stdio: 'ignore' })
  for (let tries = 0; ; tries++) {
    try {
      return void (await ask(SITE, '/r'))
    } catch (error) {
      if (tries === 150) throw error
      await new Promise((resolve) => setTimeout(resolve, 100))
    }
  }
})
after(() => server.kill())

test('both addresses name the app, with nothing in front of the file that does', async () => {
  const [first, second] = await Promise.all([SITE, OPEN].map((host) => ask(host, NAMES_THE_APP)))
  for (const { status, to, type } of [first, second]) assert.deepEqual([status, to, type], [200, undefined, 'application/json'])
  assert.deepEqual(JSON.parse(second.body).applinks.details[0].components.map((each) => each['/']), KINDS)
  assert.equal(second.body, first.body)
})

test('the pages a link opens are at both addresses, with all they need', async () => {
  for (const host of [SITE, OPEN]) {
    const needs = new Set([WORDS])
    for (const kind of KINDS) {
      const { status, body } = await ask(host, kind)
      assert.equal(status, 200, `${host}${kind}`)
      for (const [, path] of body.matchAll(/<(?:link|script|img)[^>]* (?:href|src)="(\/[^"]+)"/g)) needs.add(path.replaceAll('&amp;', '&'))
    }
    assert.ok(needs.size > 5, `only ${needs.size} found, so this would prove nothing`)
    for (const path of needs) assert.equal((await ask(host, path)).status, 200, `${host}${path}`)
  }
})

test('the rest of the site is at its own address, and only there', async () => {
  for (const path of ['/', '/support', '/story', '/privacy', '/manual', '/manual/routines', '/r/more', '/rest', '/sitemap.xml']) {
    const { status, to } = await ask(OPEN, path)
    assert.deepEqual([status, to && new URL(to).href], [307, `https://${SITE}${path}`], path)
  }
  for (const path of ['/', '/support', '/story', '/privacy']) assert.equal((await ask(SITE, path)).status, 200, path)
})
