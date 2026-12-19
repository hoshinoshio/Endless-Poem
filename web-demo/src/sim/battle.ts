import { arena, floor, upper, type Station } from '../data/rooms'
import type { Game } from './game'
import { clamp, remember, speed, type Cast } from './time'
import { sweep } from './machines'
import { mark } from './progress'

const at=(id:string,label:string,x:number,y=floor):Station=>({id,x,y,label,art:'lever'})
export class Battle {
  phase=0
  elapsed=0
  lift=0
  locked=[false,false,false]
  launched=false
  pins=-1
  hpHits=[-1,-1]
  warnings=[-1,-1]
  practice=false
  constructor(readonly g:Game){}
  get stations() {
    if(this.phase===1) return [at('a','松开左扣',585),at('b','松开右扣',973)].filter((_,i)=>!this.locked[i])
    if(this.phase===2)return [at('brake','拉下手闸',1150,upper)]
    return [at('push','送出定位夹',720)]
  }
  get prompt() {
    if(this.phase===1)return '截住双臂　'+this.locked.filter(Boolean).length+' / 2　·　趁夹臂张开时静止，走近按 E 松扣'
    if(this.phase===2)return '空架还有 '+Math.max(0,8-this.elapsed).toFixed(1)+' 秒　·　加速卷扬轮，或加速自己去上层拉闸'
    const n=this.locked.filter(Boolean).length
    if(!this.launched)return '定位夹　'+n+' / 3　·　到控制台按 E 送出'
    if(this.pins<0)return '记录静置位置　'+(-this.pins).toFixed(1)+' 秒　·　滑出后倒转'
    return '定位夹　'+n+' / 3　·　倒转窗口 '+Math.max(0,1.8-this.pins).toFixed(1)+' 秒'
  }
  reset(){this.phase=0;this.practice=false;this.launched=false}
  start(phase=1,practice=false) {
    const g=this.g
    g.close();g.cancel()
    this.phase=phase
    this.practice=practice
    this.elapsed=this.lift=0
    this.hpHits=[-1,-1];this.warnings=[-1,-1]
    this.locked=[false,false,false]
    this.launched=false
    g.hero.place(phase===1?390:phase===2?432:720,floor)
    g.hand.reset()
    g.units=arena(phase)
    if(phase===1)g.units[1].t=1.6
    g.cam=60
    g.last=undefined
    g.sound('door')
    g.on('update','')
  }
  leave(){
    this.g.load('yard',825,floor)
    this.g.say('回到调车机控制台。')
  }
  use(s:Station) {
    const g=this.g
    if(this.phase===1){
      const i=s.id==='a'?0:1,u=g.units[i]
      if(!u.stop||!sweep(u.t).open){g.say('待夹臂张开，定住它再松扣。');return}
      this.locked[i]=true
      u.locked=true
      g.sound('stamp')
      if(this.locked[0]&&this.locked[1])this.start(2,this.practice)
      else g.say('卡扣已松开。另一只可以等下轮。')
      return
    }
    if(this.phase===2){
      if(!g.hero.body.fast){g.say('给自己加速，再扳下沉重的手闸。');return}
      this.start(3,this.practice)
      return
    }
    if(this.launched)return
    if(g.hand.cooldown.back>0){g.say('倒转冷却结束再按 E。');return}
    this.launched=true
    this.pins=-3
    for(const [i,u] of g.units.entries()){
      if(this.locked[i])continue
      u.value=0;u.y=328;u.stop=0;u.fast=0
      u.samples=[]
      remember(u,g.now,true)
    }
    g.sound('click')
  }
  cast(c:Cast){
    if(this.phase!==3||!this.launched||this.pins<=0||this.pins>1.8||c.card!=='back')return
    for(const {u,before} of c.targets){
      if(!before||u.kind!=='pin'||before.value>.001)continue
      u.locked=true
      this.locked[Number(u.id.at(-1))]=true
      this.g.sound('stamp')
    }
    if(this.locked.every(Boolean))this.victory()
  }
  private victory(){
    const g=this.g
    if(this.practice){this.leave();g.say('空架练习结束。');return}
    g.commit('三枚定位夹归位，已解除自动排架',p=>{
      mark(p,'won');p.x=825;p.y=floor
    },()=>{
      this.leave()
      g.hand.reset()
      g.sound('grant')
      g.open('cleared')
    })
  }
  tick(dt:number) {
    this.elapsed+=dt
    if(this.phase===1)this.arms()
    if(this.phase===2)this.winch(dt)
    if(this.phase===3&&this.launched)this.movePins(dt)
  }
  private arms(){
    const g=this.g
    g.units.forEach((u,i)=>{
      if(u.locked||u.stop)return
      const a=sweep(u.t)
      u.y=401+(a.danger?92:a.warn?a.fraction*44:0)
      if(a.warn&&this.warnings[i]!==a.cycle){this.warnings[i]=a.cycle;g.sound('warn')}
      if(!a.danger||this.elapsed<3.2||this.practice||this.hpHits[i]===a.cycle)return
      if(Math.abs(g.hero.x-u.x)>106||g.hero.feet<478)return
      this.hpHits[i]=a.cycle
      g.damage(3)
    })
  }
  private winch(dt:number){
    const g=this.g
    this.lift+=speed(g.get('winch'))*dt
    if(this.lift>=10-1e-6){this.start(3,this.practice);return}
    if(this.elapsed<8)return
    if(!this.practice)g.damage(5)
    this.lift=this.elapsed=0
    g.get('winch').fast=g.get('winch').stop=0
    g.hand.cooldown.fast=0
    g.hand.mana=Math.max(.55,g.hand.mana)
    g.say('空架退回起点。立即给卷扬轮蓄满加速。')
  }
  private movePins(dt:number) {
    this.pins+=dt
    if(this.pins<0&&this.pins+dt>=0)this.g.sound('warn')
    for(const u of this.g.units){
      if(u.locked)continue
      u.value=clamp(u.value+(this.pins>0?dt*speed(u)*2.8:0),0,1)
      u.y=328+u.value*100
    }
    if(this.pins<=1.8)return
    this.launched=false
    this.g.hand.mana=1
    this.g.say('归位的夹子已经扣牢。等倒转就绪，再按 E 送出其余定位夹。')
  }
}
