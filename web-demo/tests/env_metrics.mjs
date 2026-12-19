import { chromium } from 'playwright-core'
import { pathToFileURL } from 'node:url'
import { existsSync, mkdirSync, statSync, writeFileSync } from 'node:fs'
import { performance } from 'node:perf_hooks'

const htmlPath = 'release/未尽之诗·第九阅览室.html'
const entry = pathToFileURL(htmlPath).href + '?qa'
const installed = [
  'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
  'C:/Program Files/Google/Chrome/Application/chrome.exe'
].find(x => existsSync(x))

if (!installed) throw new Error('未找到本机 Edge 或 Chrome 浏览器')
mkdirSync('check/env', { recursive: true })

const fileSizeBytes = statSync(htmlPath).size
const resolutions = [
  { width: 1280, height: 720, tag: '1280x720' },
  { width: 1440, height: 900, tag: '1440x900' },
  { width: 1920, height: 1080, tag: '1920x1080' }
]

const results = {
  measuredAt: new Date().toISOString(),
  browser: installed,
  releaseFile: htmlPath,
  releaseSizeBytes: fileSizeBytes,
  releaseSizeMB: +(fileSizeBytes / (1024 * 1024)).toFixed(2),
  coldStartsMs: [],
  coldStartMaxMs: 0,
  coldStartAvgMs: 0,
  continueResumeMs: 0,
  saveRoundtrip: { rounds: 10, maxMs: 0, avgMs: 0, maxBytes: 0, allMatch: true },
  resolutions: [],
  offlineRequests: 0,
  consoleErrors: [],
  pageErrors: []
}

const browser = await chromium.launch({
  executablePath: installed,
  headless: true,
  args: [
    '--disable-background-timer-throttling',
    '--disable-renderer-backgrounding',
    '--disable-backgrounding-occluded-windows',
    '--no-first-run',
    '--disable-sync',
    '--disable-component-update',
    '--autoplay-policy=no-user-gesture-required',
    '--enable-webgl'
  ]
})

