import { cards,powers,clamp } from '../sim/time'
import { names,upper } from '../data/rooms'
import {labelFor} from '../sim/stations'
import type {Game} from '../sim/game'
import {icon,tool,cardFace} from './kit'

export const $=<T extends HTMLElement=HTMLElement>(selector:string)=>document.querySelector<T>(selector)!
const setText=(el:HTMLElement,value:string)=>{if(el.textContent!==value)el.textContent=value}
export class Hud {
  root=$('#hud')
  constructor(){
    this.root.innerHTML=`<div class="stats"><div class="avatar"></div>
     <div class="gauges"><div class="heroName">月璃 <small id="zone"></small></div>
       <div class="gauge life"><i></i><b></b></div>
       <div class="gauge mana"><i></i><em></em><b></b></div>
     </div></div>
     <div class="goal">${icon('star')}<span></span></div>
     <div class="utilities">${tool('book','book','魔法书 · J / Tab')}${tool('pause','gear','暂停 · Esc')}</div>
     <div class="hand">${cards.map((c,i)=>`<button class="playingCard" data-card="${c}" aria-label="${powers[c].title}">
       ${cardFace(c)}<span class="cool"></span><em>${i+1}</em></button>`).join('')}</div>
     <div class="baseHint">${icon('book')} <kbd>J</kbd> 魔法书　 <kbd>M</kbd> 馆图</div><div class="baseHint other"></div>
     <button class="use" data-act="use"><kbd>E</kbd><span></span></button>
     <div class="forecast"></div><span class="saved">${icon('save')} 已保存</span>
     <div class="touchpad"><button data-key="KeyA">◀</button><button data-key="KeyD">▶</button><button data-key="KeyW">↑</button><button data-key="KeyS">↓</button><button data-key="Space">跳</button><button data-act="use">E</button></div>`
  }
  update(g:Game){
    this.root.hidden=g.page!=='explore'
    this.root.classList.toggle('veiled',!!g.panel)
    if(this.root.hidden)return
    const hold=g.held, focus=g.fighting||g.rescue.busy
    this.root.classList.toggle('casting',!!hold)
    this.root.classList.toggle('combat',focus)
    setText($('#zone'),names[g.room]+'　'+(g.hero.layer===upper?'上层':'下层'))
    $('.life i').style.transform='scaleX('+g.hp/50+')'
    $('.mana i').style.transform='scaleX('+g.hand.mana+')'
    $('.mana em').style.transform='scaleX('+Math.max(0,g.hand.mana-(g.aiming?.p||0))+')'
    setText($('.life b'),g.hp+' / 50')
    setText($('.mana b'),Math.floor(g.hand.mana*100+.001)+'%')
    setText($('.goal span'),g.objective[1])
    $('.goal').hidden=(!g.options.hints&&!focus)
    setText($('.other'),hold?'右键或 Esc 取消':!g.p.cards.length?'A D 移动　·　空格跳跃':g.options.two?'点选手牌　·　按住目标蓄力':'拖出手牌　·　按住蓄力')
    for(const c of cards) {
      const item=$('[data-card="'+c+'"]')
      const known=g.p.cards.includes(c)
      const state=g.hand.blocked(c)
      const choosing=c===hold?.card
      item.classList.toggle('charging',choosing)
      item.classList.toggle('blocked',!!state)
      if(item.dataset.known!==String(known)){
        item.dataset.known=String(known)
        item.querySelector('.cardface')!.outerHTML=cardFace(c,!known)
      }
      item.title=!known?powers[c].lesson:state
      setText(item.querySelector('.cool')!,!known?'':state?(g.hand.cooldown[c]?g.hand.cooldown[c].toFixed(1):'魔力不足'):'')
    }
    const st=g.nearest
    const use=$('.use')
    use.hidden=!!hold||!st
    if(st){
      setText($('.use span'),labelFor(g,st))
      const px=st.x-g.cam
      const y=st.y-(st.to?244:178)
      use.style.left=clamp(px,130,1150)+'px'
      use.style.top=clamp(y,125,492)+'px'
      if(g.fighting||g.rescue.busy||g.room==='post'||g.room==='paper'||g.room==='theater') {
        use.style.left=clamp(px+(px>938?-151:146),130,1144)+'px'
        use.style.top=st.y-71+'px'
      }
    }
    const forecast=$('.forecast')
    forecast.hidden=!hold
    if(hold)setText(forecast,hold.armed?'点选目标轻放　·　按住目标蓄力':'松手施放　·　右键取消')
  }
}
