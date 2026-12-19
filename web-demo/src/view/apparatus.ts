import {clamp, type Unit} from '../sim/time'
import {sweep} from '../sim/machines'
import {floor} from '../data/rooms'
import type {Game} from '../sim/game'
import {dangerLine} from './stage'
import {brass,box,cog,cream,dot,gold,grad,imageAt,ink,lamp,light,line,mint,navy,oval,shape,tag,text,type C} from './paint'

const brassPipe=(a:C,x:number,y:number,x1:number,y1:number,w=17)=>{
  const horiz=y1===y
  line(a,[x,y,x1,y1],'#3f3128',w+4)
  line(a,[x,y,x1,y1],brass(a,x-(horiz?0:w/2),y-(horiz?w/2:0),horiz?0:w,horiz?w:0),w)
}
function timeLine(a:C,x:number,y:number,v:number,total:number,label:string){
  const n=clamp(1-v/total,0,1)
  tag(a,label+'  '+Math.max(0,total-v).toFixed(1)+' 秒',x,y)
  box(a,x-80,y+19,160,6,3,navy)
  box(a,x-80,y+19,n*160,6,3,n>.3?gold:'#ff8867')
}
function gate(a:C,g:Game){
  const d=g.devices,u=g.get('grid'),w=g.get('wheel')
  const on=['passing','ready'].includes(d.grid)
  const open=on?1:d.grid==='done'?.76:Math.max(.12,.35*Math.sin(u.t*4)+.45)
  for(const x of [628,811]){
    brassPipe(a,x,538,x,357,14)
    box(a,x-26,527,52,17,2,brass(a,x-20,527,50),ink)
  }
  const tube=grad(a,0,391,0,433,['#3f6a69','#f6ffe7','#84d8d3','#579799','#144057','#fef4b6'])
  box(a,551,390,474,42,19,tube,ink,2)
  for(let j=0;j<8;j++){
    const v=(w.t*.7+j*.13)%1
    oval(a,579+v*428,411,3,19,'#dcffffad')
  }
  for(const x of [565,608,804,959,1007])box(a,x,383,15,55,2,brass(a,0,383,0,55),ink,1.5)
  const cx=d.grid==='done'?981:d.grid==='miss'?691:651+clamp(d.tube/.35,0,1)*210
  box(a,cx-29,397,58,28,9,cream,ink,2)
  for(const s of [-1,1])box(a,cx+20*s-4,396,8,30,2,brass(a,0,397,0,30),ink)
  dot(a,cx,411,8,'#b64e34','#f4bd67',1.4)
  const y=411-open*39
  box(a,711,319,78,184,6,'#0e3144d6',gold,3)
  box(a,724,333,52,155,3,brass(a,724,333,52),ink)
  box(a,726,y+18,48,42,5,on?'#a7fff5':'#534138',navy,2)
  for(let i=0;i<4;i++){
    const xx=725+i*14
    box(a,xx,337,7,y+18-337,2,brass(a,xx,337,7),ink)
    box(a,xx,y+60,7,489-y-60,2,brass(a,xx,y+60,7),ink)
  }
  cog(a,750,346,21,u.t*2,12)
  line(a,[711,411,722,411],gold,4);line(a,[778,411,789,411],gold,4)
  lamp(a,750,480,on)
  cog(a,w.x,w.y,44,w.t*3.4)
  tag(a,'分信栅',750,291,on?mint:gold)
  tag(a,'送信轮',895,336)
  if(d.grid==='done'){
    line(a,[998,390,998,289],ink,5)
    shape(a,[999,286,1049,298,999,316],'#c4533d',gold)
  }
}
function projector(a:C,g:Game){
  const d=g.devices
  for(const [u,v] of [[g.get('reel'),d.reel],[g.get('horn'),d.voice]] as const){
    brassPipe(a,u.x,530,u.x,369,11)
    box(a,u.x-51,521,102,21,4,brass(a,u.x-51,521,102),ink)
    cog(a,u.x,u.y,u.w/2,v*1.7)
    tag(a,u.name,u.x,292)
    box(a,u.x-54,444,108,45,4,navy,gold,2)
    for(let i=0;i<9;i++)line(a,[u.x-44+i*11,457,u.x-44+i*11,i===4?474:465],gold,1.5)
    const px=u.x+Math.sin(v*Math.PI)*44
    shape(a,[px-7,478,px,464,px+7,478],mint)
    lamp(a,u.x,510,!d.playing)
  }
  if(d.film>=0){
    const u=g.get('film')
    box(a,1017,414,86,68,4,'#122f44b0',gold,3)
    box(a,u.x-33,424,66,49,3,'#243535',cream)
    for(let i=0;i<3;i++)box(a,u.x-28+i*19,434,16,29,1,'#a3dac8')
    if(d.film>=1)timeLine(a,1098,322,d.film-1,2,'片尾')
  }
  const h=g.get('hoist')
  brassPipe(a,1300,537,1300,366)
  cog(a,1300,422,49,h.t*1.7)
  tag(a,'升幕轮',1300,342)
  const y=g.has('curtain')?178:398
  for(let i=0;i<11;i++){
    const x=1350+31*i
    box(a,x,147,39,y-118+Math.cos(i*1.2)*12,15,grad(a,x,0,x+36,0,['#632332','#c85a47','#862c33','#59202e']),'#fbc56d',1.5)
  }
  brassPipe(a,1335,148,1707,148,13)
}
function turnout(a:C,g:Game) {
  const d=g.devices,u=g.get('feed')
  box(a,671,282,306,95,8,'#133946e8',gold,2)
  const path1=[699,313,950,313],path2=[803,313,855,353,948,353]
  line(a,path1,'#b5b996',5);line(a,path2,'#b5b996',5)
  const run=clamp(d.run/1.9,0,1)
  const curve=!d.blocked&&d.run>.7
  const x=698+run*248,y=313+(curve?clamp((x-803)/52,0,1)*40:0)
  box(a,x-13,y-16,26,18,4,'#bd4b31',cream,2)
  lamp(a,693,350,d.punch>=1)
  lamp(a,739,350,d.punch===2&&!d.blocked&&d.run>.7)
  box(a,683,399,155,37,3,cream,ink)
  box(a,701,411,13,13,1,d.punch?'#5ccdca':cream,ink)
  box(a,743,411,31,13,6,d.punch===2&&!d.blocked?'#5ccdca':cream,ink)
  if(d.blocked)box(a,735,403,77,29,0,'#d6b88e',ink)
  cog(a,u.x,u.y,41,u.t*2)
  tag(a,'送料轮',938,397)
}
function paper(a:C,g:Game){
  const d=g.devices,u=g.get('spindle')
  brassPipe(a,720,531,720,395)
  cog(a,u.x,u.y,49,u.t*1.5+u.value*4)
  box(a,619,454,204,43,7,navy,gold,2)
  box(a,628+u.value*97,463,87,25,1,cream,ink)
  for(let i=0;i<4;i++)dot(a,637+u.value*97+i*19,475,3,navy)
  line(a,[719,449,719,505],gold,4)
  tag(a,'卷轮',720,322)
  if(d.spool>=1&&!d.demo)timeLine(a,720,270,d.spool-1,1.8,'倒转')
  if(g.has('trained'))lamp(a,719,513,true)
  for(const [id,x] of [['roller',1230],['fan',1380]] as const){
    const u=g.get(id)
    cog(a,x,u.y,u.w/2,u.t*(id==='fan'?3.4:1.2))
    tag(a,u.name,x,u.y-71)
  }
  if(d.clip>0&&d.clip<3){
    for(let i=0;i<7;i++){
      const r=(g.now*.5+i*.14)%1
      light(a,1240+Math.sin(i*2)*36,493-r*88,16+14*r,'rgba(246,255,237,.55)')
    }
  }
}
function flap(a:C,g:Game) {
  const d=g.devices,u=g.get('flap'), y=g.room==='paper'?332:300
  box(a,u.x-60,y-17,120,34,5,'#1c404376',gold,2)
  box(a,u.x-58,u.y-12,116,24,4,brass(a,u.x-58,u.y,116),ink,1.5)
  for(let k=-2;k<=2;k++)box(a,u.x+19*k-5,u.y-8,10,16,2,navy)
  lamp(a,u.x,u.y,u.locked)
  if(d.bridge>=.8)timeLine(a,u.x,y-60,d.bridge-.8,1.8,'翻板')
}
function west(a:C,g:Game){
  const u=g.get('brush')
  box(a,389,421,202,88,7,navy,gold,2)
  for(let i=0;i<3;i++){
    box(a,402+i*62,433,51,66,3,cream,ink)
    box(a,407+i*62,447,41,8,2,'#82592b')
    text(a,['Ⅰ','Ⅱ','Ⅲ'][i],428+i*62,479,16,ink)
  }
  brassPipe(a,391,405,590,405,11)
  box(a,u.x-10,401,20,47,2,brass(a,u.x-10,401,20),ink)
  box(a,u.x-41,437,82,24,4,brass(a,u.x-41,437,82),ink)
  for(let k=-9;k<=9;k++)line(a,[u.x+4*k,461,u.x+4*k,471],ink,3)
  tag(a,'槽口刷',490,367)
}
function claw(a:C,g:Game,u:Unit){
  const s=sweep(u.t),y=u.y,x=u.x
  if(!u.locked&&!u.stop&&(s.warn||s.danger))dangerLine(a,x,floor,s.fraction,s.danger,g.options.flash)
  brassPipe(a,x,192,x,y-34,21)
  for(let k=0;k<3;k++)box(a,x-17,207+k*20,34,9,2,navy,gold)
  cog(a,x,y-29,30,u.t*1.8)
  for(const sign of [-1,1]){
    const k=s.open?1:s.danger?.35:1-.5*s.fraction
    const path=[x+sign*12,y-32,x+sign*53*k,y+7,x+sign*50*k,y+41,x+sign*32*k,y+47]
    line(a,path,ink,19);line(a,path,'#c88341',15);line(a,path,'#ffdb87',5)
    dot(a,x+sign*53*k,y+7,9,navy,gold,2)
  }
  box(a,x-28,496,56,41,6,navy,gold,2)
  lamp(a,x,514,u.locked||s.open,u.locked?mint:gold,9)
  tag(a,u.locked?'已松开':s.open?(u.stop?'按 E 松扣':'张开'):s.warn?'即将横扫':'闭合',x,295,u.locked?mint:gold)
}
function combat(a:C,g:Game){
  const b=g.battle
  if(b.phase===1){
    brassPipe(a,389,188,1093,188,23)
    for(const u of g.units)claw(a,g,u)
    return
  }
  if(b.phase===2){
    const u=g.get('winch')
    cog(a,u.x,u.y,58,u.t*2.6)
    tag(a,'卷扬轮',630,327)
    const rise=clamp(b.lift/10,0,1)
    box(a,893,533-132*rise,29,12+132*rise,4,brass(a,893,533,29),ink)
    box(a,877,527-132*rise,60,15,3,'#ae513b',gold)
    const x=1310-b.elapsed*47
    imageAt(a,'cart',x,535,104)
    timeLine(a,757,241,b.elapsed,8,'空架')
    tag(a,'止挡 '+Math.floor(rise*100)+'%',907,361)
    return
  }
  brassPipe(a,472,262,967,262,14)
  for(const u of g.units){
    const x=u.x
    box(a,x-12,258,24,196,5,navy,gold,2)
    box(a,x-32,293,64,66,5,'#1d3f47a0',mint,2)
    box(a,x-24,u.y-27,48,55,8,brass(a,x-24,u.y,48),ink,2)
    lamp(a,x,u.y,true,u.locked?mint:gold,10)
    if(u.locked)tag(a,'扣牢',x,225,mint)
  }
  if(b.launched&&b.pins>0)timeLine(a,720,216,b.pins,1.8,'倒转')
}
function hook(a:C,g:Game){
  const r=g.rescue,ring=g.get('ring')
  const taut=['taut','released'].includes(r.stage)
  brassPipe(a,532,265,882,265,13)
  a.beginPath();a.moveTo(390,405);a.quadraticCurveTo(539,taut?376:503,693,343)
  a.strokeStyle=ink;a.lineWidth=9;a.stroke()
  a.strokeStyle=gold;a.lineWidth=4;a.stroke()
  line(a,[695,344,716,368,740,342,732,330],ink,18)
  line(a,[695,344,716,368,740,342,732,330],gold,13)
  const x=ring.x
  brassPipe(a,x,262,x,321,11)
  dot(a,x,342,25,'',ink,13);dot(a,x,342,25,'',brass(a,x-25,324,51),9)
  tag(a,'拖环',x,232)
  if(ring.locked)dot(a,x,342,14,mint,navy,3)
  const sign=g.get('old')
  box(a,sign.x-25,sign.y-32,50,64,4,cream,ink)
  text(a,'旧签',sign.x,sign.y,15,navy)
  if(r.busy)tag(a,taut?'回程索已绷紧':'回程索松弛',480,344,taut?mint:gold)
  if(r.stage==='moving'&&r.attempt>1)timeLine(a,769,184,r.attempt-1,1.8,'倒转')
  if(r.stage==='released')lamp(a,1070,422,true)
}
export function apparatus(a:C,g:Game){
  switch(g.room){
    case 'post':gate(a,g);break
    case 'theater':projector(a,g);break
    case 'ticket':turnout(a,g);break
    case 'paper':paper(a,g);flap(a,g);break
    case 'garden':flap(a,g);break
    case 'west':west(a,g);break
    case 'yard':if(g.fighting)combat(a,g);else hook(a,g);break
  }
}
