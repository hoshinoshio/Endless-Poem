import { advance, charge, Hand, preview, remember, speed, type Unit, type Card, type Cast, type Point, clamp } from './time'
import { Motion } from './motion'
import { plans, floor, upper, names, stationOf, type Room, type Station } from '../data/rooms'
import { people, questions, records, type Person } from '../data/records'
import { influence, fileRecord, help } from './inquiry'
import { has, include, log, mark, solved, type Save } from './progress'
import { Machines } from './machines'
import { Battle } from './battle'
import { interact, status } from './stations'
import { JourneyEnd } from './rescue'

export type Page = 'title'|'cabin'|'contract'|'explore'|'arrival'|'farewell'|'handoff'|'ending'|'outro'
export type Signal = 'page'|'panel'|'toast'|'sound'|'cast'|'room'|'update'|'saved'
export type Notice = (s:Signal,data:string)=>void
export type Writer=(p:Save)=>void
export type Held = {card:Card, age:number, point:Point, armed:boolean}
export interface Options {volume:number,music:number,scale:number,slow:number,two:boolean,flash:boolean,motion:boolean,hints:boolean}
export const defaults:Options={volume:.62,music:.36,scale:1,slow:.05,two:false,flash:true,motion:true,hints:true}

export class Game {
  page:Page='title'
  panel=''
  param=''
  room:Room='hall'
  units:Unit[]=[]
  hero=new Motion()
  hand=new Hand()
  held?:Held
  last?:{cast:Cast,age:number}
  battle=new Battle(this)
  devices=new Machines(this)
  rescue=new JourneyEnd(this)
  cam=0
  now=0
  real=0
  autosave=0
  hp=50
  revisit=false
  retry?:()=>void
  returnPanel=''
  on:Notice=()=>{}
  options={...defaults}
  constructor(public p:Save,public write:Writer) {}
  get plan(){return plans[this.room]}
  get all(){return [this.hero.body,...this.units]}
  get fighting(){return this.battle.phase!==0}
  get active(){return this.page==='explore'&&!this.panel}
  get decks(){
    if(this.room==='theater'&&!this.has('curtain'))return []
    if(this.room==='paper'&&!this.has('trained'))return this.plan.deck.slice(0,1)
    if(this.room==='yard'&&this.battle.phase!==2)return []
    return this.plan.deck
  }
  has(id:string){return has(this.p,id)}
  own(id:string){return this.p.records.includes(id)}
  get(id:string){return this.units.find(u=>u.id===id)!}
  say(text:string){this.on('toast',text)}
  sound(id:string){this.on('sound',id)}
  setPage(s:Page) {
    this.cancel()
    this.hero.clear()
    this.panel=''
    this.page=s
    this.on('page',s)
  }
  open(id:string,param=''){
    this.cancel()
    this.hero.clear()
    this.panel=id
    this.param=param
    this.on('panel',id)
  }
  close(){this.open('')}
  /** Apply durable state only after storage succeeds. UI effects run after the commit. */
  commit(note:string,change:(p:Save)=>void=()=>{},done:()=>void=()=>{}) {
    if(this.retry)return false
    const next=structuredClone(this.p)
    next.time=this.now
    next.real=this.real
    next.hp=this.hp
    this.autosave=0
    change(next)
    if(note)log(next,note)
    try{this.write(next)}
    catch(e){
      const previous=this.panel, param=this.param
      this.retry=()=>{this.retry=undefined;this.open(previous,param);this.commit(note,change,done)}
      this.returnPanel=previous
      this.open('write-error',e instanceof Error?e.message:'本地空间不可用')
      return false
    }
    this.p=next
    this.on('saved',note)
    done()
    this.on('update',note)
    return true
  }
  abandonWrite(){
    this.retry=undefined
    this.open(this.returnPanel)
  }
  savePosition(){
    if(!this.safe || this.retry)return
    this.commit('',p=>{p.x=Math.round(this.hero.x);p.y=this.hero.layer})
  }
  get safe(){
    const h=this.hero
    if(this.page!=='explore'||this.fighting||this.rescue.busy||!h.grounded||h.hurt>0||this.held)return false
    if(h.layer!==floor&&h.layer!==upper)return false
    return !this.units.some(u=>u.kind==='carrier'&&!u.locked&&Math.abs(u.x-h.x)<145&&!h.high)
  }
  resume(revisit=false){
    this.revisit=revisit
    this.hand.reset()
    this.real=this.p.real
    this.now=this.p.time
    this.hp=this.p.hp
    this.battle.reset()
    this.rescue.reset()
    if(!this.has('signed')) return this.setPage('cabin')
    if(revisit){this.load('hall',304,floor);return}
    if(this.has('route')) return this.setPage(this.p.original?'ending':'handoff')
    if(this.p.landed===6)return this.setPage('handoff')
    if(this.has('sent'))return this.rescue.arrive()
    this.load(this.p.room,this.p.x,this.p.y)
  }
  sign(){
    this.commit('在契约左页签名',p=>{mark(p,'signed');include(p.visited,'hall')},()=>{
      this.sound('paper')
      this.load('hall',300,floor)
      this.open('arrival-intro')
    })
  }
  load(room:Room,x:number,y:number){
    this.room=room
    this.battle.reset()
    this.rescue.reset()
    this.cancel()
    this.last=undefined
    this.units=this.plan.targets()
    this.devices.reset()
    const validHigh=y===upper&&this.decks.some(s=>s.left<=x&&s.right>=x)
    this.hero.place(clamp(x,205,this.plan.width-128),validHigh?upper:floor)
    this.hero.facing=x>this.plan.width*.67?-1:1
    this.cam=this.cameraGoal
    this.setPage('explore')
    this.on('room',room)
  }
  travel(to:Room,via=''){
    const station=stationOf(to,via||'to-'+this.room)
    const x=station?.x??300
    const step=x>plans[to].width*.6?-96:98
    const dest=clamp(x+step,205,plans[to].width-128)
    const y=station?.y===upper&&plans[to].deck.some(s=>s.left<=dest&&s.right>=dest)?upper:floor
    this.commit('抵达'+names[to],p=>{
      p.room=to;p.x=dest;p.y=y
      mark(p,'from-'+this.room)
      if(to==='yard')mark(p,'lift')
      if(to==='west'&&this.room!=='yard'){
        p.flags=p.flags.filter(k=>k!=='via-garden')
        if(this.room==='garden')mark(p,'via-garden')
      }
      include(p.visited,to)
    },()=>{this.load(to,dest,y);this.sound('door')})
  }
  get cameraGoal(){
    if(this.fighting)return 60
    return clamp(this.hero.x-530,0,this.plan.width-1280)
  }
  get stations():Station[]{
    if(this.fighting)return this.battle.stations
    if(this.rescue.busy)return this.rescue.stations
    const list=this.plan.stations.filter(s=>this.visible(s))
    for(const u of this.units) if(u.kind==='carrier'&&u.stop>0&&!u.locked&&u.id!=='cart') {
      list.push({id:'detach-'+u.id,x:u.x,y:floor,label:'摘下传动扣',art:'hazard'})
    }
    return list
  }
  visible(s:Station) {
    if(s.id==='lift'&&!this.has('lift'))return false
    if(s.id==='mail'&&this.room!=='post'&&!this.has('sentTube'))return false
    if(s.id==='ending'&&!this.p.cards.includes('back'))return false
    if(s.id==='clip'&&this.p.npc.clerk.refused===false&&this.p.npc.smith.refused===false&&!this.has('signed'))return false
    return true
  }
  get nearest(){
    const h=this.hero
    if(!h.grounded)return
    const d=(s:Station)=>Math.abs(s.x-h.x)
    return this.stations.filter(s=>d(s)<=94&&Math.abs(s.y-h.feet)<48).sort((a,b)=>d(a)-d(b))[0]
  }
  get objective(){return status(this)}
  use(){
    if(!this.active||this.held)return
    const s=this.nearest
    if(!s){this.say('走近发亮的菱形标记，再按 E。');return}
    if(this.fighting)return this.battle.use(s)
    if(this.rescue.busy)return this.rescue.use(s)
    interact(this,s)
  }
  take(id:string,after?:()=>void){
    if(this.own(id)){this.open('record',id);return}
    this.commit('取得《'+records[id][0]+'》',p=>{
      include(p.records,id)
      if(id==='blank')help(p.npc.clerk,'paper')
      if(id==='split')help(p.npc.smith,'split')
      if(id==='prints')help(p.npc.smith,'prints')
    },()=>{this.sound('stamp');if(after)after();else this.open('record',id)})
  }
  file(q:string,id:string) {
    if(!this.own(id)||!questions[q])return
    const list=fileRecord(questions[q],this.p.filed[q]||[],id)
    if(!list){this.say('洛笺　'+questions[q].hint);this.sound('miss');return}
    if(this.p.filed[q]?.includes(id)){this.say('这份记录已经夹在这里。');return}
    const was=solved(this.p,q)
    this.commit('归档《'+records[id][0]+'》 · '+questions[q].name,p=>{
      p.filed[q]=list
      if(q==='seat'&&solved(p,q))help(p.npc.clerk,'seat')
      if(q==='wet'&&solved(p,q))help(p.npc.smith,'wet')
    },()=>{
      this.sound(solved(this.p,q)?'stamp':'paper')
      this.say(!was&&solved(this.p,q)?questions[q].answer:'已夹入记录　·　'+questions[q].name)
    })
  }
  grant(card:Card, flag=''){
    if(this.p.cards.includes(card))return
    this.commit('取得时间牌 · '+({stop:'静止',fast:'加速',back:'倒转'})[card],p=>{
      include(p.cards,card);if(flag)mark(p,flag)
      p.x=card==='back'?720:Math.round(this.hero.x);p.y=floor
    },()=>{this.hand.reset();this.sound('grant');this.open('unlocked',card)})
  }
  begin(card:Card,point:Point,armed=false) {
    if(!this.active||this.held)return false
    const reason=this.hand.blocked(card)
    if(!this.p.cards.includes(card)||reason){this.say(reason||'这张牌还没有写进书里。');return false}
    this.held={card,age:0,point,armed}
    this.sound('wind')
    return true
  }
  cancel(){
    if(!this.held)return
    this.held=undefined
    this.sound('paper')
  }
  get aiming(){
    const h=this.held
    if(h)return preview(this.all,h.card,charge(h.age,this.hand.mana),h.point,this.now)
  }
  release(){
    const cast=this.aiming
    this.held=undefined
    if(!cast)return
    if(!this.hand.release(cast)){
      this.sound('miss')
      this.say(cast.misses.length?'这里只有无法生效的目标，魔力已收回。':'未触及目标，魔力已收回。')
      return
    }
    this.last={cast,age:0}
    this.sound(cast.card)
    this.on('cast',cast.card)
    const npc=cast.targets.filter(h=>h.u.kind==='person')
    const first=!this.has('firstCast')
    const hits=cast.targets.map(h=>h.u.name).join('、')
    if(first||npc.length||this.room==='post'||this.fighting||this.rescue.busy) {
      this.commit((first?'首次施法 · ':'施法 · ')+hits+' '+Math.round(cast.p*100)+'%',p=>{
        mark(p,'firstCast')
        for(const {u} of npc) influence(p.npc[u.id as Person],cast.card,this.now)
      })
      if(npc.length){
        const id=npc[0].u.id as Person,r=this.p.npc[id]
        this.say(people[id].name+(r.refused?' 暂时不愿交谈，到大厅留言夹致歉。':'　态度 '+r.score))
      }
    }
    if(this.fighting)this.battle.cast(cast)
    else if(this.rescue.busy)this.rescue.cast(cast)
    else this.devices.cast(cast)
  }
  damage(amount:number,dir=-1){
    if(this.hero.hurt>0&&amount!==5)return
    this.hp=Math.max(this.fighting?1:0,this.hp-amount)
    this.hero.hurt=.85
    this.hero.go=undefined
    this.hero.body.x=clamp(this.hero.x+dir*(this.fighting?98:52),205,this.plan.width-128)
    this.sound('impact')
    if(this.hp>0)return
    this.hp=50
    this.hero.place(this.p.x,this.p.y)
    this.say('回到上一个安全点。记录和已摘下的传动扣都在。')
    this.commit('返回安全点')
  }
  tick(dt:number){
    if(this.panel)return
    if(this.page==='arrival'){this.rescue.arrival(dt);return}
    if(!this.active)return
    this.real+=dt
    if(this.held&&!this.held.armed)this.held.age+=dt
    if(this.last&&(this.last.age+=dt)>1.05)this.last=undefined
    const world=dt*(this.held?this.options.slow:1)
    this.now+=world
    this.hand.update(world,!!this.held)
    for(const u of this.all){
      remember(u,this.now)
      if(!u.locked&&!u.fixed)advance(u,world)
    }
    const h=this.hero
    h.move(world*speed(h.body),this.plan.width,this.decks,this.units)
    if(this.fighting)this.battle.tick(world)
    else if(this.rescue.busy)this.rescue.tick(world)
    else this.devices.tick(world)
    if(!this.held||this.hero.moving)this.cam+=(this.cameraGoal-this.cam)*(1-Math.exp(-world*9))
    if(this.held)this.cam=clamp(this.cam,Math.max(0,h.x-1020),Math.max(0,h.x-204))
    if((this.autosave+=world)>=5&&this.safe)this.savePosition()
  }
}
