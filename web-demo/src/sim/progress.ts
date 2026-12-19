import { rooms, floor, upper, plans, type Room } from '../data/rooms'
import { cards, type Card } from './time'
import { records, questions, required, optional, type Person } from '../data/records'
import { stranger, fits, type Filed, type Rapport } from './inquiry'

export const schema = 2
export const chapter = 'qingting-09'
export const layout = 'glass-hall-1'
export type Original = 'ticket'|'painting'|''
export type Save = {
  id:string, version:number, chapter:string, layout:string, stamp:number, seq:number,
  time:number, real:number, hp:number, room:Room, x:number, y:number,
  visited:Room[], flags:string[], cards:Card[], records:string[], filed:Filed,
  npc:Record<Person,Rapport>, landed:number, original:Original, history:string[]
}
export function fresh(id:string):Save {
  return {
    id,version:schema,chapter,layout,stamp:0,seq:0,time:0,real:0,hp:50,room:'hall',x:300,y:floor,
    visited:[],flags:[],cards:[],records:[],filed:{},npc:{clerk:stranger(),smith:stranger()},
    landed:0,original:'',history:[]
  }
}
export function include<T>(list:T[],id:T){ if(!list.includes(id)) list.push(id) }
export function mark(p:Save,...ids:string[]) {for(const id of ids) include(p.flags,id)}
export function has(p:Save,key:string){ return p.flags.includes(key) }
export const solved=(p:Save,key:string)=>fits(questions[key],p.filed[key]??[])
export const proven=(p:Save,key:string)=>fits(questions[key],p.records)
export const solvedCount=(p:Save)=>required.filter(k=>solved(p,k)).length
export const encore=(p:Save)=>has(p,'receipt')&&has(p,'permit')&&optional.every(k=>solved(p,k))
export const canSign=(p:Save,id:Person)=>id==='clerk'? proven(p,'what')&&proven(p,'who'):proven(p,'why')
export function missing(p:Save) {
  const gaps:{label:string,where:Room| 'book'}[]=[]
  for(const c of cards) if(!p.cards.includes(c)) gaps.push({label:'补齐时间牌',where:({stop:'hall',fast:'theater',back:'paper'} as const)[c]})
  for(const k of required) if(!solved(p,k)) gaps.push({label:questions[k].name,where:'book'})
  if(!has(p,'receipt')&&!has(p,'permit')) gaps.push({label:'接车联或检修联',where:canSign(p,'clerk')?'hall':'paper'})
  if(!has(p,'inside')) gaps.push({label:'六人就座回条',where:'yard'})
  if(!has(p,'won')) gaps.push({label:'解除自动排架',where:'yard'})
  for(const id of ['clerk','smith'] as const) if(p.npc[id].repair) gaps.push({label:p.npc[id].refused?'到留言夹致歉':id==='clerk'?'替小满归槽':'替乌桐复位铜夹',where:p.npc[id].refused||id==='clerk'?'hall':'paper'})
  return gaps
}
export function log(p:Save,text:string) {
  p.history.push(Math.floor(p.real/60)+ '′' + String(Math.floor(p.real%60)).padStart(2,'0')+'″　'+text)
}
const validRapport=(r:Rapport)=> r && Number.isFinite(r.score)&&Math.abs(r.score)<=100&&Number.isFinite(r.lastBoost)&&Array.isArray(r.helped)
  &&[r.refused,r.repair,r.gift].every(v=>typeof v==='boolean')
