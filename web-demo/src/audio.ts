import type {Game,Options} from './sim/game'
/** A quiet chamber score: 32 eighth notes, plucked bass answered by a flute. */
const phrase=[74,78,81,0,83,81,78,0,76,78,74,69,71,0,0,0,78,81,85,86,83,0,78,0,76,74,71,0,69,0,0,0]
const bass=[50,45,47,42,43,50,45,45]
const scale=(note:number)=>440*2**((note-69)/12)
export class Sound {
  ctx?:AudioContext
  master?:GainNode
  music?:GainNode
  step=0
  beat=0
  noise?:AudioBuffer
  nextGate=0
  unlock(opts:Options){
    if(this.ctx){
      if(this.ctx.state==='suspended')void this.ctx.resume()
      return
    }
    if(!window.AudioContext)return
    const c=this.ctx=new AudioContext()
    this.master=c.createGain()
    this.master.connect(c.destination)
    this.music=c.createGain()
    this.music.connect(this.master)
    this.volume(opts)
    this.noise=c.createBuffer(1,c.sampleRate*.4,c.sampleRate)
    const samples=this.noise.getChannelData(0)
    for(let i=0;i<samples.length;i++)samples[i]=Math.random()*2-1
  }
  volume(o:Options){
    if(!this.ctx)return
    this.master!.gain.setTargetAtTime(o.volume,this.ctx.currentTime,.025)
    this.music!.gain.setTargetAtTime(o.music,this.ctx.currentTime,.1)
  }
  tone(hz:number,d:number,loud:number,wave:OscillatorType='sine',delay=0,end=hz,music=false,attack=.009) {
    const c=this.ctx
    if(!c||c.state!=='running'||loud<=0)return
    const osc=c.createOscillator(),v=c.createGain(),t=c.currentTime+delay
    osc.type=wave
    osc.frequency.setValueAtTime(hz,t)
    if(hz!==end)osc.frequency.exponentialRampToValueAtTime(end,t+d)
    v.gain.setValueAtTime(.00001,t)
    v.gain.linearRampToValueAtTime(loud,t+attack)
    v.gain.exponentialRampToValueAtTime(.00001,t+d+.012)
    osc.connect(v);v.connect(music?this.music!:this.master!)
    osc.start(t);osc.stop(t+d+.02)
    osc.onended=()=>{osc.disconnect();v.disconnect()}
  }
  scrape(d:number,v:number,hz:number,delay=0){
    const c=this.ctx
    if(!c||!this.noise)return
    const t=c.currentTime+delay
    const src=c.createBufferSource(),vol=c.createGain(),f=c.createBiquadFilter()
    src.buffer=this.noise;f.type='bandpass';f.frequency.value=hz
    vol.gain.setValueAtTime(v,t);vol.gain.exponentialRampToValueAtTime(.0001,t+d)
    src.connect(f);f.connect(vol);vol.connect(this.master!)
    src.start(t);src.stop(t+d)
    src.onended=()=>{src.disconnect();vol.disconnect();f.disconnect()}
  }
  update(g:Game){
    const c=this.ctx
    if(!c||!g.options.volume||document.hidden)return
    const play=g.page==='explore'||g.page==='arrival'
    const quiet=play&&g.room==='theater'
    const now=c.currentTime
    if(quiet&&g.active&&g.devices.playing&&!g.get('horn')?.stop&&now>this.nextGate){
      this.play('clack')
      this.nextGate=now+(g.get('horn').fast?.5:1)
    }
    if(now<this.beat||g.page==='arrival'&&g.rescue.count<6)return
    const west=play&&g.room==='west'
    const camp=g.page==='cabin'||g.page==='contract'
    const n=this.step%32
    const gain=quiet?.04:g.panel?.48:1
    const note=phrase[n]
    if(note&&!camp){
      const pitch=scale(note+(west?12:0))
      this.tone(pitch,1.31,.15*gain,'sine',0,pitch,true,.075)
      this.tone(pitch*2.002,.75,.027*gain,'sine',0,pitch*2.002,true,.065)
      if(west)this.tone(pitch/2,1.6,.042*gain,'triangle',.15,pitch/2,true,.17)
    }
    if(n%2===0){
      const pitch=scale(bass[Math.floor(n/4)]+(n%4?7:0))
      this.tone(pitch,1.28,.175*gain,'triangle',0,pitch,true)
      this.tone(pitch*2.002,.72,.09*gain,'sine',.026,pitch*2,true)
      if(n%4===0)this.tone(pitch*3,2.2,.065*gain,'sine',.17,pitch*3,true,.24)
    }
    this.beat=now+(g.fighting?.236:camp?.53:.336)
    this.step++
  }
  play(id:string){
    if(!this.ctx||this.ctx.state!=='running')return
    const ding=(hz:number,v=.106,d=.48,delay=0)=>{
      this.tone(hz,d,v,'sine',delay)
      this.tone(hz*2.009,d*.54,v*.32,'sine',delay)
    }
    switch(id){
      case 'click':this.tone(846,.078,.083,'triangle',0,655);break
      case 'step':this.scrape(.14,.09,510);this.tone(122,.09,.06,'sine',.01,83);break
      case 'paper':this.scrape(.25,.079,2680);this.scrape(.11,.09,3760,.08);break
      case 'double':ding(719);ding(984,.125,.41,.169);break
      case 'clack':this.tone(320,.096,.13,'triangle',0,252);this.scrape(.095,.086,920);break
      case 'impact':
      case 'stamp':this.scrape(.18,.31,400);this.tone(173,.23,.28,'triangle',0,58);break
      case 'clamp':this.scrape(.22,.17,845);this.tone(192,.28,.18,'triangle',.08,81);ding(1231,.063,.31,.12);break
      case 'warn':this.scrape(.31,.18,2050);this.tone(95,.32,.068,'triangle',0,312);break
      case 'wheel':for(let i=0;i<10;i++)this.tone(78+i*3,.16,.059,'triangle',i*.13,51);break
      case 'miss':ding(330,.06,.19);ding(277,.059,.21,.091);break
      case 'rain':for(let i=0;i<52;i++)this.scrape(.09,.032,1100+Math.random()*3400,Math.random()*1.34);break
      case 'wind':this.tone(185,.56,.073,'sine',0,443);ding(986,.04);break
      case 'fast':for(let i=0;i<7;i++)ding(scale(72+i*2),.064,.38,.109*i-.006*i*i);break
      case 'stop':ding(1318,.144,1.32);ding(1645,.054,.78,.04);this.scrape(.091,.13,1700);break
      case 'back':this.tone(1505,.76,.093,'sine',0,211,false,.53);this.scrape(.16,.14,1100,.52);break
      case 'post':this.scrape(.34,.09,1400);this.tone(366,.38,.1,'sine',0,960);ding(674,.12,.56,.31);break
      case 'grant':[62,69,74,78,81,86].forEach((n,i)=>ding(scale(n),.116,1.55,i*.13));break
      default:ding(587,.091,.45);ding(880,.075,.81,.11)
    }
  }
}
