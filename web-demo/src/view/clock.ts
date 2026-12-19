import * as T from 'three'
import {mergeGeometries} from 'three/examples/jsm/utils/BufferGeometryUtils.js'
import {clamp, powers, type Card} from '../sim/time'
import type {Game} from '../sim/game'

const tau=2*Math.PI
const roman=['XII','I','II','III','IV','V','VI','VII','VIII','IX','X','XI']
const metal=(color:number,roughness=.29)=>new T.MeshStandardMaterial({color,roughness,metalness:.76})
function engraving(outside=false){
  const c=document.createElement('canvas')
  c.width=c.height=768
  const a=c.getContext('2d')!
  a.translate(384,384)
  const ring=(r:number,ink:string,width:number,from=0,to=tau)=>{
    a.strokeStyle=ink;a.lineWidth=width;a.beginPath();a.arc(0,0,r,from,to);a.stroke()
  }
  if(!outside){
    const ivory=a.createRadialGradient(0,0,230,0,0,378)
    ;['#634325','#fff5bb','#fff4ce','#f7db98','#886136','#3d2319'].forEach((c,i)=>ivory.addColorStop(i/5,c))
    a.beginPath();a.arc(0,0,380,0,tau);a.arc(0,0,236,0,tau,true)
    a.fillStyle=ivory;a.fill()
    for(const r of [241,252,334,338,366,372])ring(r,'#704626',r===252?5:2)
    for(let i=0;i<60;i++){
      a.save();a.rotate(i*tau/60);a.fillStyle='#402515'
      a.fillRect(i%5?-2:-5,-366,i%5?4:10,i%5?15:26)
      if(i%5===0){
        a.font='bold 53px Georgia';a.textAlign='center';a.textBaseline='middle'
        a.fillStyle='#182837';a.fillText(roman[i/5],0,-293)
      }
      a.restore()
    }
  }else{
    ring(350,'#dca360',2);ring(316,'#ffea9a',3);ring(327,'#fffad9',1)
    for(let i=0;i<12;i++){
      a.rotate(tau/12)
      ring(336,'#ffe2a4',5,.045,.48)
      ring(294,'#fff5cc',2,.16,.37)
      a.fillStyle='#fffbdc'
      a.beginPath();a.moveTo(0,-315);a.lineTo(-8,-350);a.lineTo(0,i%3?-366:-384);a.lineTo(8,-350);a.fill()
      for(let j=1;j<5;j++){a.save();a.rotate(j*tau/60);a.fillRect(-2,-347,4,13);a.restore()}
    }
  }
  const tex=new T.CanvasTexture(c);tex.colorSpace=T.SRGBColorSpace
  return tex
}
// A small procedural studio reflection map gives metal parts bright and dark facets.
function lightBox(){
  const c=document.createElement('canvas')
  c.width=256;c.height=128
  const a=c.getContext('2d')!
  const grad=a.createLinearGradient(0,0,0,128)
  ;['#e0f7ff','#779caa','#fff3d7','#4d3628','#9f6f43','#201825'].forEach((v,i)=>grad.addColorStop(i/5,v))
  a.fillStyle=grad;a.fillRect(0,0,256,128)
  for(const x of [10,42,97,158,202,246]){
    a.fillStyle='#1a2133';a.fillRect(x-12,24,8,75)
    a.fillStyle='#ffffff';a.fillRect(x,17,16,85)
  }
  const t=new T.CanvasTexture(c);t.mapping=T.EquirectangularReflectionMapping;t.colorSpace=T.SRGBColorSpace
  return t
}
function teeth(r:number,count:number) {
  const body=new T.Shape()
  for(let i=0;i<count;i++)for(const [phase,m] of [[0,.87],[.2,1],[.58,1],[.8,.87]]){
    const a=(i+phase)*tau/count
    const x=Math.sin(a)*r*m,y=Math.cos(a)*r*m
    if(!phase&&!i)body.moveTo(x,y)
    else body.lineTo(x,y)
  }
  body.closePath()
  for(let i=0;i<5;i++){
    const cut=new T.Path()
    const a=i*tau/5
    cut.absarc(Math.cos(a)*r*.52,Math.sin(a)*r*.52,.225*r,0,tau,false)
    body.holes.push(cut)
  }
  return new T.ExtrudeGeometry(body,{depth:2.6,bevelSegments:1,bevelThickness:.45,bevelSize:.44,curveSegments:6})
}
function needle(r:number,w:number){
  const s=new T.Shape()
  s.moveTo(0,-18);s.lineTo(-w*.7,-12);s.lineTo(-w*.36,r*.48);s.lineTo(-w,r*.67)
  s.lineTo(0,r);s.lineTo(w,r*.67);s.lineTo(w*.36,r*.48);s.lineTo(w*.7,-12);s.closePath()
  return new T.ExtrudeGeometry(s,{depth:1.3,bevelThickness:.36,bevelSize:.45,bevelSegments:1})
}
function mesh(parent:T.Object3D,shape:T.BufferGeometry,mat:T.Material,x=0,y=0,z=0) {
  const obj=new T.Mesh(shape,mat)
  obj.position.set(x,y,z)
  parent.add(obj)
  return obj
}
function hoop(parent:T.Object3D,mat:T.Material,r:number,wire:number,z:number){
  return mesh(parent,new T.TorusGeometry(r,wire,8,96),mat,0,0,z)
}
function boss(parent:T.Object3D,mat:T.Material,x:number,y:number,z:number,r:number,h:number){
  const body=new T.CylinderGeometry(r,r,h,48);body.rotateX(Math.PI/2)
  return mesh(parent,body,mat,x,y,z)
}
export function clockPose(g:Game){
  const cast=g.aiming||g.last?.cast
  if(!cast)return
  const age=g.held?g.held.age:g.last?.age??0
  const fade=g.held?1:1-clamp((age-.54)/.51,0,1)
  const pop=g.held?1-Math.pow(1-clamp(age/.26,0,1),3):1+.12*Math.sin(Math.min(1,age*3.4)*Math.PI)
  const size=(.84+cast.p*.2)*(.58+.42*pop)*Math.sqrt(fade)
  return {x:g.hero.x-g.cam-139,y:g.hero.feet-119,card:cast.card,p:cast.p,age,fade,size}
}
/** World origin is the player's grounded point. Facing never changes the negative X offset. */
export class Orrery {
  root=new T.Group()
  core=new T.Group()
  minute:T.Mesh
  hour:T.Mesh
  second:T.Mesh
  halo:T.Mesh
  rotor:T.Mesh
  wheels:{obj:T.Mesh,rate:number}[]=[]
  gem=new T.MeshBasicMaterial({color:0x95ffff})
  sweepLight=new T.PointLight(0xffedbc,15000,380,2)
  angle=0
  lastCard?:Card
  constructor(scene:T.Scene){
    this.root.name='左侧时计'
    this.root.add(this.core)
    this.root.visible=false
    scene.environment=lightBox()
    scene.environmentIntensity=1.36
    scene.add(this.root,new T.HemisphereLight(0xfff2d2,0x548ba6,1.25))
    const key=new T.DirectionalLight(0xfff1cf,2.8)
    key.position.set(-3,5,6);scene.add(key)
    this.root.add(this.sweepLight)
    const p=this.core,bright=metal(0xffcd65,.18),brass=metal(0xd8862e,.31)
    const dark=metal(0x703b19,.38),ruby=metal(0xa73a2c),silver=metal(0xfff6d8,.21)
    const enamel=new T.MeshStandardMaterial({color:0x0a2638,metalness:.38,roughness:.31})
    boss(p,dark,0,0,-7,86,14);boss(p,enamel,0,0,0,82,6)
    hoop(p,brass,84,5,-2);hoop(p,bright,81,2.3,4);hoop(p,dark,77,2.5,6)
    hoop(p,bright,74.6,1.6,8);hoop(p,bright,48,1.9,8)
    hoop(p,brass,44.8,1.1,5);hoop(p,brass,40,1.1,4)
    const knurl:T.BufferGeometry[]=[]
    for(let i=0;i<96;i++){
      const tooth=new T.BoxGeometry(2.1,3.5,10)
      tooth.translate(0,87.6,-4);tooth.rotateZ(tau*i/96)
      knurl.push(tooth)
    }
    this.rotor=mesh(p,mergeGeometries(knurl),bright)
    knurl.forEach(b=>b.dispose())
    for(let i=0;i<12;i++){
      const a=i*tau/12
      const x=Math.sin(a)*81.7,y=Math.cos(a)*81.7
      boss(p,dark,x,y,5,i%3?2.4:5,4)
      const pin=mesh(p,new T.OctahedronGeometry(i%3?1.8:4.5),i%3?bright:this.gem,x,y,8)
      pin.rotation.z=-a
    }
    // The bow, collar and crown are separate pieces of the pocket watch.
    boss(p,brass,0,93,1,7,10)
    mesh(p,new T.CylinderGeometry(8,6,11,16),bright,0,96,0)
    for(let k=0;k<3;k++)mesh(p,new T.CylinderGeometry(8,8,1.5,16),dark,0,94+3*k,0)
    mesh(p,new T.TorusGeometry(11,2.6,8,32),bright,0,105,-2)
    const face=new T.MeshBasicMaterial({map:engraving(),transparent:true,depthWrite:false,alphaTest:.22})
    mesh(p,new T.PlaneGeometry(150,150),face,0,0,7)
    const positions=[[0,0,16,16,1],[-21,15,13,13,-1],[15,22,13,13,-1],[22,-12,12,12,-1],[-11,-24,14,14,-1],[-29,-5,9,9,1],[3,-36,6,6,1]]
    for(const [i,[x,y,r,n,d]] of positions.entries()){
      const obj=mesh(p,teeth(r,n),i%2?brass:bright,x,y,4.3+i%2)
      this.wheels.push({obj,rate:d*16/n})
      boss(p,dark,x,y,8,3.3,2.3)
      boss(p,silver,x,y,9.8,1.6,1.2)
    }
    hoop(p,brass,12,1.1,11)
    this.hour=mesh(p,needle(44,5.4),bright,0,0,12.5)
    this.minute=mesh(p,needle(65,3.9),dark,0,0,15)
    mesh(this.minute,needle(62,2.5),silver,0,0,1.2)
    this.second=mesh(p,needle(68,.85),ruby,0,0,18.7)
    const counter=hoop(this.second,bright,3.1,1,1);counter.position.y=-15
    boss(p,bright,0,0,20,6.6,3.6)
    mesh(p,new T.IcosahedronGeometry(4.7,1),this.gem,0,0,22)
    this.halo=mesh(this.root,new T.PlaneGeometry(251,251),new T.MeshBasicMaterial({map:engraving(true),transparent:true,depthWrite:false}),0,0,-30)
    const cut=new T.Shape()
    cut.moveTo(-55,36);cut.bezierCurveTo(-47,64,-6,73,32,62)
    cut.quadraticCurveTo(-20,58,-55,36)
    mesh(p,new T.ShapeGeometry(cut),new T.MeshBasicMaterial({color:0xf2faff,transparent:true,opacity:.22,depthWrite:false}),0,0,25)
  }
  update(g:Game,dt:number){
    const a=clockPose(g)
    this.root.visible=!!a
    if(!a)return
    const motion=g.options.motion
    const rate=a.card==='stop'?(g.held&&a.age<.4?-2.7:0):a.card==='fast'?-6.25:4.4
    if(a.card!==this.lastCard){this.angle=0;this.lastCard=a.card}
    this.angle+=dt*rate*(motion?1:.35)*(g.held?1:1.55)
    this.root.position.set(a.x,720-a.y,170)
    this.root.scale.setScalar(a.size)
    this.core.rotation.set(.06+Math.sin(g.real*2.1)*.047,-.24+(motion?Math.sin(g.real*2.6)*.14:0),.035)
    this.gem.color.set(powers[a.card].color)
    this.sweepLight.position.set(-38+68*Math.sin(g.real*2.9),66,68)
    this.halo.rotation.z=motion?g.real*.34:0
    this.rotor.rotation.z=this.angle*.09
    this.minute.rotation.z=-1.09+this.angle*.38
    this.hour.rotation.z=1.035+this.angle*.0316
    this.second.rotation.z=-2.57+this.angle
    this.wheels.forEach(({obj,rate})=>{obj.rotation.z=this.angle*rate})
  }
}
