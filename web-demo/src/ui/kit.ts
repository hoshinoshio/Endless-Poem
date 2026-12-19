import { url } from '../assets'
import {powers,type Card} from '../sim/time'
const glyphs:Record<string,string>={
  star:'<path d="M12 1 14 9 22 12 14 15 12 23 10 15 2 12 10 9Z"/>',
  route:'<circle cx="12" cy="12" r="8.6"/><path d="M12 0v4m0 16v4M0 12h4m16 0h4M8 16l2-6 6-2-2 6z"/>',
  play:'<path d="m6 3 13 9-13 9z"/>',
  book:'<path d="M12 6Q8 3 2 4v15q6-1 10 2 4-3 10-2V4q-6-1-10 2v15M6 8l3 1m-3 3 3 1M17 4v8l2-2 1 1V4"/>',
  flag:'<path d="M5 22V3q4-3 8 0t7 0v11q-4 3-8 0t-7 0"/>',
  back:'<path d="M8 3 2 9l6 6M3 9h11a6 6 0 1 1 0 12h-4" stroke-width="2.3"/>',
  stop:'<path d="M8 3v18M16 3v18" stroke-width="4"/>',
  fast:'<path d="m3 4 8 8-8 8m10-16 8 8-8 8" stroke-width="3"/>',
  gear:'<path d="m9 4 1-2h4l1 2 2 1 3-.2 2 4-2 2v2l2 2-2 4-3-.2-2 1-1 2h-4l-1-2-2-1-3 .2-2-4 2-2v-2L2 9l2-4 3 .2Z"/><circle cx="12" cy="12" r="3.7"/>',
  audio:'<path d="M3 9h4l5-5v16l-5-5H3ZM16 8q4 4 0 8m3-11q7 7 0 14"/>',
  mute:'<path d="M3 9h4l5-5v16l-5-5H3Zm13 0 6 6m0-6-6 6"/>',
  full:'<path d="M3 9V3h6m6 0h6v6m0 6v6h-6m-6 0H3v-6"/>',
  close:'<path d="M5 5l14 14M5 19 19 5"/>',
  right:'<path d="m9 5 7 7-7 7"/>',
  check:'<path d="m4 12 5 6L20 5" stroke-width="2.4"/>',
  lock:'<rect x="5" y="10" width="14" height="11" rx="2"/><path d="M8 10V7a4 4 0 0 1 8 0v3m-4 4v3"/>',
  save:'<path d="M4 3h13l4 4v14H3V3zM7 3v6h9V3M7 21v-8h10v8"/>',
  list:'<path d="M8 5h13M8 12h13M8 19h13M3 5h1m-1 7h1m-1 7h1"/>',
  map:'<path d="m2 5 7-2 6 2 7-2v16l-7 2-6-2-7 2zm7-2v16m6-14v16"/>',
  info:'<circle cx="12" cy="12" r="10"/><path d="M12 17v-6m0-4v.1"/>',
  home:'<path d="m2 11 10-9 10 9M5 9v12h5v-7h4v7h5V9"/>',
  moon:'<path d="M20 15A9 9 0 0 1 9 3a9.5 9.5 0 1 0 11 12z"/>',
  mail:'<rect x="2" y="5" width="20" height="14" rx="2"/><path d="m2 6 10 8L22 6"/>'
}
export const esc=(s:string)=>s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;')
export const icon=(name:string)=>`<svg class="icon" aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.65" stroke-linejoin="round" stroke-linecap="round">${glyphs[name]||glyphs.star}</svg>`
export const act=(action:string,label:string,style='',iconName='',title='')=>`<button type="button" data-act="${action}" class="btn ${style}" ${title?'title="'+esc(title)+'" aria-label="'+esc(title)+'"':''}>${iconName?icon(iconName):''}${label}</button>`
export const primary=(id:string,label:string,glyph='')=>act(id,label,'primary',glyph)
export const tool=(id:string,glyph:string,hint:string)=>act(id,'','tool',glyph,hint)
export const close=()=>tool('close','close','返回 · Esc')
export const actions=(...items:string[])=>`<footer class="actions">${items.join('')}</footer>`
export const head=(tag:string,title:string)=>`<div class="rubric">${tag}</div><h2>${title}</h2>`
export const stamp=(s:string)=>`<span class="stamp">${s}</span>`
export const cardFace=(c:Card,locked=false)=>`<div class="cardface ${c} ${locked?'unlearned':''}" style="--c:${powers[c].color}">
<div class="artwork"></div><div class="symbol">${icon(locked?'lock':c)}</div><div class="cardtext"><b>${powers[c].title}</b><span>${locked?'尚未习得':powers[c].text}</span></div></div>`
export const portrait=(name:string)=>`<img src="${url(name)}" alt="" draggable="false">`
export function skyRing(){
  const ticks=Array.from({length:96},(_,i)=>`<path d="M0 -293v${i%4?6:16}" transform="rotate(${i*3.75})"/>`).join('')
  const stars=Array.from({length:12},(_,i)=>`<g transform="rotate(${i*30}) translate(0 -305)"><path d="M0-12 3-3 10 0 3 3 0 12-3 3-10 0-3-3Z" fill="currentColor"/><circle r="14"/></g>`).join('')
  return `<svg viewBox="-332 -332 664 664" class="skyring" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="1"><circle r="322"/><circle r="305"/><circle r="296"/><circle r="270"/><circle r="266"/>${ticks}${stars}<path d="M0 -269 233 135 -233 135Z M0 269 -233 -135 233 -135Z"/></svg>`
}
export const blink=()=>Array.from({length:22},(_,i)=>`<i class="petal" style="left:${(i*53)%99}%;top:${i*23%95}%;animation-delay:-${i*.72}s;animation-duration:${8+i%7}s"></i>`).join('')
export function panel(title:string,body:string,tag='晴庭档案馆',style=''){
  return `<section class="sheet ${style}" role="dialog" aria-label="${title}">${close()}${head(tag,title)}<div class="content">${body}</div></section>`
}
export function talk(name:string,role:string,body:string,buttons:string,face=''){
  return `<section class="conversation" role="dialog" aria-label="${name}">${face?portrait(face):''}<div class="dialogue">${close()}<div class="speaker">${name}<small>${role}</small></div><div class="speech">${body}</div>${buttons}</div></section>`
}
export const optionsFor=(options:string[],selected:string,action:string)=>options.map((v,i)=>act(action+':'+i,v,selected===v?'selected':'')).join('')
