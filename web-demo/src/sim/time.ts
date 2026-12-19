/** Local motion can rewind. Chapter decisions, damage and mana stay on the world clock. */
export const powers = {
  stop:  { title:'静止', seconds:2, cooldown:6, color:'#77f1f4', text:'让这一刻在指尖停驻。', lesson:'借阅大厅 · 压卡机' },
  fast:  { title:'加速', seconds:4, cooldown:8, color:'#ffcd68', text:'让下一刻提前来临。', lesson:'声画廊 · 两轮合拍' },
  back:  { title:'倒转', seconds:3, cooldown:10, color:'#d2aeff', text:'循着余痕，回到片刻之前。', lesson:'修纸室 · 卷轮' }
} as const
export type Card = keyof typeof powers
export const cards = Object.keys(powers) as Card[]
export const rules = { min: .25, grace: .35, charge: .55, regen: .08, radius: 185, slow:.05, sample:1/30 }
export const clamp = (n:number, lo:number, hi:number) => Math.max(lo, Math.min(hi,n))
export const charge = (held:number, mana:number) => Math.min(1, mana, rules.min + Math.max(0,held-rules.grace)*rules.charge)
export type Point = {x:number, y:number}
export type Box = Point & {w:number,h:number}
export type Pose = Point & {t:number, value:number, vy:number}
type Sample = Pose & { at:number }
export type Unit = Box & Pose & {
  id:string, name:string, kind:string, stop:number, fast:number, samples:Sample[],
  fixed:boolean, locked:boolean, tick:number
}
export function unit(id:string,name:string,kind:string,x:number,y:number,w:number,h:number,fixed=false): Unit {
  return {id,name,kind,x,y,w,h,fixed,locked:false,t:0,value:0,vy:0,tick:0,stop:0,fast:0,samples:[]}
}
function pose(u:Pose):Pose {
  return {x:u.x,y:u.y,t:u.t,value:u.value,vy:u.vy}
}
export function remember(u:Unit, now:number, force=false) {
  if (u.fixed || u.locked || (!force && now < u.tick-1e-6)) return
  u.tick = now + rules.sample
  u.samples.push({...pose(u),at:now})
  if(u.samples.length>104) u.samples.shift()
}
export function prior(u:Unit, now:number, seconds:number) {
  const h = u.samples
  if (u.fixed || u.locked || !h.length || now<=h[0].at) return
  const cutoff = now-seconds
  // First recorded frame within the requested interval. Never sample another room.
  const frame = h.find(s=>s.at>=cutoff-1e-6) ?? h[h.length-1]
  return pose(frame)
}
export function speed(u:Unit) { return u.stop>0 ? 0 : u.fast>0 ? 2 : 1 }
export function advance(u:Unit,dt:number) {
  const flowing = Math.max(0,dt-u.stop)
  const local = flowing + Math.min(flowing, Math.max(0,u.fast-u.stop))
  u.stop=Math.max(0,u.stop-dt)
  u.fast=Math.max(0,u.fast-dt)
  u.t+=local
  return local
}
export function distance(b:Box, p:Point) {
  return Math.hypot(Math.max(0,Math.abs(p.x-b.x)-b.w/2), Math.max(0,Math.abs(p.y-b.y)-b.h/2))
}
export type Hit = { u:Unit, before?:Pose, reason?:string }
export type Cast = { card:Card, p:number, at:Point, radius:number, seconds:number, targets:Hit[], misses:Hit[] }
export function preview(units:Unit[], card:Card, p:number, pointer:Point, now:number):Cast {
  const byDistance = (u:Unit)=>Math.hypot(u.x-pointer.x,u.y-pointer.y)
  const main = units.filter(u=>distance(u,pointer)===0).sort((a,b)=>byDistance(a)-byDistance(b))[0]
  const at = main ? {x:main.x,y:main.y} : { ...pointer }
  const radius=rules.radius*p, seconds=powers[card].seconds*p
  const targets:Hit[]=[], misses:Hit[]=[]
  for (const u of units) {
    if(distance(u,at)>radius+1e-7) continue
    const before = card==='back' ? prior(u,now,seconds) : undefined
    const reason = u.fixed ? '无活动部件' : u.locked ? '已经锁定' : card==='back' && !before ? '尚无轨迹' : ''
    if(reason) misses.push({u,reason})
    else targets.push({u,before})
  }
  return {card,p,at,radius,seconds,targets,misses}
}
export function apply(cast:Cast) {
  for (const {u,before} of cast.targets) {
    if(cast.card==='back' && before) Object.assign(u,before)
    if(cast.card==='stop') u.stop=cast.seconds
    if(cast.card==='fast') u.fast=cast.seconds
  }
}
export class Hand {
  mana=1
  cooldown = {stop:0,fast:0,back:0}
  reset(){this.mana=1;this.cooldown={stop:0,fast:0,back:0}}
  blocked(card:Card) {
    if(this.cooldown[card]>0) return '还需冷却 '+this.cooldown[card].toFixed(1)+' 秒'
    return this.mana<rules.min ? '至少需要 25% 魔力' : ''
  }
  update(dt:number,holding:boolean) {
    if(!holding) this.mana=Math.min(1,this.mana+dt*rules.regen)
    for(const c of cards) this.cooldown[c]=Math.max(0,this.cooldown[c]-dt)
  }
  release(cast:Cast) {
    if(!cast.targets.length || this.blocked(cast.card) || cast.p>this.mana+1e-6) return false
    apply(cast)
    this.mana=Math.max(0,this.mana-cast.p)
    this.cooldown[cast.card]=powers[cast.card].cooldown
    return true
  }
}
