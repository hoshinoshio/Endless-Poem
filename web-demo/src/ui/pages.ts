import {url} from '../assets'
import type {Game} from '../sim/game'
import {has,solvedCount,type Slot} from '../sim/progress'
import {names} from '../data/rooms'
import {act,actions,blink,head,icon,portrait,primary,skyRing,stamp,tool} from './kit'
import {ticketArt,branchArt} from './sketch'
export type Intro={first:number,second:number,error:boolean,note:string}
function title(g:Game,slots:Slot[]){
  const save=slots.find(s=>s.data)?.data
  const main=save? '继续旅程':'开始旅程'
  const options=save?act('new','新的旅程','menu-entry','star'):''
  return `<section class="home" aria-label="主菜单">
  <div class="hallscape"></div><div class="titleShade"></div>
  <div class="orbit">${skyRing()}</div>
  <div class="guide">${portrait('yueli')}</div>
  <div class="menuEdge"></div><div class="sparkles">${blink()}</div>
  <div class="menu">
    <div class="wordmark">${portrait('title')}</div>
    <div class="english"><span>ENDLESS POEM</span></div>
    <div class="chapter"><span>第一章</span>第九阅览室</div>
    <div class="choices">
      <button class="embark" data-act="${save?'continue':'new'}">${icon('route')}<span>${main}</span>${icon('right')}</button>
      ${options}
      ${act('saves','航行记录','menu-entry','book')}
      ${act('help','操作指南','menu-entry','info')}
      ${act('settings','游戏设置','menu-entry','gear')}
    </div>
  </div>
  <div class="corner-tools">${tool('mute',g.options.volume?'audio':'mute','开关声音')}${tool('full','full','切换全屏')}</div>
  <div class="edition"><i></i>晴庭档案馆　 /　卷一</div><span class="version">WEB　1.0.0</span>
  </section>`
}
function buoy(type:number,row:number,i:number,activated:boolean,guide:boolean){
  const correct=type===0
  const color=type===1?'#a7dce7':'#f7c775'
  const x=[[13,36,61,86],[11,38,62,84]][row][i],y=[[61,35,62,31],[42,67,30,55]][row][i]
  return `<button data-act="buoy:${row}:${i}" aria-label="第${row+1}段航迹 浮标${i+1}" class="buoy ${activated?'aligned':''} ${guide&&correct?'guide-weld':''}" style="left:${x}%;top:${y}%">
   <svg viewBox="0 0 80 98" fill="none" stroke="#512f20" stroke-width="2">
    <path d="M38 12h4v14h-4Z" fill="${color}"/><circle cx="40" cy="12" r="5" fill="#fff3bc"/>
    <path d="M19 54l9-31h24l9 31z" fill="#34515f"/><path d="M23 49l9-22m25 22-9-22M20 48h40M35 24v29m10 0V24" stroke="${color}" stroke-width="3"/>
    <path d="M22 86 9 61l9-13h44l9 13-13 25Z" fill="${color}"/>
    <path d="M11 63h58M14 72h52M22 86h36" stroke="#744328" stroke-width="4"/>
    <path d="m33 86 7 8 7-8" stroke="${color}" stroke-width="3"/>
    <path d="${type===2?'M24 53 48 78':correct?'M51 50 40 58 48 65 34 78':'M22 55H51V75'}" stroke="${correct?'#713f2a':'#445865'}" stroke-width="5"/>
    <path d="M24 52H34M50 76H56" stroke="#fff4bb" stroke-width="4"/>
   </svg></button>`
}
const buoys=[[1,0,2,3],[3,2,0,1]]
function trace(row:number,intro:Intro){
  const sel=row?intro.second:intro.first
  return `<div class="trace"><span>${row?'返向　＋ 40 分':'去向　＋ 20 分'}</span>
  <svg class="lineChart" viewBox="0 0 500 130" preserveAspectRatio="none"><path d="${row?'M0 63 Q55 41 108 71 T250 61 T379 58 T500 43':'M0 67 Q37 101 113 60 T247 61 T366 53 T500 41'}" stroke="#e0b56f" fill="none" stroke-width="2" stroke-dasharray="6 5"/></svg>
  ${buoys[row].map((type,i)=>buoy(type,row,i,sel===i,intro.error)).join('')}</div>`
}
function cabin(g:Game,ui:Intro){
  const ready=g.has('found')
  return `<section class="cabin">
    <div class="shadeNight"></div>
    <div class="skyheader">${icon('route')}渡七号旧航段　<span>接驳船　·　驾驶席</span></div>
    <div class="corner-tools">${tool('logs','book','星图与旧物')}${tool('pause','gear','暂停 · Esc')}</div>
    <div class="scope">
      ${head('司辰　 /　航迹回放',ready?'相同的焊缝':'浮标又出现了')}
      <p>${ready?'「两段航迹，经过同一只浮标。交接频道有回应。」':'「把两段航迹放在一起。请各点一只浮标，看看焊缝。」'}</p>
      ${trace(0,ui)}${trace(1,ui)}
      <div class="signal">${ui.error?'焊缝像一道折线，沿着黄漆从右上走向左下。':ui.note||'从两排中各选一只。选错后可以重新点选。'}</div>
      ${actions(act('replay','重看航迹','','back'),ready?primary('channel','接通频道','audio'):act('buoy-help','查看焊缝','','info'))}
    </div>
    <div class="cabin-quote">${ready?'「把你的航图向左挪一点。<br>你把我压住了。」':'「……这道焊缝，是我和船长一起补的。」'}<small>${ready?'交接频道':'月璃'}</small></div>
  </section>`
}
function contract(g:Game){
  return `<section class="cabin">
   <div class="shadeNight"></div><div class="contract">
    <div class="terms">
    ${head('克洛诺斯　 /　馆区通行契约','替一趟车领航')}
    <p>「我可以把这段路替你展开。我这里也有一趟车，开出去，找不到回来的路了。」</p>
    <h3>月璃</h3><p>查明第九阅览室的停靠位置，接回六位读者，将核过的回程线路交还馆方。</p>
    <h3>克洛诺斯</h3><p>在此期间保管接驳船。交接完成后，在月璃的星图上标出返航路线。</p>
    <div class="signature">${act('sign','签名　月璃','signBtn')}</div>
    </div>
    <div class="queries">${skyRing()}<div>${icon('book')}<h3>右页传来很轻的声音</h3>
    <p>「劳驾，签左边。右边是我睡觉的地方。」</p>
    ${act('ask:ship','查看停泊状态'+(g.has('ship')?'　✓':''),'','route')}
    ${act('ask:passengers','询问车上的人'+(g.has('passengers')?'　✓':''),'','mail')}
    ${act('defer','暂缓签署，回驾驶席','','back')}</div></div>
   </div>
  </section>`
}
function farewell(g:Game){
  const special=g.has('encore')
  return `<section class="scene farewell ${special?'encore':''}">
    ${special?'<div class="whiteDoor"><div class="awning"></div></div>':''}
    <div class="goodbye ${special?'artist':''}">${portrait(special?'artist':'clerk')}</div>
    <div class="lines">
     ${head('借阅大厅　 /　六人已到站',special?'再演一小场':'第七份午饭')}
     <p>${special?'雨筒里滚过几声豆响。小姑娘踮起脚，拉下遮篷，白门从上到下一点点蓝了。':'小满把篮子递过来。最上面还有一份，饭盒上画着一只很小的船。'}</p>
     <p>「第七份。外头替我们跑腿的那位，吃葱吗？」</p>
     ${primary('handoff','交还回程线路','route')}
    </div></section>`
}
function handoff(g:Game){
  const route=g.has('route')
  return `<section class="scene library"><div class="collection">
   ${head('克洛诺斯　 /　航程交接',route?'星图已标出返航路线':'最后一段铜轨')}
   ${!route?`<p>西库二号货位，车尾挂索，大厅九号泊位。六枚印点一个不少。</p>
    <div class="returnline"><i></i>西库　Ⅱ　 ────　车尾拖环　────　大厅　09<i></i></div>
    <p>「我把路展开了。月璃，这是你来时的那片星空。」</p>
    ${primary('chart','交还线路并保存返航路线','route')}`:
    `${stamp('交接完成')}<p>乌桐送回了修好的路签，弥夏添完了最后一笔。你可以带走一件原件，另一件在书中留一份抄本。</p>
    <div class="originals">
      ${(['ticket','painting'] as const).map(k=>`<button data-act="original:${k}">${k==='ticket'?ticketArt(false):branchArt(1)}<b>${k==='ticket'?'修好的回程签':'窗景速写'}</b><span>展开查看</span></button>`).join('')}
    </div>${actions(act('later','稍后再选，先回驾驶席'))}`}
   </div></section>`
}
function ending(g:Game){
  const key=g.p.original
  return `<section class="scene library"><div class="collection">
    ${head('第一章　 /　通关书页','第九阅览室')}${stamp('六人到站')}
    <p>${g.has('encore')?'剧团返场':'第七份午饭'}　·　返航路线已保存　·　${solvedCount(g.p)} 项推论已证实</p>
    <div class="originals">
    <div>${ticketArt(false)}<b>回程签</b><span>${!key?'可选择':key==='ticket'?'原件 · 已锁定':'抄本'}</span></div>
    <div>${branchArt(1)}<b>窗景速写</b><span>${!key?'可选择':key==='painting'?'原件 · 已锁定':'抄本'}</span></div></div>
    ${actions(act('title','返回标题'),act('history','航行记录'),key?'':act('handoff','选择原件'),primary('revisit','重访馆区','book'))}
  </div></section>`
}
export function pages(g:Game,intro:Intro,slots:Slot[]){
  switch(g.page){
    case 'title':return title(g,slots)
    case 'cabin':return cabin(g,intro)
    case 'contract':return contract(g)
    case 'explore':return ''
    case 'arrival':return `<div class="corner-tools">${act('skip','跳过演出','night')}</div>`
    case 'farewell':return farewell(g)
    case 'handoff':return handoff(g)
    case 'outro':return `<section class="cabin outro"><div class="shadeNight"></div><div class="lines">${head('司辰　 /　航向已校正','下一枚信标在前方')}<p>月璃把星图从左向右摊开。<br>这一次，那只黄漆剥落的浮标留在了船尾。</p>${primary('ending','合上星图','book')}</div></section>`
    case 'ending':return ending(g)
  }
}
export const saveCaption=(s:Slot)=>s.data?has(s.data,'route')?'通关书页':!has(s.data,'signed')?'驾驶席':names[s.data.room]:'旧版进度'
export const faceUrl=(id:string)=>url(id)
