import { Sound } from '../audio'
import { World } from '../view/world'
import {Game,defaults,type Options,type Signal} from '../sim/game'
import {Library,fresh,valid,mark,missing,has,canSign,type Save,type Original,type Slot} from '../sim/progress'
import {clamp,cards,powers,type Card} from '../sim/time'
import {apologize,help,takeGift} from '../sim/inquiry'
import {questions,people,type Person} from '../data/records'
import {names,type Room} from '../data/rooms'
import {Hud,$} from './hud'
import {pages,type Intro} from './pages'
import {panels} from './panels'
import type {Journal} from './book'
import {bindInputs} from './input'

const id=()=>Date.now().toString(36)+'-'+Math.random().toString(36).slice(2,9)
const newIntro=():Intro=>({first:-1,second:-1,error:false,note:''})
const journal=():Journal=>({tab:'inquiry',selection:'',question:'',hints:false})
const optionsKey='ep.web.preferences'
function restored(){
  const options:Options={...defaults}
  if(matchMedia('(prefers-reduced-motion: reduce)').matches)options.motion=options.flash=false
  try{
    const saved=JSON.parse(localStorage.getItem(optionsKey)||'{}')
    for(const k of Object.keys(options) as (keyof Options)[]){
      if(typeof saved[k]===typeof options[k])Object.assign(options,{[k]:saved[k]})
    }
    options.scale=clamp(options.scale,.8,1.4)
    options.slow=clamp(options.slow,.02,.3)
  }catch{/* Device default settings remain available. */}
  return options
}
export class App {
  g:Game
  world=new World($('#world'))
  hud=new Hud()
  sound=new Sound()
  slots:Slot[]=[]
  intro=newIntro()
  journal=journal()
  stack:{key:string,v:string}[]=[]
  sample=-1
  angle=0
  scale=1
  lastSound=.6
  toastTimer=0
  saveTimer=0
  lastFrame=0
  needsPaint=true
  lastTick=0
  pointer=-1
  constructor(){
    this.g=new Game(fresh(id()),p=>this.store.save(p))
    this.g.options=restored()
    this.g.on=(s,v)=>this.signal(s,v)
    this.prefs()
    this.resize()
    this.renderPage()
    bindInputs(this)
    requestAnimationFrame(this.frame)
  }
  get store(){return new Library(localStorage)}
  refreshSlots(){
    try{this.slots=this.store.slots()}
    catch{this.slots=[];this.g.say('本地存储不可用。请允许浏览器保存本机数据。')}
  }
  resize(){
    this.scale=Math.min(innerWidth/1280,innerHeight/720)
    document.documentElement.style.setProperty('--stage',String(this.scale))
    this.world.resize()
    this.needsPaint=true
  }
  prefs(save=false) {
    const o=this.g.options
    document.documentElement.style.setProperty('--ui',String(o.scale))
    document.documentElement.classList.toggle('still',!o.motion)
    this.sound.volume(o)
    if(save){
      try{localStorage.setItem(optionsKey,JSON.stringify(o))}
      catch{this.g.say('偏好只在本次会话内有效。')}
    }
  }
  signal(s:Signal,v:string){
    this.needsPaint=true
    if(s==='sound')this.sound.play(v)
    if(s==='page'){this.stack=[];this.renderPage()}
    if(s==='panel'){
      if(!v)this.stack=[]
      this.paintPanel()
    }
    if(s==='update'&&this.g.panel==='book')this.paintPanel()
    if(s==='toast'){
      const el=$('#toast')
      el.textContent=v
      el.hidden=!v
      clearTimeout(this.toastTimer)
      this.toastTimer=window.setTimeout(()=>el.hidden=true,3400)
    }
    if(s==='saved'&&v){
      $('.saved').classList.add('show')
      clearTimeout(this.saveTimer)
      this.saveTimer=window.setTimeout(()=>$('.saved').classList.remove('show'),1400)
    }
  }
  renderPage(){
    const g=this.g
    if(g.page==='title')this.refreshSlots()
    const root=$('#page')
    root.innerHTML=pages(g,this.intro,this.slots)
    root.dataset.page=g.page
    $('#stage').dataset.page=g.page
    $('#world').hidden=!['explore','arrival'].includes(g.page)
    this.hud.update(g)
    this.paintPanel()
    $('#toast').hidden=true
  }
  paintPanel(){
    const modal=$('#modal')
    const scrolls=Array.from(modal.querySelectorAll('.leafScroll,.recordTray,.content')).map(e=>e.scrollTop)
    const same=modal.dataset.key===this.g.panel
    modal.dataset.key=this.g.panel
    modal.innerHTML=panels(this)
    modal.hidden=!this.g.panel
    modal.classList.toggle('dialog',!!modal.querySelector('.conversation'))
    if(same)modal.querySelectorAll('.leafScroll,.recordTray,.content').forEach((e,i)=>e.scrollTop=scrolls[i]||0)
    $('#page').inert=!!this.g.panel
    $('#hud').inert=!!this.g.panel
  }
  push(key:string,param=''){
    if(this.g.panel)this.stack.push({key:this.g.panel,v:this.g.param})
    this.g.open(key,param)
  }
  back(){
    const g=this.g
    if(g.held){g.cancel();return}
    if(g.panel==='write-error'){g.abandonWrite();return}
    if(g.panel){
      if(g.panel==='book'&&this.journal.selection){this.journal.selection='';this.paintPanel();return}
      const prev=this.stack.pop()
      g.open(prev?.key||'',prev?.v)
      return
    }
    if(g.page==='contract'){this.defer();return}
    if(g.page==='arrival'){g.rescue.finish();return}
    if(g.page==='ending'||g.page==='outro'){g.setPage('title');return}
    if(g.page!=='title')g.open('pause')
  }
  create(){
    const p=fresh(id())
    try{this.store.save(p)}
    catch{this.g.say('无法新建本机记录，原有旅程未变。请检查浏览器的存储权限与空间。');return}
    this.resume(p)
  }
  resume(p:Save,ending=false){
    const g=this.g
    this.intro=newIntro();this.journal=journal()
    this.stack=[]
    if(has(p,'found'))Object.assign(this.intro,{first:1,second:2,note:'焊缝重合了。'})
    g.p=structuredClone(p)
    g.retry=undefined
    g.resume()
    if(ending)g.setPage('ending')
  }
  export(p:Save){
    const a=document.createElement('a')
    a.download='晴庭档案馆-'+p.id+'.json'
    a.href=URL.createObjectURL(new Blob([JSON.stringify(p,null,2)],{type:'application/json'}))
    a.click()
    setTimeout(()=>URL.revokeObjectURL(a.href),2000)
  }
  async import(file:File){
    try{
      const p=JSON.parse(await file.text())
      if(!valid(p))throw new Error('该文件不属于当前章节或未通过校验。')
      p.id=id();p.seq=0
      this.store.save(p)
      this.refreshSlots()
      this.paintPanel()
      this.g.say('已将副本作为独立旅程导入。')
    }catch(e){this.g.say(e instanceof Error?e.message:'导入失败，原记录未变。')}
  }
  private chooseBuoy(row:number,i:number){
    const u=this.intro,g=this.g
    if(g.has('found'))return
    const key=row?'second':'first'
    u[key]=i
    if(i!==[1,2][row]){
      u.error=true;u[key]=-1
      g.sound('miss')
    }else{
      u.error=false
      u.note='这一段已标记。再比对另一排的黄漆和折线。'
    }
    if(u.first===1&&u.second===2){
      u.note='两处焊缝重合。可以接通交接频道。'
      g.commit('两段航迹经过同一只浮标',p=>mark(p,'found'),()=>g.sound('double'))
    }
    this.renderPage()
  }
  private defer(){
    this.g.commit('暂缓签署，回到驾驶席',p=>mark(p,'deferred'),()=>this.g.setPage('cabin'))
  }
  private signoff(who:Person){
    const g=this.g,k=who==='clerk'?'receipt':'permit'
    if(g.p.npc[who].refused||g.has(k))return
    if(!canSign(g.p,who)){
      g.say(who==='clerk'?'请出示归还物和乘客的完整凭据。':'请出示两次试印，或原签与分道图。')
      return
    }
    g.commit(who==='clerk'?'小满签发接车联':'乌桐签发检修联',p=>mark(p,k),()=>{g.sound('stamp');g.open('talk',who)})
  }
  private contact(op:string,id:Person){
    const g=this.g
    if(op==='chat'){this.push('chat',id);return}
    if(op==='signoff'){this.signoff(id);return}
    if(op==='sorry'){
      g.commit('给'+people[id].name+'的道歉信',p=>apologize(p.npc[id]),()=>g.open('apology'))
      return
    }
    if(op==='fix'){
      g.commit(people[id].fix,p=>{
        const r=p.npc[id]
        if(!r.repair||r.refused)return
        help(r,'repair')
        r.repair=false
      },()=>g.open('talk',id))
      return
    }
    g.commit('收到'+people[id].gift,p=>takeGift(p.npc[id]),()=>{g.open('talk',id);g.say('收下了'+people[id].gift+'。')})
  }
  private file(q:string){
    const g=this.g,b=this.journal
    b.question=q
    if(b.selection){
      const id=b.selection
      g.file(q,id)
      if(g.p.filed[q]?.includes(id))b.selection=''
    }else if(!g.p.filed[q]?.length)g.say(b.hints?questions[q].hint:'先选右页的一份记录。')
    this.paintPanel()
  }
  openBook(id='',tab='inquiry'){
    const g=this.g
    if(g.page!=='explore')return
    this.stack=[]
    this.journal={...journal(),tab,selection:id,hints:this.journal.hints}
    g.open('book')
  }
  execute(action:string){
    const [op,v,sub]=action.split(':')
    const g=this.g,r=g.rescue
    this.sound.unlock(g.options)
    if(op!=='use')g.sound('click')
    if(g.panel==='write-error'&&!['close','cancel-write','retry'].includes(op))return
    switch(op){
      case 'close':this.back();break
      case 'retry':g.retry?.();break
      case 'cancel-write':g.abandonWrite();break
      case 'full':if(document.fullscreenElement)void document.exitFullscreen();else void document.documentElement.requestFullscreen().catch(()=>g.say('当前窗口不支持全屏。'));break
      case 'mute':if(g.options.volume){this.lastSound=g.options.volume;g.options.volume=0}else g.options.volume=this.lastSound;this.prefs(true);this.renderPage();break
      case 'pause':case 'help':case 'settings':case 'history':case 'logs':case 'saves':case 'channel':case 'mail':case 'lift':this.push(op);break
      case 'reset-options':g.options={...defaults};this.prefs(true);this.paintPanel();break
      case 'title':if(g.safe)g.savePosition();if(!g.retry)g.setPage('title');break
      case 'new':if(this.slots.length||g.page!=='title')this.push('new');else this.create();break
      case 'create':this.create();break
      case 'continue':case 'load':case 'read':{
        const slot=op==='continue'?this.slots.find(s=>s.data):this.slots[Number(v)]
        if(!slot?.data)break
        const latest=this.store.read(slot.key)
        if(latest.data)this.resume(latest.data,op==='read')
        if(latest.recover)g.say('本次从上一份有效记录恢复。')
        break
      }
      case 'migrate':this.push('migrate',v);break
      case 'migrate-confirm':try{this.resume(this.store.migrate(this.slots[Number(v)],id()))}catch(e){g.say((e as Error).message)}break
      case 'export':this.export(this.slots[Number(v)].data!);break
      case 'export-current':this.export(g.p);break
      case 'import':$('#loadFile').click();break
      case 'buoy':this.chooseBuoy(+v,+sub);break
      case 'replay':if(!g.has('found'))this.intro=newIntro();else this.intro.note='前一段与返向航迹相隔二十分钟，右上折角和漆痕重合。';this.renderPage();break
      case 'buoy-help':this.intro.error=true;this.renderPage();break
      case 'play-log':this.radio();break
      case 'contract':g.setPage('contract');break
      case 'defer':this.defer();break
      case 'ask':g.commit(v==='ship'?'检查停泊':'询问乘客',p=>mark(p,v),()=>{
        this.renderPage();g.say(v==='ship'?'司辰　接驳船已停入安全泊位，动力保持。':'克洛诺斯　六位都好。刚才还往总台寄了张单子。')
      });break
      case 'sign':g.sign();break
      case 'use':g.use();break
      case 'receive':g.take('meal');break
      case 'book':this.openBook(v||'');break
      case 'tab':this.journal.tab=v;this.journal.selection='';this.paintPanel();break
      case 'select':this.journal.selection=this.journal.selection===v?'':v;this.paintPanel();break
      case 'file':this.file(v);break
      case 'record':this.push('record',v);break
      case 'clues':this.journal.hints=!this.journal.hints;this.paintPanel();break
      case 'reply':g.take(v);break
      case 'inside':g.commit('六人就座回条',p=>mark(p,'inside'),()=>g.open('inside'));break
      case 'chat':case 'gift':case 'signoff':case 'sorry':case 'fix':this.contact(op,v as Person);break
      case 'rain':g.sound('rain');break
      case 'print':
        if(g.devices.test===2){g.take('prints');break}
        g.devices.test++;g.sound(g.devices.test===1?'click':'double');this.paintPanel();break
      case 'along':g.take('split');break
      case 'across':g.say('纸边起了毛。把纸放平，沿着纹路再试一次。');break
      case 'sample':this.sample=Number(v);this.angle=g.own('view')?30:0;this.paintPanel();break
      case 'rotate':if(this.sample<0){g.say('请先选择一张藏卡。');break}this.angle=this.angle===30?-30:this.angle+30;this.paintPanel();break
      case 'take-card':
        if(this.sample!==1||this.angle!==0){g.say('再看看向下弯、又向上折的那一枝。');break}
        g.take('orange');break
      case 'go':g.travel(v as Room,'lift');break
      case 'battle':case 'drill':g.battle.start(1,op==='drill');break
      case 'withdraw':this.push('withdraw');break
      case 'withdraw-yes':g.battle.leave();break
      case 'stand-down':g.load('yard',825,544);break
      case 'requirements':g.open(missing(g.p).length?'check':'dispatch');break
      case 'gap':if(v==='book')this.openBook();else g.say('最近的查验点　·　'+names[v as Room]+(v==='yard'?'，走到右侧信口。':'，可乘回访梯。'));break
      case 'set-berth':case 'set-platform':case 'set-end':
        if(op==='set-berth')r.berth=+v
        if(op==='set-platform')r.platform=+v
        if(op==='set-end')r.end=v
        r.test=false;r.message='';this.paintPanel();break
      case 'trial':if(r.berth&&r.end&&r.platform){r.tryHook();this.paintPanel()}else g.say('请选择货位、牵引端和大厅泊位。');break
      case 'prepare':r.prepare();break
      case 'tighten':if(r.stage==='hooked')r.advance();break
      case 'unlock':if(r.stage==='taut')r.advance();else {g.sound('miss');g.say('机械联锁挡住了钳柄。先收紧回程索。')}break
      case 'send':r.send();break
      case 'skip':r.finish();break
      case 'handoff':g.setPage('handoff');break
      case 'chart':r.chart();break
      case 'original':this.push('original',v);break
      case 'lock':g.open('lock',v);break
      case 'lock-confirm':r.choose(v as Original);break
      case 'later':g.setPage('outro');break
      case 'ending':g.setPage('ending');break
      case 'revisit':g.resume(true);break
    }
  }
  radio(){
    this.g.sound('post')
    this.g.say('远处的交接频道　「收到。」')
    const synth=window.speechSynthesis
    const voice=synth?.getVoices().find(v=>v.lang.startsWith('zh')&&v.localService)
    if(!voice||!this.g.options.volume)return
    const msg=new SpeechSynthesisUtterance('渡七号领航舱。收到。')
    msg.voice=voice;msg.volume=this.g.options.volume;msg.rate=.87
    synth.speak(msg)
  }
  select(c:Card){
    const g=this.g
    if(!g.p.cards.includes(c)){g.say(powers[c].lesson+'　·　完成练习后解锁');return}
    g.cancel()
    g.begin(c,{x:g.hero.x+220,y:g.hero.feet-115},true)
  }
  selectNumber(n:number){if(cards[n])this.select(cards[n])}
  frame=(now:number)=>{
    const dt=this.lastFrame?clamp((now-this.lastFrame)/1000,0,.12):0
    this.lastFrame=now
    const g=this.g
    if(!document.hidden){
      let left=dt
      while(left>0){
        const step=Math.min(left,1/90)
        g.tick(step)
        left-=step
      }
      if(this.needsPaint||!g.panel){
        this.world.render(g,dt)
        if(g.page==='explore'&&(now-this.lastTick>=32||!!g.held||this.needsPaint)){
          this.hud.update(g)
          this.lastTick=now
        }
        this.needsPaint=false
      }
      this.sound.update(g)
    }
    requestAnimationFrame(this.frame)
  }
}
