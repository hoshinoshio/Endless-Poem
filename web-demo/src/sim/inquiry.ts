import {clamp} from './time'

export type Question = {name:string, groups:string[][], answer:string, hint:string}
export type Filed = Record<string, string[]>
export const fits = (q:Question, records:string[]) => q.groups.some(group=>group.every(id=>records.includes(id)))
export function fileRecord(q:Question, filed:string[], id:string) {
  if (!q.groups.some(g=>g.includes(id))) return
  return [...new Set([...filed,id])]
}
export type Rapport = {score:number, lastBoost:number, refused:boolean, repair:boolean, helped:string[], gift:boolean}
export const stranger = ():Rapport=>({score:0,lastBoost:-120,refused:false,repair:false,helped:[],gift:false})
export function influence(r:Rapport, c:'stop'|'fast'|'back', now:number) {
  if(c==='fast' && now-r.lastBoost<60) return 0
  if(c==='fast') r.lastBoost=now
  const was=r.score
  r.score=clamp(was+({stop:-25,fast:15,back:-5}[c]),-100,100)
  if(r.score<=-60) r.refused=r.repair=true
  return r.score-was
}
export function help(r:Rapport, job:string) {
  if(r.helped.includes(job)) return false
  r.helped.push(job)
  r.score=Math.min(100,r.score+20)
  return true
}
export function apologize(r:Rapport) {
  if(!r.refused) return
  r.refused=false
  r.score=Math.max(-20,r.score)
}
export function takeGift(r:Rapport) {
  if(r.refused || r.gift || r.score<60) return false
  r.gift=true
  return true
}