export function valid(p:Save):boolean {
  if(!p || typeof p.id!=='string'|| !/^[a-z0-9-]+$/i.test(p.id)||p.chapter!==chapter||p.version!==schema||p.layout!==layout) return false
  if(!rooms.includes(p.room)||![p.seq,p.stamp,p.x,p.y,p.time,p.real,p.hp].every(Number.isFinite)||p.hp<=0||p.hp>50) return false
  if(p.x<0||p.x>plans[p.room].width||![floor,upper].includes(p.y)) return false
  if(![p.flags,p.visited,p.history,p.cards,p.records].every(a=>Array.isArray(a)&&a.every(v=>typeof v==='string')))return false
  if(!p.cards.every(c=>cards.includes(c))||!p.records.every(k=>Object.hasOwn(records,k))||!p.visited.every(k=>rooms.includes(k)))return false
  if(!validRapport(p.npc?.clerk)||!validRapport(p.npc?.smith)||!p.filed||typeof p.filed!=='object')return false
  for(const [q,list] of Object.entries(p.filed)){
    if(!Object.hasOwn(questions,q)||!Array.isArray(list)||!list.every(id=>p.records.includes(id)&&questions[q].groups.some(g=>g.includes(id))))return false
  }
  if(![0,6].includes(p.landed)|| !['','ticket','painting'].includes(p.original))return false
  if((p.original&&!has(p,'route'))||(has(p,'route')&&p.landed!==6)||(p.landed===6&&!has(p,'sent')))return false
  return true
}
export const prefix='ep.web.archive.'
export type Slot={key:string, data?:Save, recover?:boolean, legacy?:'older'|'other'|'damaged', raw?:string}
const parse=(raw:string|null)=>{ try { return JSON.parse(raw||'null') } catch {return null} }
export class Library {
  constructor(readonly storage:Storage) {}
  slots():Slot[] {
    const ids=new Set<string>()
    for(let i=0;i<this.storage.length;i++){
      const key=this.storage.key(i)!
      if(key.startsWith(prefix)&&!key.endsWith('.source')) ids.add(key.replace(/\.bak$/,''))
    }
    return [...ids].map(k=>this.read(k)).sort((a,b)=>(b.data?.stamp||0)-(a.data?.stamp||0))
  }
  read(key:string):Slot {
    const raw=this.storage.getItem(key)
    const p=parse(raw)
    if (p && (p.chapter!==chapter || p.version!==schema || p.layout!==layout)) {
      const older=p.chapter===chapter && p.version===1 && p.layout===layout
      return {key,legacy:older?'older':'other',raw:raw??''}
    }
    if(valid(p)&&key===prefix+p.id) return {key,data:p}
    const backup=parse(this.storage.getItem(key+'.bak'))
    if(valid(backup)&&key===prefix+backup.id) return {key,data:backup,recover:true}
    return {key,legacy:'damaged'}
  }
  save(next:Save) {
    if(!valid(next))throw new Error('记录不完整，已保留原档。')
    const key=prefix+next.id
    const raw=this.storage.getItem(key)
    const prev=parse(raw)
    const current=this.read(key)
    if(current.legacy && (raw!==null||this.storage.getItem(key+'.bak')!==null)) throw new Error('此处已有其他版本，需另建旅程。')
    if(current.data && current.data.seq!==next.seq)throw new Error('另一窗口已保存新进度，请回到标题重新读取。')
    if(current.data?.original && current.data.original!==next.original) throw new Error('这份记录已选定原件。')
    if(raw&&valid(prev)) this.storage.setItem(key+'.bak',raw)
    const stamp=Date.now(),seq=next.seq+1
    this.storage.setItem(key,JSON.stringify({...next,stamp,seq}))
    Object.assign(next,{stamp,seq})
  }
  // Migration is opt-in, copy-only. A failed source backup cannot overwrite the source.
  migrate(slot:Slot,id:string) {
    if(slot.legacy!=='older'||!slot.raw||this.storage.getItem(slot.key)!==slot.raw)throw new Error('找不到同章旧记录。')
    const candidate={...fresh(id),...parse(slot.raw),id,version:schema,seq:0}
    if(!valid(candidate)) throw new Error('旧版内容无法安全对应，请保留旧档并另建旅程。')
    this.storage.setItem(prefix+id+'.source',slot.raw)
    if(this.storage.getItem(prefix+id+'.source')!==slot.raw)throw new Error('备份未完成，原档未变。')
    this.save(candidate)
    return candidate as Save
  }
}
