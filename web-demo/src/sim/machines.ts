import type {Game} from './game'
import {floor} from '../data/rooms'
import {clamp,speed,type Cast,type Unit} from './time'
import {help} from './inquiry'
import {mark} from './progress'

export function wheelCycle(t:number){
  const phase=t%3.2
  return {warning:phase>=1.8&&phase<2.45, danger:phase>=2.45, fraction:clamp((phase-1.8)/.65,0,1),cycle:Math.floor(t/3.2)}
}
export function sweep(t:number) {
  const phase=t%3.2
  return {open:phase<1.8,warn:phase>=1.8&&phase<2.45,danger:phase>=2.45&&phase<2.8,
    fraction:clamp((phase-1.8)/.65,0,1),cycle:Math.floor(t/3.2)}
}
export class Machines {
  press=-1
  grid:'ready'|'passing'|'miss'|'done'='ready'
  gap=0
  tube=0
  reel=0
  voice=0
  playing=false
  film=-1
  punch=0
  run=0
  blocked=false
  spool=-1
  demo=false
  clip=0
  steam=0
  test=0
  bridge=-1
  pedal=0
  hits=new Map<string,number>()
  warned=new Map<string,number>()
  constructor(readonly g:Game){}
  reset(){
    const g=this.g
    this.press=this.spool=this.bridge=this.film=-1
    this.punch=this.run=this.clip=this.steam=this.test=this.pedal=0
    this.playing=this.demo=this.blocked=false
    this.tube=this.gap=this.reel=this.voice=0
    this.grid=g.has('sentTube')?'done':'ready'
    this.hits.clear();this.warned.clear()
    if(g.room==='theater'&&!g.p.cards.includes('fast'))this.startReel()
    if(g.room==='ticket'&&g.has('curve')){this.punch=2;this.blocked=true}
    for(const u of g.units) {
      if(g.has('off-'+u.id))u.locked=true
      if(u.id==='freight2')u.t=1.6
      if(u.id==='flap'&&g.has('bridge'))u.locked=true
    }
  }
  resetHand(){
    this.g.hand.reset()
    for(const u of this.g.all){u.stop=0;u.fast=0}
    this.g.sound('reset')
  }
  pressCard(){
    const g=this.g
    if(g.p.cards.includes('stop')&&!g.revisit){g.say('静止已经写入书页。');return}
    if(this.press<0){this.press=0;g.sound('click');g.say('等压头落到底，亮起双线时再按 E。');return}
    if(this.press<1){
      this.press=-1
      g.sound('miss');g.say('太早了，卡片从斜槽退了回来。按 E 重放。')
      return
    }
    this.press=-1
    if(g.p.cards.includes('stop')){g.say('卡片已经压好。');return}
    g.grant('stop','pressed')
  }
  resetPost(){
    const g=this.g
    this.tube=this.gap=0
    this.grid='ready'
    this.resetHand()
    g.hero.place(530,floor)
    g.say('栅门对齐了。把静止拖到栅门上，迅速松手。')
  }
  startReel(){
    this.reel=.5
    this.voice=0
    this.playing=true
  }
  startFilm(){
    this.film=0
    this.resetHand()
    const u=this.g.get('film')
    u.x=1060
    u.value=0
    this.g.say('等胶片滑走，再倒转到金框里。')
  }
  feed(){
    const g=this.g
    if(g.has('straight')&&!g.revisit){g.say('穿孔转弯，遮孔直行。上下两条通道都开了。');return}
    if(this.run>0)return
    if(this.punch===0){this.punch++;g.sound('stamp');g.say('方孔已压入车号。再按 E 打出转向孔。');return}
    if(this.punch===1){this.punch++;g.sound('click');g.say('弧孔已打开。把加速放到送料轮上。');return}
    if(g.has('curve'))this.blocked=true
    this.resetHand()
    g.say(this.blocked?'衬纸挡住了弧孔。再加速送料轮。':'送料轮已复位，试着给它加速。')
  }
  startSpool(){
    const g=this.g
    if(g.has('trained')&&!g.revisit){g.say('卷轮已卡住签尾。检修梯的翻板可以操作了。');return}
    if(this.spool>=0)return
    if(g.has('seenTail')&&!g.p.cards.includes('back')){g.grant('back');return}
    this.demo=!g.p.cards.includes('back')
    this.spool=0
    this.resetHand()
    const u=g.get('spindle')
    u.value=0
    g.say(this.demo?'先看一遍，记住签尾越过铜线的时刻。':'等签尾滑出，拖动倒转，让虚影退回铜线内。')
  }
  startBridge(){
    const g=this.g
    if(!g.has('trained')){g.say('先去修纸室完成卷轮练习。');return}
    if(g.has('bridge')&&!g.revisit){g.say('翻板已扣牢，可以从上层进入西库。');return}
    const u=g.get('flap')
    u.locked=false;u.value=0;u.y=g.room==='paper'?332:300
    this.resetHand()
    this.bridge=0
    g.say('翻板落下后，用倒转把它拉回金色卡口。')
  }
  cast(c:Cast){
    const g=this.g
    const hit=(id:string)=>c.targets.some(h=>h.u.id===id)
    if(hit('grid')&&c.card==='stop'&&this.grid==='ready') {
      this.grid='passing'
      this.gap=.15
      if(hit('wheel'))g.say('送信轮也停住了。看一看筒还走不走。')
    }
    if(hit('hoist')&&c.card==='fast'&&g.p.cards.includes('fast')){
      g.commit('升起幕布',p=>mark(p,'curtain'),()=>g.say('幕布升起了。走到右侧按 W 或跳上台阶。'))
    }
    if(hit('feed')&&c.card==='fast'&&this.punch===2&&!this.run){this.run=.01;g.sound('click')}
    if(hit('fan')&&c.card==='fast'&&this.clip===2){
      this.clip=3;g.say('边角已经干了。回晾架按 E，顺纹揭下衬纸。')
    }
    if(c.card!=='back')return
    if(hit('spindle')&&this.spool>=1&&this.spool<=2.8&&g.get('spindle').value<=.02){
      this.spool=-1
      g.commit('签尾退回铜线',p=>{mark(p,'trained');help(p.npc.smith,'spool')},()=>{
        this.resetHand()
        g.say('签尾已扣牢。右侧的检修梯通电了。')
      })
    }
    if(hit('flap')&&this.bridge>=.8&&this.bridge<=2.6&&g.get('flap').value<=.02){
      this.bridge=-1
      g.get('flap').locked=true
      g.commit('接通西库检修层',p=>mark(p,'bridge'),()=>{g.sound('stamp');g.say('检修梯已接通，两边都能通行。')})
    }
    if(hit('film')&&this.film>=1&&g.get('film').value<=.02){
      this.film=-1
      g.take('film')
    }
  }
  tick(dt:number) {
    const g=this.g
    this.pedal=Math.max(0,this.pedal-dt)
    for(const u of g.units) if(u.kind==='carrier'&&!u.locked)this.hazard(u)
    switch(g.room){
      case 'hall':this.pressTick(dt);break
      case 'post':this.postTick(dt);break
      case 'theater':this.screenTick(dt);break
      case 'ticket':this.modelTick(dt);break
      case 'paper':this.paperTick(dt);this.bridgeTick(dt);break
      case 'garden':this.bridgeTick(dt);break
      case 'west':{
        const brush=g.get('brush')
        brush.x=490+Math.sin(brush.t*3)*76
        break
      }
    }
  }
  private hazard(u:Unit) {
    if(!speed(u))return
    const g=this.g, h=g.hero, a=sweep(u.t)
    if(a.warn&&this.warned.get(u.id)!==a.cycle){this.warned.set(u.id,a.cycle);g.sound('warn')}
    if(!a.danger||Math.abs(h.x-u.x)>108||h.feet<floor-76||this.hits.get(u.id)===a.cycle)return
    this.hits.set(u.id,a.cycle)
    g.damage(g.room==='hall'?0:g.room==='ticket'?2:3,Math.sign(h.x-u.x)||-1)
  }
  private pressTick(dt:number){
    if(this.press<0)return
    const g=this.g,prev=this.press
    this.press+=dt*speed(g.get('press'))
    if(prev<1&&this.press>=1)g.sound('stamp')
    if(this.press>2.6){this.press=-1;g.say('卡片退回了。按 E 再送一张。')}
  }
  private postTick(dt:number) {
    if(this.grid!=='passing')return
    const g=this.g
    this.gap-=dt*speed(g.get('grid'))
    this.tube+=dt*speed(g.get('wheel'))
    if(this.tube>=.35){
      this.grid='done'
      if(g.has('sentTube')){g.say('空筒顺利通过。');return}
      g.commit('空筒通过分信栅',p=>{mark(p,'sentTube');help(p.npc.clerk,'post')},()=>{
        g.sound('post')
        g.open('tube')
      })
    }else if(this.gap<=0){
      this.grid='miss'
      g.sound('miss')
      g.say('筒卡住了。回黄铜脚印按 E 复位，轻放只停栅门。')
    }
  }
  private screenTick(dt:number){
    const g=this.g
    if(this.film>=0){
      const u=g.get('film')
      this.film+=dt*speed(u)
      u.value=clamp((this.film-1)*3,0,1);u.x=1060+u.value*91
      if(this.film>3){this.film=-1;g.say('胶片已经卷尽。按 E 再放一次。')}
    }
    if(!this.playing)return
    const before=Math.floor(this.reel)
    this.reel+=dt*speed(g.get('reel'))
    this.voice+=dt*speed(g.get('horn'))
    if(Math.floor(this.reel)!==before)g.sound('clack')
    if(Math.abs(this.reel-this.voice)<=.10001){
      this.playing=false
      this.voice=this.reel
      g.sound('stamp')
      if(!g.p.cards.includes('fast'))g.grant('fast','sync')
    }
    if(this.reel>8){this.reel-=8;this.voice-=8}
  }
  private modelTick(dt:number){
    if(this.run<=0)return
    const g=this.g, before=this.run
    this.run+=dt*speed(g.get('feed'))
    if(before<.7&&this.run>=.7&&!this.blocked)g.sound('click')
    if(this.run<1.9)return
    this.run=0
    g.commit(this.blocked?'模型直行':'模型转弯',p=>mark(p,this.blocked?'straight':'curve'),()=>{
      this.resetHand()
      if(this.blocked){g.say('只亮了方孔。空架沿直轨滑向西库。上下两条路都开了。');return}
      this.blocked=true
      g.say('两个孔都亮了，模型转弯。现在遮住弧孔，再加速一次。')
    })
  }
  private paperTick(dt:number) {
    const g=this.g
    if(this.clip===1&&(this.steam+=dt)>1.15){this.clip=2;g.say('衬纸翘起来了。加速右侧的风轮。')}
    if(this.spool<0)return
    const u=g.get('spindle')
    this.spool+=dt*speed(u)
    u.value=clamp((this.spool-1)*4,0,1)
    if(this.demo&&this.spool>1.4){
      this.spool=-1
      g.commit('看过卷轮送签',p=>mark(p,'seenTail'),()=>g.say('签尾滑出了夹口。按 E 取下卷轮上的牌。'))
    }
    if(this.spool<=2.8)return
    this.spool=-1
    u.value=0
    g.say('错过夹口。按 E 再送一张，等金色倒计时出现。')
  }
  private bridgeTick(dt:number){
    if(this.bridge<0)return
    const g=this.g, u=g.get('flap')
    this.bridge+=dt*speed(u)
    u.value=clamp((this.bridge-.8)*3,0,1)
    u.y=(g.room==='paper'?332:300)+u.value*96
    if(this.bridge>2.6){
      this.bridge=-1
      g.say('翻板脱开了。再拉一次手柄即可复位。')
    }
  }
}
