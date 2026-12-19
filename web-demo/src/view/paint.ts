import {art} from '../assets'
export type C=CanvasRenderingContext2D
export type Ink=string|CanvasGradient
export const tau=2*Math.PI
export const navy='#153648', ink='#38291f', cream='#ffefd0', gold='#ffd679', mint='#94ede3'
export function line(a:C,pts:number[],color:Ink,w=2) {
  a.beginPath()
  for(let i=0;i<pts.length;i+=2)a.lineTo(pts[i],pts[i+1])
  a.strokeStyle=color
  a.lineWidth=w
  a.stroke()
}
export function shape(a:C,pts:number[],fill:Ink,border?:Ink,w=1){
  a.beginPath()
  for(let i=0;i<pts.length;i+=2)a.lineTo(pts[i],pts[i+1])
  a.closePath()
  finish(a,fill,border,w)
}
function finish(a:C,fill:Ink,border?:Ink,w=1){
  if(fill){a.fillStyle=fill;a.fill()}
  if(border){a.lineWidth=w;a.strokeStyle=border;a.stroke()}
}
export function box(a:C,x:number,y:number,w:number,h:number,r:number,fill:Ink,border?:Ink,lw=1){
  a.beginPath()
  a.roundRect(x,y,w,h,r)
  finish(a,fill,border,lw)
}
export function dot(a:C,x:number,y:number,r:number,fill:Ink,border?:Ink,w=1){
  a.beginPath();a.arc(x,y,r,0,tau);finish(a,fill,border,w)
}
export function oval(a:C,x:number,y:number,w:number,h:number,color:Ink){
  a.beginPath();a.ellipse(x,y,w,h,0,0,tau);finish(a,color)
}
export function grad(a:C,x:number,y:number,x2:number,y2:number,stops:string[]){
  const g=a.createLinearGradient(x,y,x2,y2)
  stops.forEach((s,i)=>g.addColorStop(i/(stops.length-1),s))
  return g
}
export function brass(a:C,x:number,y:number,w:number,h=0){return grad(a,x,y,x+w,y+h,['#78431d','#e8a842','#fff5ac','#dd9242','#92501f','#ffce72'])}
export function light(a:C,x:number,y:number,r:number,from:string,to='rgba(255,255,245,0)'){
  const g=a.createRadialGradient(x,y,0,x,y,r)
  g.addColorStop(0,from);g.addColorStop(1,to)
  dot(a,x,y,r,g)
}
export function star(a:C,x:number,y:number,r:number,c:Ink){
  a.save();a.translate(x,y);a.scale(r,r)
  shape(a,[0,-1,.18,-.22,.76,0,.18,.22,0,1,-.18,.22,-.76,0,-.18,-.22],c)
  a.restore()
}
export function text(a:C,str:string,x:number,y:number,size=16,color:Ink=cream,weight=600){
  a.font=weight+' '+size+'px "Microsoft YaHei UI","PingFang SC",sans-serif'
  a.textAlign='center';a.textBaseline='middle'
  a.fillStyle=color;a.fillText(str,x,y)
}
export function tag(a:C,str:string,x:number,y:number,col=gold,size=15){
  const w=Array.from(str).reduce((v,c)=>v+(c.charCodeAt(0)>255?size:9),0)+24
  box(a,x-w/2,y-15,w,30,5,'rgba(10,37,47,.92)',col,1.4)
  text(a,str,x,y+1,size,cream)
}
export function imageAt(a:C,key:string,x:number,y:number,height:number,width?:number){
  const img=art[key]
  if(!img)return
  const w=width??height*img.width/img.height
  a.drawImage(img,x-w/2,y-height,w,height)
}
export function shade(a:C,x:number,y:number,w=50,h=8){
  a.save();a.translate(x,y);a.scale(w,h)
  light(a,0,0,1,'rgba(34,18,23,.6)','rgba(41,25,31,0)');a.restore()
}
export function cog(a:C,x:number,y:number,r:number,angle=0,teeth=16,blue=false) {
  a.save()
  a.translate(x,y)
  const g=brass(a,-r,-r,2*r,1.4*r)
  dot(a,0,0,r*.98,ink,'#fff2bc',1.4)
  a.rotate(angle)
  for(let i=0;i<teeth;i++){
    a.rotate(tau/teeth)
    box(a,-r*.097,-r*1.07,r*.194,r*.2,1,g,ink,1)
  }
  dot(a,0,0,.93*r,g,ink,1.6)
  dot(a,0,0,.76*r,blue?'#277576':'#183846',ink,1.8)
  dot(a,0,0,.68*r,'','#71908d',.9)
  for(let i=0;i<6;i++){
    a.rotate(tau/6)
    shape(a,[-.1*r,0,-.055*r,-r*.78,.075*r,-r*.78,.13*r,0],g,ink,1)
    dot(a,0,.845*r,.035*r,'#694629')
  }
  dot(a,0,0,.31*r,g,ink,1.4);dot(a,0,0,.17*r,navy,cream,1)
  dot(a,0,0,.095*r,mint)
  star(a,0,-r*.87,r*.15,'#fffbd3')
  a.restore()
}
export function lamp(a:C,x:number,y:number,on:boolean,c=mint,r=6){
  dot(a,x,y,r+3,navy,'#e2b875',1.7)
  dot(a,x,y,r,on?c:'#386060')
  if(on)light(a,x,y,r*3,c+'99')
  dot(a,x-r*.25,y-r*.32,Math.max(1,r*.25),cream)
}
