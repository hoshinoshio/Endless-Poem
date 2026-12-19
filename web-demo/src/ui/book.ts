import {questions, records, required} from '../data/records'
import {names,rooms} from '../data/rooms'
import type {Game} from '../sim/game'
import {solved, solvedCount} from '../sim/progress'
import {cards,powers} from '../sim/time'
import {act,actions,cardFace,close,head,icon,stamp} from './kit'
import {paperIcon} from './sketch'
export type Journal={tab:string,selection:string,question:string,hints:boolean}
function inquiry(g:Game,b:Journal){
  const p=g.p, sel=b.selection
  const count=solvedCount(p)
  const entries=Object.keys(questions).map(k=>{
    const q=questions[k],list=p.filed[k]||[]
    const done=solved(p,k)
    const isSelected=b.question===k
    const details=done?q.answer:b.hints?q.hint:''
    return `<button data-act="file:${k}" data-q="${k}" class="question ${done?'done':list.length?'half':''} ${isSelected?'focus':''}">
      <i>${done?'✓':list.length?'◐':'○'}</i>
      <div><strong>${q.name}</strong>
      ${list.length?'<small>'+list.map(id=>records[id][0]).join('　＋　')+'</small>':''}
      ${isSelected&&details?'<p>'+details+'</p>':''}</div><span>${icon('right')}</span>
     </button>`
  })
  const evidence=Object.keys(records).filter(k=>g.own(k)).map(id=>`<button data-act="select:${id}" draggable="true" data-record="${id}" class="record ${sel===id?'selected':''}">
    ${paperIcon(id)}<span>${records[id][0]}</span>${Object.values(p.filed).some(ids=>ids.includes(id))?'<i>✓</i>':''}</button>`).join('')
  const chosen=records[sel]
  const shown=chosen?`<article class="note"><div>${paperIcon(sel)}<b>${chosen[0]}</b>${act('record:'+sel,'展开','link')}</div><small>${chosen[1]}　·　${chosen[2]}</small><p>${chosen[3]}</p></article>`:
    `<article class="note"><b>洛笺</b><p>${p.records.length?'从右页挑一份记录，再点左页的疑问。也可以把它拖过去。':'先走近柜台问问小满，餐单的背面写着一行字。'}</p></article>`
  return `<div class="leaf left"><div class="paperHead"><h2>疑问与推论</h2><span>${count} / 5　已证实</span></div>
   <div class="leafScroll">${entries.slice(0,required.length).join('')}<h4>补充调查</h4>${entries.slice(required.length).join('')}</div>
   <div class="binder">${act('clues',b.hints?'收起提示':'洛笺的提示','link','info')}<small>○ 空位　◐ 部分　✓ 已证实</small></div>
  </div>
  <div class="leaf right"><div class="paperHead"><h2>实物与口述</h2><span>${p.records.length} / 17　已收录</span></div>
   <div class="recordTray">${evidence||'<span class="muted">书页还空着。</span>'}</div>
   ${shown}
   <div class="binder">${sel?act('select:'+sel,'取消选择','link','close'):'<span>双击或选中后展开记录</span>'}<small>${sel?'再点左页归档':'可拖动或依次点选'}</small></div>
  </div>`
}
export function mapPage(g:Game){
  const places=[[60,76],[227,76],[394,76],[561,76],[726,163],[726,14],[893,76],[893,235]]
  const pins=rooms.map((k,i)=>{
    const [x,y]=places[i],here=g.room===k
    const open=g.p.visited.includes(k)
    return `<div class="location ${open?'visited':''} ${here?'here':''}" style="left:${x}px;top:${y}px"><span>${here?'所在馆区':open?'已到访':'○'}</span>${names[k]}</div>`
  }).join('')
  const lines='M121 111H619L788 49V198L619 111 M789 198L956 111 787 49M956 111V271'
  const fast=g.has('lift')?'<path d="M956 272H119V110M621 272V110" stroke="#488478" stroke-dasharray="6 4" fill="none" stroke-width="3"/>':''
  return `<div class="fold-map">
    <svg viewBox="0 0 1080 322"><path d="${lines}" stroke="#b08246" fill="none" stroke-width="3"/>${fast}</svg>${pins}
    ${g.has('lift')?'<span class="quick">回访梯</span>':''}
  </div>`
}
function map(g:Game){
  return `<div class="entire"><div class="paperHead"><h2>晴庭档案馆</h2><span>${names[g.room]}　·　${g.hero.high?'上层':'下层'}</span></div>
    ${mapPage(g)}
    <p>${g.objective[1]}。</p>
    <p>分签台的上层通往标本庭，下层通往修纸室。两条路在侧梯相接。${g.has('lift')?'在大厅、分签台或牵引庭靠近回访梯，按 E 直达另外两处。':'进入牵引庭后开通回访梯。'}</p>
  </div>`
}
function collection(g:Game){
  return `<div class="entire"><div class="paperHead"><h2>时间权柄</h2><span>${g.p.cards.length} / 3</span></div>
  <div class="collectionCards">${cards.map(c=>`<div>${cardFace(c,!g.p.cards.includes(c))}<p>${powers[c].lesson}</p><small>${c==='fast'?'速度 × 2　':c==='back'?'回到　':'停住　'}${powers[c].seconds/4} 至 ${powers[c].seconds} 秒　·　冷却 ${powers[c].cooldown} 秒</small></div>`).join('')}</div>
  <p>快速松手只投入 25% 魔力。按住越久，持续时间和范围越大。倒转只恢复目标最近的动作。</p>
  </div>`
}
export function book(g:Game,b:Journal) {
  const tabs=[['inquiry','调查'],['map','馆图'],['cards','时间牌'],['relations','联络']]
  let inside=''
  if(b.tab==='map')inside=map(g)
  else if(b.tab==='cards')inside=collection(g)
  else if(b.tab==='relations')inside=`<div class="entire">${head('人物往来','联络与交接')}<div class="relations">${(['clerk','smith'] as const).map((id,i)=>{
    const r=g.p.npc[id],signed=g.has(i?'permit':'receipt')
    return `<div><div class="face ${id}"></div><h3>${i?'乌桐 · 修纸室':'小满 · 借阅大厅'}</h3>
       <p>态度　${r.score}　${r.refused?'去大厅留言夹致歉':r.repair?'需要帮忙复位':r.gift?'已收赠礼':'可以交谈'}</p>
       ${signed?stamp(i?'检修联':'接车联'):'<small>未领外场联</small>'}</div>`
  }).join('')}<div><div class="face artist"></div><h3>弥夏 · 九室</h3><p>${g.has('inside')?'六人已就座':'可在信口联系'}</p>${g.has('inside')?stamp('回条'):''}</div></div>
  ${actions(act('history','查看航行记录','link','list'),g.has('sentTube')?act('mail','写一封回信','primary','mail'):'')}</div>`
  else inside=inquiry(g,b)
  return `<section class="book" role="dialog" aria-label="魔法书">${close()}<nav>${tabs.map(([k,v])=>act('tab:'+k,v,b.tab===k?'current':'')).join('')}</nav>${inside}</section>`
}
