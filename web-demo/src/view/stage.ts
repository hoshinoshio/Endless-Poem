import {floor,upper,stationOf,type Station} from '../data/rooms'
import {solved} from '../sim/progress'
import {clamp, powers, type Unit} from '../sim/time'
import {sweep} from '../sim/machines'
import type {Game} from '../sim/game'
import {staff, distant, hero, arrival} from './actors'
import {brass,box,cog,cream,dot,gold,grad,imageAt,ink,lamp,light,line,mint,navy,oval,shade,shape,star,tag,text,type C} from './paint'
import {apparatus} from './apparatus'
import {aim} from './magic'

function platform(a:C,l:number,r:number,y:number){
  box(a,l,y,r-l,19,4,grad(a,l,y,l,y+18,['#fff1c7','#eeb65c','#916133','#385358','#123343']),ink,1.6)
  line(a,[l+2,y+1,r-2,y+1],'#ffffdc',4)
  line(a,[l+3,y+13,r-3,y+13],'#83d7ca',2)
  for(let x=l+14;x<r;x+=46){
    box(a,x,y,4,18,1,'#654427')
    dot(a,x+2,y+9,3,'#f5d895',ink)
  }
  for(let x=l+30;x<r-90;x+=157){
    line(a,[x,y+22,x+44,y+57,x+88,y+22],'#3b615a',5)
    line(a,[x,y+20,x+44,y+54,x+88,y+20],gold,2)
    dot(a,x+44,y+52,6,brass(a,x+38,y+52,12),ink)
  }
}
function floorway(a:C,g:Game){
  const w=g.plan.width, y=floor
  a.fillStyle=grad(a,0,483,0,593,['#fff4cf00','#fff4cf76','#c4966948','#11293877'])
  a.fillRect(0,483,w,110)
  for(let j=0;j<2;j++){
    const dy=y+8+j*17
    line(a,[0,dy,w,dy],brass(a,0,dy-3,0,6),6)
    line(a,[0,dy+3,w,dy+3],'#4c362b',1.5)
  }
  for(let x=0;x<w;x+=72){
    shape(a,[x,551,x+4,551,x-2,569,x-6,569],'#835c3a',gold)
    dot(a,x,559,2,cream,ink)
  }
  box(a,0,y+34,w,13,0,grad(a,0,577,0,591,['#fff0b7','#bb804a','#533525','#142e37']))
  a.fillStyle=grad(a,0,589,0,719,['#0c272e94','#143542ac','#092433d9'])
  a.fillRect(0,589,w,134)
  a.lineCap='round'
  for(let i=0;i<w+160;i+=160){
    a.beginPath();a.arc(i,681,81,Math.PI,2*Math.PI)
    a.strokeStyle='#ffdc9166';a.lineWidth=2;a.stroke()
    box(a,i+75,593,10,130,3,'#19353e83','#c588516e')
    dot(a,i+80,605,6,'#a46938','#fcd878')
  }
  const z=g.options.motion?g.now:0
  a.save();a.globalAlpha=.13
  for(let i=0;i<66;i++){
    const k=i%11
    const x=Math.floor(i/11)*336+Math.sin(i*1.86)*65+Math.sin(z*.41+i)*6
    const fy=551+Math.cos(i)*13
    a.save();a.translate(x,fy);a.rotate(Math.sin(k+z*.46)*.43)
    oval(a,0,0,12+i%4,4,'#3d4c36')
    a.restore()
  }
  a.restore()
  for(const p of g.decks){
    const lx=p.left+41
    for(let i=0;i<5;i++){
      const sy=y-i*32
      line(a,[lx-21,sy-12,lx+21,sy-12],'#e2a858',3)
    }
    for(const dx of [-21,21])box(a,lx+dx-2,upper,5,floor-upper,2,brass(a,lx+dx-2,y,5),'#905728')
    platform(a,p.left,p.right,p.y)
    for(let j=0;j<2;j++){
      const sy=upper-28-j*12
      line(a,[lx-9,sy+6,lx,sy,lx+9,sy+6],navy,6)
      line(a,[lx-9,sy+6,lx,sy,lx+9,sy+6],cream,2.7)
    }
  }
}
const propTypes:Record<string,[string,number]>={cabinet:['cabinet',118],mail:['postbox',147],door:['door',174],lift:['lift',168],map:['rack',105],sound:['projector',102],punch:['desk',118],rack:['rack',117],proof:['press',115],desk:['desk',125],slots:['cabinet',88],window:['rack',130],film:['projector',86],awning:['rack',85]}
function prop(a:C,g:Game,s:Station){
  const {x,y,art,id}=s
  const d=g.devices
  if(x<g.cam-170||x>g.cam+1450)return
  a.save()
  shade(a,x,y,art==='door'?90:67)
  if(propTypes[art]){
    const [img,h]=propTypes[art]
    const shifted=id==='peel'&&solved(g.p,'wet')?-35:0
    imageAt(a,img,x+shifted,y,h)
  }
  if(art==='clerk'||art==='smith'){
    const u=g.get(art)
    staff(a,art==='clerk'?0:1,x,y,u.t,art==='clerk'?128:133)
    if(art==='clerk'&&solved(g.p,'seat'))shape(a,[x+27,y-49,x+39,y-41,x+23,y-37],cream,ink)
  }
  if(art==='door'&&s.to){
    const toLeft=x<400
    tag(a,(toLeft?'‹  ':'')+s.label+(toLeft?'':'  ›'),x,y-193,gold,15)
  }
  if(art==='foot'){
    for(const dir of [-1,1]){
      oval(a,x+dir*11,y-1,8,5,'#694225')
      oval(a,x+dir*11,y-2,7,3,gold)
    }
    line(a,[x-40,y,x+40,y],gold,2)
  }
  if(art==='clip'){
    box(a,x-24,y-87,48,69,3,'#754c2d',gold,2)
    box(a,x-20,y-79,40,54,2,cream)
    box(a,x-11,y-89,22,12,2,brass(a,x-11,y-89,22))
    for(let i=0;i<4;i++)line(a,[x-13,y-67+i*9,x+10,y-67+i*9],'#7c553f',1)
  }
  if(art==='berth'){
    for(const sign of [-1,1])box(a,x+sign*57,y-100,7,100,3,brass(a,x+sign*57,y,8),ink)
    box(a,x-57,y-90,114,60,5,'#194755',gold,2)
    text(a,'09',x,y-67,25,cream)
    text(a,'空 泊 位',x,y-44,14,gold)
    box(a,x-44,y-23,88,18,3,brass(a,x-44,y-23,88),ink)
    box(a,x-37,y-19,74,6,2,navy)
    if(!g.own('blank'))box(a,x-28,y-17,56,15,1,cream,ink)
    if(!g.has('uncovered'))imageAt(a,'cart',x,y,91)
  }
  if(art==='pedal'){
    box(a,x-45,y-10,90,10,2,'#657779',ink)
    const dy=d.pedal>0?12:27
    shape(a,[x-40,y-10,x+40,y-dy,x+40,y-dy-7,x-40,y-16],brass(a,x-40,y,80),ink)
    if(d.pedal>0){
      box(a,x-20,y-76,40,52,1,cream,ink)
      for(const dx of [-5,5])line(a,[x+dx,y-65,x+dx,y-33],'#ae5431',3)
    }
  }
  if(art==='press'){
    imageAt(a,'press',x,y,158)
    const t=d.press,active=t>=1
    const ty=y-80+clamp(t,0,1)*35
    if(t>=0)box(a,x-38,y-44,76,6,2,cream,ink)
    box(a,x-5,y-92,10,ty-y+90,3,brass(a,x-5,y,10),ink)
    box(a,x-41,ty-12,82,13,2,brass(a,x-41,y,84),ink)
    lamp(a,x+54,y-94,active,mint,9)
    if(active){
      line(a,[x-5,y-70,x-5,y-55,x+5,y-55,x+5,y-70],mint,3)
      tag(a,'按 E 扣闸',x,y-176,mint)
    }
  }
  if(art==='clamp'||art==='lever'){
    box(a,x-40,y-20,80,20,3,brass(a,x-40,y,80),ink)
    line(a,[x,y-18,x+22,y-71],ink,11);line(a,[x,y-18,x+22,y-71],gold,6)
    dot(a,x+22,y-71,11,'#d35935',cream)
    cog(a,x,y-30,24,0,10)
  }
  if(art==='awning'){
    for(let k=-2;k<=2;k++)box(a,x+k*30-15,y-120,30,39,6,k%2?'#b53832':'#fff9de',ink)
  }
  if(art==='glass')light(a,x,y-30,18,'#fff8c8a0')
  a.restore()
}
export function hazard(a:C,g:Game,u:Unit,disabled:boolean){
  const {x,y,t}=u,d=sweep(t)
  const frozen=!!u.stop||disabled
  const level=d.danger?1:d.warn?.35*d.fraction:0
  const jawX=x+(d.danger?((t%3.2-2.45)/.35-.5)*177:-66)
  if(!frozen&&(d.warn||d.danger))dangerLine(a,x,floor,d.fraction,d.danger,g.options.flash)
  if(u.id==='cart')imageAt(a,'cart',x,floor,84)
  else{
    shade(a,x,floor,69)
    box(a,x-50,y-27,100,49,7,grad(a,0,y-26,0,y+23,['#8da39a','#274850','#1b343d']),gold,2)
    for(const s of [-1,1])cog(a,x+31*s,y+21,19,t*2.8,11)
    box(a,x-55,y-42,110,15,3,brass(a,x-55,y,110),ink,2)
    cog(a,x,y-5,21,t*2.15,12)
    lamp(a,x,y-7,!!d.warn||frozen,frozen?mint:'#ff8648')
  }
  if(disabled||frozen){
    box(a,x-55,y-43,110,6,2,mint,navy,1.4)
    for(const k of [-1,1])line(a,[x+43*k,y-41,x+43*k,y-55],cream,2)
    return
  }
  const yy=floor-75+level*36
  line(a,[x,y+6,jawX,yy],ink,13);line(a,[x,y+6,jawX,yy],gold,8)
  box(a,jawX-13,yy-22,26,46,5,'#af513a',cream,2)
}
export function dangerLine(a:C,x:number,y:number,f:number,active:boolean,flashes:boolean){
  const h=active?11:7
  box(a,x-108,y-h,216,h,2,active&&flashes?'#fd5126':'#dc744acc','#963f20',1.5)
  for(const d of [-1,1])line(a,[x+108*d,y-h-4,x+108*(1-f)*d,y-h-4],cream,4)
  for(let i=-94;i<107;i+=24)line(a,[x+i,y,x+i+6,y-h],cream,2)
}
function markers(a:C,g:Game){
  const near=g.nearest
  const [target]=g.objective
  const t=g.options.motion?g.now:0
  for(const s of g.stations){
    if(s.art==='hazard'||s.to)continue
    const focus=s.id===target||s.id===near?.id
    const cl=g.own(s.id)?'#9adcc7':focus?'#ffdb85':'#fff6cd'
    const x=s.x,y=s.y-(s.art==='foot'?64:propTypes[s.art]?.[1]??128)-22+Math.sin(t*2.45+s.x)*3
    if(Math.abs(g.hero.x-x)<44&&Math.abs(g.hero.feet-y-94)<45)continue
    const size=focus?12:8
    if(focus)light(a,x,y,25,'#ffc34dc2')
    shape(a,[x,y-size,x+size*.82,y,x,y+size,x-size*.82,y],navy,cl,1.8)
    if(focus)star(a,x,y,6,cl)
    else dot(a,x,y,2,cl)
  }
  const aimAt=stationOf(g.room,target)
  if(!aimAt||g.fighting||g.held||!g.options.hints)return
  const x=aimAt.x-g.cam
  if(x<20||x>1260){
    const f=x<20?-1:1,u=g.cam+(f>0?1249:31)
    const y=aimAt.y-96
    for(let k=0;k<2;k++) {
      const l=u-f*k*11,pts=[l-6*f,y-9,l+2*f,y,l-6*f,y+9]
      line(a,pts,navy,7);line(a,pts,gold,3)
    }
  }
}
function effects(a:C,g:Game){
  for(const u of g.all){
    if(u.locked||(!u.stop&&!u.fast))continue
    const c=u.stop?'stop':'fast',color=powers[c].color
    const ratio=u[c]/powers[c].seconds
    const x=u.x-u.w/2,y=u.y-u.h/2
    box(a,x-6,y-6,u.w+12,u.h+12,7,color+'24',color,2)
    box(a,x-5,y-13,u.w+10,5,2,navy)
    box(a,x-5,y-13,(u.w+10)*ratio,5,2,color)
    if(c==='fast')for(let i=0;i<3;i++)line(a,[x-9,y+20+i*9,x-33+6*i,y+20+i*9],color,2)
  }
}
export function drawStage(a:C,g:Game,clockFallback=false){
  a.clearRect(0,0,1280,720)
  a.save()
  a.lineJoin=a.lineCap='round'
  if(g.page==='arrival'){
    floorway(a,g)
    arrival(a,g)
    a.restore()
    return
  }
  a.translate(-g.cam,0)
  distant(a,g)
  floorway(a,g)
  for(const s of g.stations)prop(a,g,s)
  for(const u of g.units)if(u.kind==='carrier')hazard(a,g,u,u.locked)
  apparatus(a,g)
  if(!g.held)markers(a,g)
  hero(a,g)
  effects(a,g)
  a.restore()
  aim(a,g,clockFallback)
}
