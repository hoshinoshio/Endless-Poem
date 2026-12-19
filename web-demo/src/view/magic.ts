import {art} from '../assets'
import {clamp, powers, type Cast} from '../sim/time'
import type {Game} from '../sim/game'
import {clockPose} from './clock'
import {box,cog,cream,dot,gold,grad,ink,light,line,mint,navy,shape,star,tau,text,type C} from './paint'

function traced(a:C,x:number,y:number,r:number,c:string,progress:number,angle:number){
  a.save()
  a.translate(x,y)
  const halo=a.createRadialGradient(0,0,0,0,0,r)
  halo.addColorStop(0,c+'11');halo.addColorStop(.89,c+'18');halo.addColorStop(1,c+'60')
  dot(a,0,0,r,halo,'#102c3f',4)
  dot(a,0,0,r,'',c,2.1)
  dot(a,0,0,r-5,'',cream+'af',1.2)
  a.rotate(angle)
  for(let j=0;j<48;j++){
    a.rotate(tau/48)
    const major=!(j%6)
    line(a,[0,-r+1,0,-r+(major?12:5)],cream,major?2.5:1)
    if(major)shape(a,[0,-r-8,-5,-r,0,-r+7,5,-r],c,navy,1)
  }
  a.restore()
  dot(a,x,y,8,'',navy,3)
  dot(a,x,y,8,'',cream,1.6)
  for(const n of [-1,1]){line(a,[x+n*5,y,x+n*16,y],cream);line(a,[x,y+n*5,x,y+n*16],cream)}
  a.beginPath();a.arc(x,y,21,-Math.PI*.5,-Math.PI*.5+tau*progress)
  a.strokeStyle=c;a.lineWidth=3.5;a.stroke()
}
function markTargets(a:C,c:Cast,cam:number){
  for(const {u,reason,before} of c.misses.concat(c.targets)){
    const x=u.x-cam-u.w/2-4,y=u.y-u.h/2-4,w=u.w+8,h=u.h+8
    a.save()
    const color=reason?'#dfddd6':powers[c.card].color
    if(reason)a.setLineDash([5,5])
    box(a,x,y,w,h,5,reason?'#17212a36':color+'18',navy,4)
    box(a,x,y,w,h,5,'',color,2.4)
    a.restore()
    if(!reason){
      for(const dx of [0,w])for(const dy of [0,h]){
        line(a,[x+dx+(dx?-9:9),y+dy,x+dx,y+dy,x+dx,y+dy+(dy?-9:9)],cream,3)
      }
    }
    if(!before)continue
    const ex=before.x-cam,ey=before.y
    if(Math.hypot(ex-u.x+cam,ey-u.y)>3){
      line(a,[u.x-cam,u.y,ex,ey],navy,4)
      line(a,[u.x-cam,u.y,ex,ey],color,2)
      box(a,ex-u.w*.5,ey-u.h*.5,u.w,u.h,4,'#b9a8ff45',cream,2)
      star(a,ex,ey,11,cream)
    }
    if(u.id==='spindle'||u.id==='film'){
      const tx=before.value*97+(u.id==='film'?1058:668)
      box(a,tx-cam-42,u.id==='film'?422:462,84,25,3,'#b374f477',cream,2)
    }
  }
}
function details(a:C,g:Game,c:Cast){
  const color=powers[c.card].color
  const cx=c.at.x-g.cam,cy=c.at.y
  const list=c.targets.map(h=>h.u.name)
  const trouble=c.misses.map(h=>h.u.name+' · '+h.reason).join('　')
  const count=c.targets.length
  const rows=[list.join('、')||'未触及有效目标',trouble].filter(Boolean)
  const w=268,h=56+22*rows.length
  let x=cx>935?cx-w-69:cx+74
  if(cx<g.hero.x-g.cam-35)x=cx-w-80
  if(x<10)x=cx+66
  x=clamp(x,10,1269-w)
  const y=clamp(cy-h-66,89,562-h)
  box(a,x,y,w,h,7,'rgba(9,31,45,.96)',color,1.3)
  const px=Math.round(c.p*100)
  text(a,powers[c.card].title+'　'+px+'%　·　'+c.seconds.toFixed(2)+' 秒',x+w/2,y+21,17,color)
  box(a,x+18,y+37,w-36,3,2,'#45636d')
  box(a,x+18,y+37,(w-36)*c.p,3,2,color)
  for(let j=0;j<rows.length;j++){
    const s=rows[j]
    text(a,s,x+w/2,y+58+j*22,Math.min(15,231/s.length),j||!count?'#ffc6a8':cream)
  }
  const hld=g.held!
  const mx=clamp(hld.point.x-g.cam+26,24,1256),my=clamp(hld.point.y+22,32,683)
  if(Math.abs(mx-cx)>10||Math.abs(my-cy)>10){
    a.save();a.translate(mx,my);a.rotate(.16)
    box(a,-13,-19,26,38,3,navy,gold,2)
    a.drawImage(art[c.card],-11,-17,22,34)
    a.restore()
  }
}
function trail(a:C,g:Game,c:Cast,time:number){
  const k=clockPose(g)!
  const tx=c.at.x-g.cam,ty=c.at.y,col=powers[c.card].color
  const dir=c.card==='back'?-1:1
  const motion=g.options.motion
  const seed=motion?time:0
  a.save()
  if(g.held){
    a.fillStyle='rgba(5,22,40,.24)';a.fillRect(0,0,1280,720)
  }
  const dx=tx-k.x,dy=ty-k.y
  const dest=dy*.5-clamp(Math.abs(dx)*.45,89,232)
  const p=(s:number)=>[k.x+dx*s,k.y+2*(1-s)*s*dest+dy*s*s]
  if(c.at.y<600&&c.at.y>0&&Math.hypot(dx,dy)>180){
    a.beginPath();a.moveTo(k.x,k.y);a.quadraticCurveTo(k.x+dx*.5,k.y+dest,tx,ty)
    a.strokeStyle=col+'bb';a.lineWidth=1.6;a.stroke()
    const speed=c.card==='stop'?.077:c.card==='fast'?.7:.4
    for(let i=0;i<26;i++){
      const z=(i/26+10+(seed*speed*dir)%1)%1
      const [x,y]=p(z)
      if(i%4===0)star(a,x,y,4,cream)
      else dot(a,x,y+Math.sin(i*31+seed*2.7)*7,i%2?1.9:1,'#fff7d8')
    }
  }
  light(a,k.x,k.y,135*k.size,'#0b2d45a8','#0e163800')
  if(g.options.flash)light(a,k.x,k.y,124*k.size,col+'bf',col+'00')
  const spin=dir*(c.card==='stop'?.24:1.14)
  for(let i=0;i<56;i++){
    const theta=i*7.149+seed*spin*(.4+(i%4)*.1)
    const r=(92+(i*13%55))*k.size
    const x=k.x+r*Math.cos(theta),y=k.y+r*Math.sin(theta)
    a.globalAlpha=.6+.36*Math.sin(i*68+seed*2.5)
    if(i%6===0)star(a,x,y,4+i%7,cream)
    else dot(a,x,y,1+i%3*.4,i%2?gold:col)
  }
  a.restore()
}
function burst(a:C,g:Game,c:Cast,t:number){
  const col=powers[c.card].color
  a.save()
  a.translate(c.at.x-g.cam,c.at.y)
  const f=1-(1-t)**3
  a.globalAlpha=clamp(1-t*1.15,0,1)
  if(g.options.flash&&t<.25)light(a,0,0,122,col+'9b',col+'00')
  const momentum=c.card==='back'?1-f:f
  dot(a,0,0,(.58+momentum*.77)*c.radius,'',col,2)
  dot(a,0,0,(.41+momentum*.84)*c.radius,'',cream,1)
  for(let j=0;j<28;j++){
    a.rotate(tau/28)
    const r=(.4+momentum*.81)*c.radius+(j%4)*13
    if(c.card==='stop')shape(a,[0,r-14,-3,r,0,r+9,3,r],cream,col)
    if(c.card==='fast')line(a,[-5,r+10,0,r,5,r+10],gold,2)
    if(c.card==='back'){
      a.beginPath();a.arc(0,0,r,t*2,t*2+.18)
      a.strokeStyle=j%2?cream:col;a.lineWidth=1.6;a.stroke()
    }
    if(j%3===0)star(a,0,r,8,cream)
  }
  a.restore()
}
function fallback(a:C,g:Game){
  const k=clockPose(g)!
  a.save();a.translate(k.x,k.y);a.scale(k.size,k.size)
  const goldFace=grad(a,-70,-70,65,65,['#713e1e','#fff6ad','#d17828','#fff5aa','#603319'])
  dot(a,0,0,89,navy,goldFace,8);dot(a,0,0,71,'#f8dfaa',ink,3)
  dot(a,0,0,48,'#1d3941',gold,4)
  const t=(k.card==='stop'?0:k.card==='fast'?4:-3)*g.real
  for(let i=0;i<3;i++)cog(a,23*Math.cos(i*tau/3),23*Math.sin(i*tau/3),20,i%2?t:-t,13)
  for(let i=0;i<12;i++){a.rotate(tau/12);line(a,[0,-74,0,-80],cream,2);text(a,['I','II','III','IV','V','VI','VII','VIII','IX','X','XI','XII'][i],0,-61,14,navy)}
  a.rotate(t);line(a,[0,14,0,-60],ink,5);line(a,[0,14,0,-55],cream,2)
  a.rotate(-2.2);line(a,[0,11,0,-39],gold,5);dot(a,0,0,5,mint,ink,2)
  a.restore()
}
export function aim(a:C,g:Game,useFallback:boolean){
  const c=g.aiming||g.last?.cast
  if(!c)return
  const now=g.real, k=clockPose(g)!
  a.save()
  a.globalAlpha=k.fade
  trail(a,g,c,now)
  if(useFallback)fallback(a,g)
  if(g.held){
    const dir=c.card==='back'?-1:c.card==='fast'?1.3:.31
    traced(a,c.at.x-g.cam,c.at.y,c.radius,powers[c.card].color,c.p,g.options.motion?now*dir:0)
    markTargets(a,c,g.cam)
    details(a,g,c)
  }else if(g.last)burst(a,g,c,Math.min(1,g.last.age/1.04))
  a.restore()
}
