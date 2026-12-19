import {art} from '../assets'
import type {Game} from '../sim/game'
import {floor,upper} from '../data/rooms'
import {clamp, powers} from '../sim/time'
import {type C, shade, oval, line, dot, box, gold, light, star, mint, imageAt, brass, grad, ink, text, cream, shape} from './paint'

export function sprite(a:C,row:number,frame:number,x:number,y:number,h=128){
  a.drawImage(art.actors,frame*96,row*128,96,128,Math.round(x-h*.375),Math.round(y-h),h*.75,h)
}
export function staff(a:C,i:number,x:number,y:number,t:number,h=128){
  a.save()
  shade(a,x,y,36*h/128)
  const small=Math.floor(Math.sin(t*2.8+i)*1.15)
  sprite(a,4,i,x,y,h+small)
  if(i===0&&Math.sin(t*1.7)>.94){
    line(a,[x-5,y-43,x+5,y-40,x+24,y-43],'#f7c466',2)
  }
  a.restore()
}
export function hero(a:C,g:Game){
  const m=g.hero,b=m.body
  const x=m.x,y=m.feet
  const t=b.t
  const right=m.facing===1
  const casting=g.held||(g.last&&g.last.age<.37)
  const [row,frame]=pose(g,!!casting)
  const ground=m.grounded?y:g.decks.some(d=>x>=d.left&&x<=d.right&&y<upper)?upper:floor
  shade(a,x,ground+1,Math.max(17,47-(ground-y)*.12),9)
  a.save()
  if(m.hurt>0&&g.options.flash&&Math.floor(m.hurt*12)%2===1)a.globalAlpha=.53
  if(b.fast>0&&m.moving){
    a.save()
    for(let j=3;j>=1;j--){
      a.globalAlpha=.13/j
      sprite(a,row,frame,x-m.facing*j*19,y)
    }
    a.restore()
  }
  const rest=row===0&&!casting?Math.round(1.2*Math.sin(t*2.85)):0
  if(m.grounded){
    a.save()
    a.translate(x,y+1);a.scale(1,-.23)
    a.globalAlpha=.13
    sprite(a,row,frame,0,0)
    a.restore()
  }
  a.shadowBlur=4
  a.shadowColor='rgba(10,28,41,.78)'
  a.shadowOffsetY=1
  sprite(a,row,frame,x,y,128+rest)
  a.restore()
  if(casting){
    const c=g.aiming??g.last?.cast
    if(!c)return
    const hand=x+(right?31:-31),hy=y-82
    const col=powers[c.card].color
    a.save()
    if(g.options.flash)a.globalCompositeOperation='lighter'
    light(a,hand,hy,8+c.p*13,col+'a0')
    if(right)line(a,[x+14,hy+3,x+19,hy,x+24,hy+1,x+28,hy-3],'rgba(81,253,255,'+(.48+c.p*.5)+')',1.8)
    star(a,hand,hy,5+c.p*4,'#edffff')
    a.restore()
  }
  if(!m.moving&&!casting&&Math.sin(t*1.25)>.975)star(a,x+(right?7:-8),y-115,4,cream)
  if(m.braking>0){
    for(let k=0;k<5;k++){
      const f=1-m.braking/.32
      oval(a,x-m.facing*(k*7+20*f),y-3-Math.sin(f*Math.PI)*k*2,4*f,2.2,'rgba(255,247,206,'+m.braking*2+')')
    }
  }
}
function pose(g:Game,cast:boolean){
  const h=g.hero,b=h.body
  const side=h.facing===1?0:1
  if(cast)return [0,2+side]
  if(!h.grounded)return [3,side*4+(b.vy>0?1:0)]
  if(h.landed>.04||h.braking>.235&&h.running)return [3,side*4+2]
  if(h.moving)return [side+1,Math.floor(h.walking*4.7)%6]
  if(b.t%9>8.1)return [3,side*4+3]
  return [0,side]
}
function rail(a:C,x:number,y:number,w:number){
  for(const dy of [0,12]){
    box(a,x,y+dy,w,6,1,brass(a,0,y+dy,0,6),ink)
  }
  for(let k=0;k<w;k+=152)box(a,x+k,y-2,11,21,2,brass(a,x+k,y,11),ink)
}
export function coach(a:C,x:number,y:number,w:number,t:number,leaving=0){
  const h=w/2
  imageAt(a,'coach',x,y+h*.054,h,w)
  for(let i=0;i<6;i++){
    if(i<leaving)continue
    const px=x+(i-2.5)*w*.126
    sprite(a,4,i+2,px,y-h*.193+Math.sin(t*2+i),h*.35)
    if(i===0&&Math.sin(t*2)>.8)star(a,px-h*.09,y-h*.51,5,'white')
  }
  a.save()
  a.globalAlpha=.16
  for(let i=0;i<6;i++){
    const cx=x+(i-2.5)*w*.126
    shape(a,[cx+10,y-h*.6,cx+20,y-h*.6,cx-10,y-h*.29,cx-20,y-h*.29],'#fff6d4')
  }
  a.restore()
}
export function branch(a:C,x:number,y:number,t:number) {
  a.save();a.translate(x,y);a.rotate(Math.sin(t*.7)*.012)
  const path=[-195,-51,-108,-45,-71,-34,-45,2,-16,17,17,14,36,-19,44,-68,78,-104]
  line(a,path,'#4a3b25',10);line(a,path,'#9a7136',5)
  line(a,[-67,-30,-53,-74,-32,-86],'#67482d',4)
  for(let i=0;i<24;i++){
    const px=[-125,-100,-63,48,67,-38][i%6]+Math.sin(i*81)*20
    const py=[-51,-48,-64,-65,-99,-80][i%6]+Math.cos(i*42)*16
    a.save();a.translate(px,py);a.rotate(Math.sin(i*11)*1.34)
    oval(a,0,0,17,6,i%2?'#5c812a':'#396849')
    line(a,[-14,0,10,0],'#cee16c',1)
    a.restore()
  }
  for(const [cx,cy] of [[-86,-30],[-34,-63],[60,-51]]){
    dot(a,cx,cy,11,grad(a,cx-6,cy-7,cx+4,cy+9,['#fff089','#ffac12','#e6570d']),'#9e4210')
    dot(a,cx-4,cy-4,2,cream)
  }
  const drop=(t*.27)%1
  oval(a,-8,20+drop*34,2,3.5,'rgba(222,253,255,'+(1-drop)+')')
  a.restore()
}
export function distant(a:C,g:Game){
  if(g.room==='west'){
    rail(a,0,288,2120)
    coach(a,1535,286,506,g.now)
    branch(a,1247,232,g.now)
  }
  if(g.room==='yard'){
    rail(a,936,224,501)
    coach(a,1153,223,333,g.now)
  }
}
export function arrival(a:C,g:Game){
  const time=g.rescue.animation
  const f=clamp(time/2.35,0,1)
  const x=708+1100*Math.pow(1-f,3)
  const door=clamp((time-2.61)/.55,0,1)
  rail(a,0,538,1300)
  const count=clamp(Math.floor((time-3.1)/1.05)+1,0,6)
  coach(a,x,527,808,time,count)
  if(time>2.45){
    const dx=x-210
    box(a,dx-46,319,92,173,6,brass(a,dx-42,310,88),ink,2)
    box(a,dx-41,325,82,165,4,'#153a41',gold,2)
    for(const d of [-1,1]){
      const sx=dx+(d===1?door*40:-40)
      const width=40*(1-door)
      if(width>.25)box(a,sx,327,width,162,2,'#386758',gold)
    }
    const walk=clamp((time-2.45)/.35,0,1)
    if(walk>0)shape(a,[dx-41,487,dx+41,487,dx+54,487+55*walk,dx-54,487+55*walk],brass(a,dx,487,0,55),ink,2)
  }
  staff(a,0,135,546,time)
  sprite(a,0,0,246,546)
  for(let i=0;i<count;i++){
    const t=clamp((time-3.1-i*1.05)/1.22,0,1)
    const exit=x-210,end=993-i*79
    const px=exit+(end-exit)*(t*t*(3-2*t))
    const py=495+58*Math.min(1,t*4)-Math.abs(Math.sin(t*4*Math.PI))*7
    staff(a,i+2,px,py,time,111)
  }
  box(a,477,582,326,62,30,'#143848',gold,2)
  for(let i=0;i<6;i++)dot(a,538+41*i,613,9,i<g.rescue.count?mint:'#355464',gold,1.5)
  text(a,'九号泊位　·　'+g.rescue.count+' / 6',640,675,20)
}
