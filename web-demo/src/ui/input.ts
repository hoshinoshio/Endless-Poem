import type {App} from './app'
import type {Card} from '../sim/time'
import { $ } from './hud'

const movement=['KeyA','KeyD','ArrowLeft','ArrowRight','ShiftLeft','ShiftRight']
const navigation=['KeyW','KeyS','ArrowUp','ArrowDown','Space','KeyE','KeyJ','KeyM','Tab','Digit1','Digit2','Digit3']
function bindKeys(app:App){
  const g=app.g
  const letter=(e:KeyboardEvent)=>e.code||e.key
  window.addEventListener('keydown',e=>{
    if(e.altKey||e.ctrlKey||e.metaKey)return
    const key=letter(e)
    if(key==='Escape'){
      e.preventDefault()
      if(!e.repeat)app.back()
      return
    }
    if(e.target instanceof HTMLInputElement)return
    if(g.panel){
      if((key==='Tab'||key==='KeyJ')&&g.panel==='book'){
        e.preventDefault()
        if(!e.repeat)g.close()
      }
      if(key==='KeyE'&&!e.repeat&&['arrival-intro','unlocked','record','tube','inside','cleared'].includes(g.panel)){
        e.preventDefault()
        g.close()
      }
      return
    }
    if(g.page!=='explore')return
    if(![...movement,...navigation].includes(key))return
    e.preventDefault()
    if(e.repeat)return
    app.sound.unlock(g.options)
    if(movement.includes(key)){g.hero.keys.add(key);return}
    if(key==='KeyJ'||key==='Tab'||key==='KeyM'){app.openBook('',key==='KeyM'?'map':'inquiry');return}
    if(key==='KeyE'){g.use();return}
    if(key.startsWith('Digit')){app.selectNumber(Number(key.slice(-1))-1);return}
    if(key==='Space'){if(g.hero.jump())g.sound('step');return}
    const up=key==='KeyW'||key==='ArrowUp'
    if(!g.hero.change(up?1:-1,g.decks)){
      if(g.hero.grounded)g.say(up?'走到有亮边的平台下方，再按 W。':'这里已经是下层。')
    }
  })
  window.addEventListener('keyup',e=>g.hero.keys.delete(letter(e)))
  const blur=()=>{g.cancel();g.hero.clear();app.pointer=-1}
  window.addEventListener('blur',blur)
  document.addEventListener('visibilitychange',()=>{
    if(document.hidden){
      blur()
      if(g.active)g.open('pause')
      void app.sound.ctx?.suspend()
    }else{
      app.lastFrame=0
      if(app.sound.ctx?.state==='suspended')void app.sound.ctx.resume()
    }
  })
  window.addEventListener('pagehide',()=>{if(g.safe)g.savePosition()})
}
export function bindInputs(app:App){
  bindKeys(app)
  const g=app.g,stage=$('#stage')
  const pointer=(e:PointerEvent)=>{
    const rect=stage.getBoundingClientRect()
    return {x:(e.clientX-rect.left)/app.scale+g.cam,y:(e.clientY-rect.top)/app.scale}
  }
  let pressId=-1,pressed=''
  let ignoreClick=false
  const capture=(e:PointerEvent)=>{
    app.pointer=e.pointerId
    stage.setPointerCapture(e.pointerId)
  }
  stage.addEventListener('pointerdown',e=>{
    app.sound.unlock(g.options)
    ignoreClick=false
    if(!g.active)return
    if(e.button===2){g.cancel();return}
    if(e.button!==0)return
    const target=e.target as HTMLElement
    const pad=target.closest<HTMLElement>('[data-key]')
    if(pad){
      pressed=pad.dataset.key!
      pad.setPointerCapture(e.pointerId)
      pressId=e.pointerId
      if(pressed==='Space')g.hero.jump()
      else if(pressed==='KeyW'||pressed==='KeyS')g.hero.change(pressed==='KeyW'?1:-1,g.decks)
      else g.hero.keys.add(pressed)
      return
    }
    const card=target.closest<HTMLElement>('[data-card]')?.dataset.card as Card|undefined
    if(card){
      if(g.options.two){
        if(g.held?.card===card)g.cancel()
        else app.select(card)
        return
      }
      g.cancel()
      if(!g.p.cards.includes(card)){app.select(card);return}
      if(g.begin(card,pointer(e)))capture(e)
      return
    }
    if(target.closest('button'))return
    const point=pointer(e)
    if(g.held?.armed){
      g.held.point=point;g.held.armed=false;g.held.age=0
      capture(e)
      return
    }
    if(!g.held&&point.y>172&&point.y<595){
      const selection=g.stations.find(s=>Math.abs(s.x-point.x)<46&&point.y<=s.y+8&&point.y>s.y-145)
      if(selection&&g.nearest?.id===selection.id){g.use();ignoreClick=true;return}
      g.hero.go=Math.max(205,Math.min(g.plan.width-128,selection?.x??point.x))
    }
  })
  window.addEventListener('pointermove',e=>{
    if(!g.held)return
    if(g.held.armed||e.pointerId===app.pointer)g.held.point=pointer(e)
  })
  window.addEventListener('pointerup',e=>{
    if(pressId===e.pointerId){g.hero.keys.delete(pressed);pressId=-1}
    if(e.pointerId!==app.pointer||e.button!==0)return
    app.pointer=-1
    if(!g.held)return
    const p=pointer(e),px=p.x-g.cam
    if(px<0||px>1280||p.y<0||p.y>594)g.cancel()
    else{g.held.point=p;g.release()}
    ignoreClick=true
  })
  window.addEventListener('pointercancel',()=>{g.cancel();g.hero.clear();app.pointer=-1})
  stage.addEventListener('contextmenu',e=>{e.preventDefault();g.cancel()})
  stage.addEventListener('click',e=>{
    if(ignoreClick){ignoreClick=false;return}
    const el=(e.target as HTMLElement).closest<HTMLElement>('[data-act]')
    if(!el||el.closest('[inert]'))return
    const action=el.dataset.act!
    if(g.panel&&!el.closest('#modal'))return
    app.execute(action)
  })
  stage.addEventListener('input',e=>{
    const el=e.target as HTMLInputElement,k=el.dataset.opt
    if(!k)return
    Object.assign(g.options,{[k]:el.type==='checkbox'?el.checked:Number(el.value)/100})
    const label=el.parentElement!.querySelector('output')
    if(label)label.textContent=el.value+'%'
    app.prefs(true)
  })
  stage.addEventListener('change',e=>{
    const el=e.target as HTMLInputElement
    if(el.id==='loadFile'&&el.files?.[0])void app.import(el.files[0])
  })
  stage.addEventListener('dragstart',e=>{
    const el=(e.target as HTMLElement).closest<HTMLElement>('[data-record]')
    if(!el||!e.dataTransfer){e.preventDefault();return}
    e.dataTransfer.setData('text/plain',el.dataset.record!)
    e.dataTransfer.effectAllowed='copy'
  })
  stage.addEventListener('dragover',e=>{
    const q=(e.target as HTMLElement).closest<HTMLElement>('[data-q]')
    if(!q)return
    e.preventDefault()
    q.classList.add('target')
  })
  stage.addEventListener('dragleave',e=>(e.target as HTMLElement).closest('[data-q]')?.classList.remove('target'))
  stage.addEventListener('drop',e=>{
    const q=(e.target as HTMLElement).closest<HTMLElement>('[data-q]')
    const id=e.dataTransfer?.getData('text/plain')
    if(!q||!id||!g.own(id))return
    e.preventDefault()
    app.journal.selection=id
    app.execute('file:'+q.dataset.q!)
  })
  window.addEventListener('resize',()=>app.resize())
}
