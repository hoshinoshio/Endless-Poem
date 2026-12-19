import { describe, it } from 'node:test'
import assert from 'node:assert/strict'
import {
  chapter, fresh, layout, Library, mark, prefix, schema, valid, type Save
} from '../src/sim/progress.ts'
import { Game } from '../src/sim/game.ts'
import { floor, upper } from '../src/data/rooms.ts'
import { preview, remember } from '../src/sim/time.ts'

class MemoryStorage implements Storage {
  private map = new Map<string, string>()
  get length() { return this.map.size }
  clear() { this.map.clear() }
  getItem(key: string) { return this.map.get(key) ?? null }
  key(index: number) { return [...this.map.keys()][index] ?? null }
  removeItem(key: string) { this.map.delete(key) }
  setItem(key: string, value: string) { this.map.set(key, String(value)) }
}

describe('多档位持久化与只读迁移保护（progress.ts）', () => {
  it('原子保存生成 .bak 备份、递增 seq 并防止旧窗口覆写', () => {
    const storage = new MemoryStorage()
    const lib = new Library(storage)
    const save = fresh('journey1')
    lib.save(save)
    assert.equal(save.seq, 1)

    const stale = structuredClone(save)
    save.x = 520
    lib.save(save)
    assert.equal(save.seq, 2)
    assert.ok(storage.getItem(prefix + 'journey1.bak'))

    assert.throws(() => lib.save(stale), /另一窗口/)
  })

  it('损坏主档自动从 .bak 恢复，已选纪念原件不可改写', () => {
    const storage = new MemoryStorage()
    const lib = new Library(storage)
    const save = fresh('journey2')
    save.landed = 6
    mark(save, 'sent', 'route')
    save.original = 'ticket'
    lib.save(save)
    save.x = 640
    lib.save(save) // 创建有效 .bak

    storage.setItem(prefix + 'journey2', '{broken-json')
    const recovered = lib.read(prefix + 'journey2')
    assert.equal(recovered.recover, true)
    assert.equal(recovered.data?.original, 'ticket')

    const tamper = structuredClone(recovered.data!)
    tamper.original = 'painting'
    assert.throws(() => lib.save(tamper), /已选定原件/)
  })

  it('旧版本档案只读识别，迁移先写 .source 备份且原档逐字节不变', () => {
    const storage = new MemoryStorage()
    const lib = new Library(storage)
    const legacyKey = prefix + 'old1'
    const oldRaw = JSON.stringify({
      id: 'old1', version: 1, chapter, layout, stamp: 1, seq: 1,
      time: 0, real: 0, hp: 50, room: 'hall', x: 420, y: floor
    })
    storage.setItem(legacyKey, oldRaw)
    const otherKey = prefix + 'other1'
    storage.setItem(otherKey, JSON.stringify({ id: 'other1', version: 1, chapter: 'other-ch', layout: 'old' }))

    const oldSlot = lib.read(legacyKey)
    assert.equal(oldSlot.legacy, 'older')
    assert.equal(lib.read(otherKey).legacy, 'other')

    const migrated = lib.migrate(oldSlot, 'migrated1')
    assert.equal(migrated.version, schema)
    assert.equal(migrated.x, 420)
    assert.equal(storage.getItem(legacyKey), oldRaw) // 原档零改写
    assert.equal(storage.getItem(prefix + 'migrated1.source'), oldRaw) // 留存只读源备份
  })

  it('校验函数拦截非法状态不变式', () => {
    const s: Save = fresh('inv')
    assert.equal(valid(s), true)
    assert.equal(valid({ ...s, hp: 0 }), false)
    assert.equal(valid({ ...s, y: 123 }), false)
    assert.equal(valid({ ...s, original: 'ticket' }), false) // 未保存 route 不可锁定原件
    assert.equal(valid({ ...s, landed: 6 }), false) // 未发车不可有 6 人到站
  })
})

