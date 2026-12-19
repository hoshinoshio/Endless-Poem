import type {Game} from './game'
import {floor,type Station} from '../data/rooms'
import {clamp,speed,type Cast} from './time'
import {encore, mark, missing, type Original} from './progress'

export class JourneyEnd {
  berth=0
  end=''
  platform=0
  test=false
  message=''
  attempt=0
  stage:'idle'|'ready'|'moving'|'hooked'|'taut'|'released'='idle'
  count=0
  animation=0
  constructor(readonly g:Game){}
  get busy(){return this.stage!=='idle'}
  get stations():Station[] {
    const label={idle:'',ready:'送钩',moving:'送钩中',hooked:'收紧回程索',taut:'松开防溜钳',released:'确认发车'}[this.stage]
    return [{id:'rope',x:825,y:floor,label,art:'desk'},{id:'clamp',x:1070,y:floor,label:'操作钳柄',art:'lever'}]
  }
  get prompt(){
    const texts={idle:'',ready:'在调度台按 E 送钩',moving:this.attempt<1?'等待拖环滑出钩口':'倒转拖环　·　还剩 '+Math.max(0,2.8-this.attempt).toFixed(1)+' 秒',
      hooked:'拖环已咬合　·　先收紧回程索',taut:'绳已绷紧　·　按 E 松开防溜钳',released:'防溜钳已打开　·　在控制台确认发车'}
    return texts[this.stage]
  }
  reset(){
    this.berth=this.platform=this.attempt=this.count=this.animation=0
    this.end=this.message=''
    this.test=false
    this.stage='idle'
  }
  tryHook(){
    const g=this.g
    this.test=false
    if(missing(g.p).length){g.open('check');return}
    const error=this.berth!==2?'空钩到达西库 '+this.berth+' 号货位，那里没有九室。已沿刻度返回。':
      this.end!=='tail'?'前轮被防溜钳挡住。保留货位，换到另一端。':
      this.platform!==9?'空钩停在大厅 '+this.platform+' 号，和九室座签不符。请选择新的泊位。':''
    this.message=error||'二号货位的钩口与车尾拖环对齐。空钩试走完成。'
    this.test=!error
    g.sound(error?'miss':'stamp')
    g.commit('空钩试走 · '+this.berth+' 号 · '+(this.end==='tail'?'车尾':'车头')+' · '+this.platform+' 号')
  }
  prepare(){
    const g=this.g
    if(!this.test||missing(g.p).length)return
    this.stage='ready'
    g.hero.place(825,floor)
    g.hand.reset()
    g.close()
    g.say('按 E 送钩。拖环滑出后，倒转回金色钩口。')
  }
  use(s:Station) {
    const g=this.g
    if(s.id==='clamp'){
      if(this.stage!=='taut'){g.sound('miss');g.say(this.stage==='released'?'防溜钳已经打开。':'联锁挡住了钳柄。回程索还松着。');return}
      this.advance()
      return
    }
    if(this.stage==='ready'){
      const u=g.get('ring')
      g.hand.reset()
      u.value=0;u.x=712;u.stop=u.fast=0;u.samples=[]
      this.attempt=0
      this.stage='moving'
      g.sound('click')
    }else if(this.stage!=='moving')g.open('levers')
  }
  tick(dt:number) {
    if(this.stage!=='moving')return
    const u=this.g.get('ring')
    this.attempt+=dt*speed(u)
    u.value=clamp((this.attempt-1)*3.1,0,1)
    u.x=712+u.value*114
    if(this.attempt<=2.8)return
    this.stage='ready'
    this.g.say('拖环已经滑走。设置不变，按 E 再送一次。')
    this.g.sound('miss')
  }
  cast(c:Cast){
    if(c.card!=='back'||this.stage!=='moving'||this.attempt<1||this.attempt>2.8)return
    const ring=c.targets.find(h=>h.u.id==='ring')
    if(!ring||!ring.before||ring.before.value>.001)return
    ring.u.locked=true
    this.stage='hooked'
    this.g.sound('clamp')
    this.g.say('钩口闭合。回控制台按 E 检查回程索。')
  }
  advance(){
    if(this.stage==='hooked')this.stage='taut'
    else if(this.stage==='taut')this.stage='released'
    this.g.sound('clamp')
    this.g.close()
    this.g.say(this.prompt)
  }
  send(){
    const g=this.g
    if(this.stage!=='released'||missing(g.p).length||g.has('sent'))return
    g.commit('西库二号 · 车尾拖环 · 大厅九号，发车',p=>{
      if(encore(p))mark(p,'encore')
      mark(p,'sent')
      p.room='hall';p.x=735;p.y=floor
    },()=>this.arrive())
  }
  arrive(){
    const g=this.g
    g.load('hall',440,floor)
    this.animation=this.count=0
    g.setPage('arrival')
    g.sound('wheel')
  }
  arrival(dt:number){
    const previous=this.animation
    this.animation+=dt
    if(previous<2.5&&this.animation>=2.5)this.g.sound('double')
    const count=clamp(Math.floor((this.animation-3.1)/1.05),0,6)
    if(count>this.count){this.count=count;this.g.sound('step')}
    if(this.animation>=10.4)this.finish()
  }
  finish(){
    const g=this.g
    if(!g.has('sent')||g.p.landed===6)return
    if(this.animation<2.5)g.sound('double')
    g.commit('六人全部到站',p=>{p.landed=6},()=>{
      this.count=6
      g.sound('grant')
      g.setPage('farewell')
    })
  }
  chart(){
    const g=this.g
    if(g.p.landed!==6||g.has('route'))return
    g.commit('交还线路，返航星图已保存',p=>mark(p,'route'),()=>{
      g.sound('stamp')
      g.setPage('handoff')
    })
  }
  choose(which:Original){
    const g=this.g
    if(!g.has('route')||g.p.original||!which)return
    g.commit('留存原件 · '+(which==='ticket'?'回程签':'窗景速写'),p=>{p.original=which},()=>{
      g.sound('stamp')
      g.setPage('outro')
    })
  }
}
