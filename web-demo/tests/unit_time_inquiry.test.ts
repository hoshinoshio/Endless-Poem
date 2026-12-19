import { describe, it } from 'node:test'
import assert from 'node:assert/strict'
import {
  advance, charge, Hand, preview, prior, remember, rules, speed, unit
} from '../src/sim/time.ts'
import {
  apologize, fileRecord, fits, help, influence, stranger, takeGift
} from '../src/sim/inquiry.ts'
import { questions } from '../src/data/records.ts'

describe('局部时间权柄引擎（time.ts）', () => {
  it('蓄力值随按住时长递增并受魔力与 1.0 上限约束', () => {
    assert.equal(charge(0, 1), rules.min)
    assert.equal(charge(rules.grace, 1), rules.min)
    const mid = charge(rules.grace + 0.5, 1)
    assert.ok(Math.abs(mid - (rules.min + 0.5 * rules.charge)) < 1e-9)
    assert.equal(charge(5, 1), 1)
    assert.equal(charge(5, 0.6), 0.6)
  })

  it('静止与双倍加速的局部时间推进与叠加结算', () => {
    const u = unit('wheel', '送信轮', 'wheel', 100, 100, 60, 60)
    assert.equal(speed(u), 1)
    assert.equal(advance(u, 0.5), 0.5)
    u.stop = 1.0
    u.fast = 1.6
    assert.equal(speed(u), 0)
    assert.equal(advance(u, 0.8), 0)
    assert.ok(Math.abs(u.stop - 0.2) < 1e-9)
    assert.ok(Math.abs(u.fast - 0.8) < 1e-9)
    const dt = advance(u, 0.5) // 0.2s 静止 + 0.3s 双倍加速 = 0.6s 局部时间
    assert.ok(Math.abs(dt - 0.6) < 1e-9)
    assert.equal(speed(u), 2)
    assert.ok(Math.abs(advance(u, 1.0) - 1.3) < 1e-9) // 0.3s 双倍 + 0.7s 常速
    assert.equal(speed(u), 1)
  })

  it('有界历史快照按采样间隔记录并限制容量不超过 104 帧', () => {
    const u = unit('spindle', '卷轮', 'spindle', 0, 0, 40, 40)
    assert.equal(prior(u, 1, 1), undefined)
    for (let i = 0; i < 120; i++) {
      u.value = i / 120
      u.x = i
      remember(u, i * 0.05)
    }
    assert.equal(u.samples.length, 104)
    const rewound = prior(u, 5.95, 2.0)
    assert.ok(rewound)
    assert.ok(rewound.x < u.x)
    const fixed = unit('wall', '旧路签', 'old', 0, 0, 40, 40, true)
    remember(fixed, 1, true)
    assert.equal(fixed.samples.length, 0)
    assert.equal(prior(fixed, 2, 1), undefined)
  })

  it('施放预览四类分支：命中、固定件、锁定件、无轨迹与目标吸附', () => {
    const active = unit('gate', '分信栅', 'grid', 200, 200, 60, 60)
    remember(active, 0, true)
    const fixed = unit('old', '旧路签', 'old', 240, 200, 40, 40, true)
    const locked = unit('pin', '定位夹', 'pin', 210, 240, 40, 40)
    locked.locked = true
    const fresh = unit('ring', '拖环', 'ring', 220, 170, 40, 40)
    const units = [active, fixed, locked, fresh]

    const cStop = preview(units, 'stop', 1, { x: 205, y: 202 }, 1)
    assert.deepEqual(cStop.at, { x: 200, y: 200 })
    assert.deepEqual(cStop.targets.map(h => h.u.id).sort(), ['gate', 'ring'])
    assert.equal(cStop.misses.find(h => h.u.id === 'old')?.reason, '无活动部件')
    assert.equal(cStop.misses.find(h => h.u.id === 'pin')?.reason, '已经锁定')

    const cBack = preview(units, 'back', 1, { x: 200, y: 200 }, 1)
    assert.deepEqual(cBack.targets.map(h => h.u.id), ['gate'])
    assert.equal(cBack.misses.find(h => h.u.id === 'ring')?.reason, '尚无轨迹')
  })

  it('手牌施放扣除魔力、触发冷却并拒绝无效施放', () => {
    const hand = new Hand()
    const target = unit('reel', '画卷', 'reel', 100, 100, 50, 50)
    const emptyCast = preview([target], 'stop', 0.5, { x: 900, y: 900 }, 0)
    assert.equal(hand.release(emptyCast), false)
    assert.equal(hand.mana, 1)

    const validCast = preview([target], 'stop', 0.5, { x: 100, y: 100 }, 0)
    assert.equal(hand.release(validCast), true)
    assert.ok(Math.abs(hand.mana - 0.5) < 1e-9)
    assert.ok(Math.abs(target.stop - 1.0) < 1e-9)
    assert.match(hand.blocked('stop'), /冷却/)
    assert.equal(hand.release(validCast), false)

    hand.update(6, false)
    assert.equal(hand.blocked('stop'), '')
    assert.ok(hand.mana > 0.9)
  })
})

describe('双线证据归档与 NPC 态度防刷（inquiry.ts）', () => {
  it('同一问题支持两组独立证据路径且归档自动去重', () => {
    const q = questions.where
    assert.equal(fileRecord(q, [], 'meal'), undefined)
    const routeA = fileRecord(q, [], 'stripe')!
    assert.equal(fits(q, routeA), true)
    const routeADup = fileRecord(q, routeA, 'stripe')!
    assert.deepEqual(routeADup, ['stripe'])

    const halfB = fileRecord(q, [], 'view')!
    assert.equal(fits(q, halfB), false)
    const routeB = fileRecord(q, halfB, 'orange')!
    assert.equal(fits(q, routeB), true)
  })

  it('NPC 态度受 60 秒防刷冷却、-60 拒谈、致歉与一次性赠礼约束', () => {
    const r = stranger()
    assert.equal(influence(r, 'fast', 0), 15)
    assert.equal(influence(r, 'fast', 30), 0) // 60 秒内防刷不重复加分
    assert.equal(influence(r, 'fast', 60), 15)
    assert.equal(r.score, 30)

    assert.equal(help(r, 'paper'), true)
    assert.equal(help(r, 'paper'), false) // 同一帮助项仅计一次
    assert.equal(r.score, 50)
    assert.equal(takeGift(r), false) // 未达 60 分不可领礼
    assert.equal(help(r, 'seat'), true)
    assert.equal(r.score, 70)
    assert.equal(takeGift(r), true)
    assert.equal(takeGift(r), false) // 一次性赠礼防重复

    for (let i = 0; i < 6; i++) influence(r, 'stop', 100 + i)
    assert.ok(r.score <= -60)
    assert.equal(r.refused, true)
    assert.equal(r.repair, true)
    apologize(r)
    assert.equal(r.refused, false)
    assert.equal(r.score, -20)
  })
})