describe('核心玩法模块集成（game + battle + rescue）', () => {
  it('签约、三段机械交锋胜场与回程挂索联锁闭环', () => {
    const storage = new MemoryStorage()
    const lib = new Library(storage)
    const save = fresh('int1')
    const g = new Game(save, next => lib.save(next))

    g.sign()
    assert.equal(g.has('signed'), true)
    assert.equal(g.room, 'hall')

    // 习得三张牌并备齐机器凭据路线必答记录与签联
    g.grant('stop', 'pressed')
    g.grant('fast')
    g.grant('back')
    g.p.records = ['cue', 'blank', 'seats', 'split', 'map', 'stripe', 'rub', 'order']
    g.p.filed = {
      what: ['cue', 'blank'], who: ['seats'], why: ['split', 'map'],
      where: ['stripe'], end: ['rub', 'order']
    }
    mark(g.p, 'permit', 'inside')
    lib.save(g.p)

    // 机械交锋三段推进（第一段双臂静止松扣 → 第二段加速上层拉闸 → 第三段定位夹倒转）
    g.battle.start(1, false)
    assert.equal(g.battle.phase, 1)
    for (const [i, id] of ['a', 'b'].entries()) {
      const arm = g.units[i]
      arm.t = 0.5
      arm.stop = 2.0
      g.battle.use({ id, x: arm.x, y: floor, label: '', art: 'lever' })
    }
    assert.equal(g.battle.phase, 2)
    g.hero.place(1150, upper)
    g.hero.body.fast = 2.0
    g.battle.use({ id: 'brake', x: 1150, y: upper, label: '', art: 'lever' })
    assert.equal(g.battle.phase, 3)

    g.battle.use({ id: 'push', x: 720, y: floor, label: '', art: 'lever' })
    g.now += 1.0
    g.battle.pins = 0.4
    for (const u of g.units) { u.value = 0.8 }
    for (const u of g.units) {
      const c = preview([u], 'back', 1, { x: u.x, y: u.y }, g.now)
      g.battle.cast(c)
    }
    assert.equal(g.has('won'), true)

    // 调度试走纠错：错货位/错端/错泊位拦截，全对通过
    g.load('yard', 825, floor)
    g.rescue.berth = 1; g.rescue.end = 'head'; g.rescue.platform = 9
    g.rescue.tryHook()
    assert.equal(g.rescue.test, false)
    assert.match(g.rescue.message, /1 号货位/)

    g.rescue.berth = 2; g.rescue.tryHook()
    assert.equal(g.rescue.test, false)
    assert.match(g.rescue.message, /防溜钳/)

    g.rescue.end = 'tail'; g.rescue.tryHook()
    assert.equal(g.rescue.test, true)

    // 挂索与联锁顺序：未绷紧前松防溜钳必须被拦截
    g.rescue.prepare()
    assert.equal(g.rescue.stage, 'ready')
    g.rescue.use({ id: 'rope', x: 825, y: floor, label: '', art: 'desk' })
    assert.equal(g.rescue.stage, 'moving')
    const ring = g.get('ring')
    ring.value = 0; remember(ring, g.now, true)
    g.now += 1.4; g.rescue.attempt = 1.4; ring.value = 0.9
    g.rescue.cast(preview([ring], 'back', 1, { x: ring.x, y: ring.y }, g.now))
    assert.equal(g.rescue.stage, 'hooked')

    g.rescue.use({ id: 'clamp', x: 1070, y: floor, label: '', art: 'lever' })
    assert.equal(g.rescue.stage, 'hooked') // 联锁阻止提前开钳

    g.rescue.advance()
    assert.equal(g.rescue.stage, 'taut')
    g.rescue.use({ id: 'clamp', x: 1070, y: floor, label: '', art: 'lever' })
    assert.equal(g.rescue.stage, 'released')
    g.rescue.send()
    assert.equal(g.has('sent'), true)
    g.rescue.finish()
    assert.equal(g.p.landed, 6)
  })
})
