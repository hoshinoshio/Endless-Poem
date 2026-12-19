import {records} from '../data/records'
import {icon} from './kit'
const branches=[
  'M21 93 Q70 32 109 58 Q153 86 194 53 L226 24',
  'M18 51 C69 24 74 109 123 111 C182 115 154 28 218 24',
  'M16 104 Q78 100 106 53 Q122 23 153 37 Q183 46 225 99'
]
function stem(i:number,overlay=false){
  const fruits=[[[52,63],[106,62],[184,70]],[[52,58],[119,118],[184,54]],[[65,97],[132,42],[190,78]]][i]
  return `<g fill="none" stroke="${overlay?'#147788':'#74512c'}" stroke-linecap="round">
    <path d="${branches[i]}" stroke-width="${overlay?3:5}" ${overlay?'stroke-dasharray="5 6"':''}/>
    ${fruits.map(([x,y],j)=>`<g transform="translate(${x} ${y}) rotate(${(j-1)*25})">
    <path d="M0 0q-17-2-21-14Q-2-14 0 0 M0 0Q6-17 25-14Q14 0 0 0" stroke-width="1.3" fill="${overlay?'none':'#749e65'}"/>
    <circle cx="1" cy="11" r="10" fill="${overlay?'none':'#f5a338'}"/><path d="M-5 11q0-6 6-6" stroke="#fff3c7" stroke-width="2"/></g>`).join('')}</g>`
}
export function branchArt(i:number,angle=0,compare=false){
  return `<svg viewBox="0 0 240 156" class="sketch" aria-label="枝梢图">
   <rect x="4" y="4" width="232" height="148" rx="5" fill="#fff5d8" stroke="#a57b48"/>
   <path d="M27 10v134m185-134v134M8 78h224" stroke="#ddcba9" stroke-width="5" opacity=".6"/>
   <g transform="rotate(${angle} 120 78)">${stem(i)}</g>${compare?stem(1,true):''}
   <path d="M10 10h220v136H10z" stroke="#ceaa66" fill="none"/>
   </svg>`
}
export function ticketArt(hidden:boolean){
  return `<svg viewBox="0 0 240 156" class="sketch" aria-label="九室回程签">
    <path d="M9 21h222v44q-17 13 0 26v44H9V90q17-12 0-26Z" fill="#f6d69f" stroke="#84512a" stroke-width="2"/>
    <path d="M30 32h180v92H30zM90 29v99" fill="none" stroke="#ac7341" stroke-width="2" stroke-dasharray="4 2"/>
    <text x="38" y="92" font-size="38" font-family="Georgia" fill="#714927">09</text>
    <path d="M107 59h24v25h-24Z M155 84q0-36 36-36v19q-16 0-16 17Z" stroke="#835336" fill="#fffcec" stroke-width="2"/>
    <path d="M108 105h86m-86 5h86" stroke="#b85e38" stroke-width="2"/>
    ${hidden?'<path d="M143 18h83l-4 120-83-5Z" fill="#c7ad8a" stroke="#95734d"/>':''}
  </svg>`
}
export function specimen(id:string){
  if(id==='view'||id==='orange')return branchArt(1)
  if(id==='split'||id==='prints'||id==='seats')return ticketArt(false)
  if(id==='meal')return `<div class="lunch">${[1,2,3,4,5,6].map(i=>'<span>'+ (i===5?'去葱':'')+'</span>').join('')}</div>`
  if(id==='voice'||id==='rain')return `<div class="sampleIcon">${icon('audio')}</div>`
  return `<div class="paperSlip"><b>${records[id][0]}</b><i></i><i></i>
    ${id==='bill'?'<em>《纸船街》　已归还</em>':id==='stripe'?'<em>Ⅱ　 ═ 09 ═</em>':id==='blank'?'<em>　　　　　　　</em>':'<i></i><i></i>'}
    <i></i></div>`
}
const marks:Record<string,string>={
  meal:'M3 8h18v11H3ZM5 8V5h14v3m-9 0v11m4 0V8',
  blank:'M4 3h16v18H4zM7 6h4',
  bill:'M6 3h12v18l-3-2-3 2-3-2-3 2ZM9 8h6m-6 4h4',
  voice:'M2 10v4m4-7v10m4-14v18m4-15v12m4-9v6m4-5v4',
  view:'M2 4h20v16H2zM2 16l7-7 6 6 4-4 3 3M16 7h1',
  cue:'M3 8h18v12H3zm0 0 17-5 1 4M5 14h14m-9-2v4',
  rain:'M4 5l4-2 12 16-4 2ZM4 16h1m3 2h1m-6 2h1',
  film:'M3 5h18v14H3Zm4 0v14m10-14v14m-14-7h4m10 0h4',
  map:'M3 20 15 4m-6 8 10 8M12 4h4l1 4m-3 12h6v-5',
  seats:'M3 5h18v5q-5 2 0 4v5H3v-5q5-2 0-4Zm12 0v14',
  awning:'M6 4h12l4 8H2ZM5 12v8h14v-8M10 4l-2 8m6-8 2 8',
  split:'M5 4h10l-2 8 4 8H5ZM18 4l-2 8 4 8',
  prints:'M5 4h14v7H5Zm-2 9h18v6H3Zm4 8h10',
  order:'M5 5h14v16H5zM9 3h6v4H9Zm0 10 2 2 4-5',
  orange:'M12 8a6 6 0 1 0 1 0ZM12 8q1-6 8-5-2 6-8 5ZM11 9 7 4',
  stripe:'M4 3h16v18H4zm4 3v12m4-12v12m4-12v12',
  rub:'M4 4v9l6 6m10-15v9l-6 6M2 5h6m8 0h6M8 8h8v5H8z'
}
export function paperIcon(id:string){
  return `<svg viewBox="0 0 24 24" class="record-icon" stroke="currentColor" stroke-width="1.6" stroke-linejoin="round" stroke-linecap="round" fill="none"><path d="${marks[id]}"/></svg>`
}