try {
  // 1) 三次冷启动测量（1280x720）
  for (let i = 0; i < 3; i++) {
    const ctx = await browser.newContext({ viewport: { width: 1280, height: 720 }, offline: true, locale: 'zh-CN' })
    const page = await ctx.newPage()
    page.on('request', req => { if (/^https?:/.test(req.url())) results.offlineRequests++ })
    page.on('console', msg => { if (msg.type() === 'error') results.consoleErrors.push(msg.text()) })
    page.on('pageerror', err => results.pageErrors.push(err.message))
    const t0 = performance.now()
    await page.goto(entry)
    await page.waitForFunction(() => window.ep?.g.page === 'title', null, { timeout: 20000 })
    const dt = +(performance.now() - t0).toFixed(1)
    results.coldStartsMs.push(dt)
    await ctx.close()
  }
  results.coldStartMaxMs = Math.max(...results.coldStartsMs)
  results.coldStartAvgMs = +(results.coldStartsMs.reduce((a, b) => a + b, 0) / results.coldStartsMs.length).toFixed(1)

  // 2) 三档分辨率渲染、帧率采样与继续旅程恢复测量
  for (const res of resolutions) {
    const ctx = await browser.newContext({ viewport: { width: res.width, height: res.height }, offline: true, locale: 'zh-CN' })
    const page = await ctx.newPage()
    page.on('request', req => { if (/^https?:/.test(req.url())) results.offlineRequests++ })
    page.on('console', msg => { if (msg.type() === 'error') results.consoleErrors.push(msg.text()) })
    page.on('pageerror', err => results.pageErrors.push(err.message))
    await page.goto(entry)
    await page.waitForFunction(() => window.ep?.g.page === 'title', null, { timeout: 20000 })
    await page.waitForTimeout(200)
    await page.locator('[data-act="new"]:visible').last().click()
    await page.locator('[data-act="buoy:0:1"]:visible').last().click()
    await page.locator('[data-act="buoy:1:2"]:visible').last().click()
    await page.locator('[data-act="channel"]:visible').last().click()
    await page.locator('[data-act="contract"]:visible').last().click()
    await page.locator('[data-act="sign"]:visible').last().click()
    await page.waitForFunction(() => window.ep?.world.frames > 1 || window.ep?.g.panel === 'arrival-intro', null, { timeout: 10000 })
    await page.locator('[data-act="close"]:visible').last().click()
    await page.waitForTimeout(350)
    await page.screenshot({ path: `check/env/hall_${res.tag}.png`, timeout: 10000 })

    // 采样 60 帧 rAF 耗时评估平均 FPS 与最低 1% FPS
    const frameStats = await page.evaluate(async () => {
      const deltas = []
      await new Promise(resolve => {
        let last = performance.now()
        let count = 0
        function step(now) {
          deltas.push(now - last)
          last = now
          count++
          if (count >= 90) resolve()
          else requestAnimationFrame(step)
        }
        requestAnimationFrame(step)
      })
      const validDeltas = deltas.slice(1).filter(d => d > 0)
      const avgDt = validDeltas.reduce((a, b) => a + b, 0) / validDeltas.length
      const sorted = [...validDeltas].sort((a, b) => b - a)
      const p1Dt = sorted[Math.max(0, Math.floor(sorted.length * 0.01))]
      return {
        samples: validDeltas.length,
        avgFps: +(1000 / avgDt).toFixed(1),
        low1Fps: +(1000 / p1Dt).toFixed(1),
        maxFrameMs: +sorted[0].toFixed(2)
      }
    })

    // 仅在 1280x720 下测量 10 轮存档读写与重载继续耗时
    if (res.tag === '1280x720') {
      const rt = await page.evaluate(() => {
        const g = window.ep.g
        const times = []
        let maxBytes = 0
        let allMatch = true
        const key = 'ep.web.archive.' + g.p.id
        for (let i = 0; i < 10; i++) {
          const x = 300 + i * 25
          const t0 = performance.now()
          g.commit('环境测量保存', p => { p.x = x })
          times.push(+(performance.now() - t0).toFixed(3))
          const raw = localStorage.getItem(key) || ''
          maxBytes = Math.max(maxBytes, new TextEncoder().encode(raw).length)
          const parsed = JSON.parse(raw)
          if (parsed.x !== x || parsed.room !== 'hall') allMatch = false
        }
        return {
          times,
          maxMs: Math.max(...times),
          avgMs: +(times.reduce((a, b) => a + b, 0) / times.length).toFixed(3),
          maxBytes,
          allMatch
        }
      })
      results.saveRoundtrip = { rounds: 10, ...rt }

      const t1 = performance.now()
      await page.reload()
      await page.waitForFunction(() => window.ep?.g.page === 'title', null, { timeout: 20000 })
      await page.locator('[data-act="continue"]:visible').last().click()
      await page.waitForFunction(() => window.ep?.g.page === 'explore', null, { timeout: 10000 })
      results.continueResumeMs = +(performance.now() - t1).toFixed(1)
    }

    const layoutCheck = await page.evaluate(() => {
      const doc = document.documentElement
      return {
        overflowX: doc.scrollWidth > window.innerWidth + 2,
        overflowY: doc.scrollHeight > window.innerHeight + 2,
        innerW: window.innerWidth,
        innerH: window.innerHeight
      }
    })

    results.resolutions.push({ ...res, ...frameStats, layoutCheck })
    await ctx.close()
  }
} finally {
  await browser.close()
}

writeFileSync('check/env/env_metrics.json', JSON.stringify(results, null, 2))
console.log(JSON.stringify(results, null, 2))
if (results.offlineRequests > 0 || results.consoleErrors.length > 0 || results.pageErrors.length > 0 || !results.saveRoundtrip.allMatch) {
  process.exit(1)
}
