import {floor,half,upper,type Platform} from '../data/rooms'
import {clamp,unit,type Unit} from './time'

export class Motion {
  body=unit('hero','月璃','hero',300,floor-half,46,half*2)
  facing=1
  moving=false
  running=false
  braking=0
  walking=0
  landed=0
  grounded=true
  hurt=0
  drop=0
  layer=floor
  go?:number
  keys=new Set<string>()
  get x(){return this.body.x}
  get feet(){return this.body.y+half}
  get high(){return this.layer===upper}
  place(x:number,y:number){
    Object.assign(this.body,{x,y:y-half,vy:0,stop:0,fast:0,samples:[],tick:0})
    this.layer=y
    this.moving=false
    this.grounded=true
    this.drop=0
    this.go=undefined
  }
  clear(){
    this.go=undefined
    this.keys.clear()
    this.moving=false
  }
  jump(){
    if(!this.grounded||this.body.stop>0) return false
    this.body.vy=-747
    this.grounded=false
    this.drop=0
    return true
  }
  change(direction:number,platforms:Platform[]) {
    if(this.body.stop>0||!this.grounded) return false
    if(direction<0 && this.feet<floor) {
      this.grounded=false
      this.drop=.45
      this.body.vy=125
      return true
    }
    const canAscend=platforms.some(p=>this.x>=p.left-10&&this.x<=p.right+10&&this.feet>p.y)
    return direction>0&&canAscend&&this.jump()
  }
  move(dt:number, width:number, decks:Platform[], machines:Unit[]) {
    if(!dt)return
    const b=this.body
    const was=this.grounded
    const old=this.feet
    const right=this.keys.has('KeyD')||this.keys.has('ArrowRight')
    const left=this.keys.has('KeyA')||this.keys.has('ArrowLeft')
    const run=this.keys.has('ShiftLeft')||this.keys.has('ShiftRight')
    let dir=Number(right)-Number(left)
    if(dir) this.go=undefined
    this.running=run||this.go!==undefined
    const distance=(this.running?370:219)*dt
    if(this.go!==undefined&&Math.abs(this.go-b.x)<=Math.max(3,distance)) {
      b.x=this.go
      this.go=undefined
    }
    if(this.go!==undefined) dir=Math.sign(this.go-b.x)
    this.braking=Math.max(0,this.braking-dt)
    this.landed=Math.max(0,this.landed-dt)
    this.hurt=Math.max(0,this.hurt-dt)
    this.drop=Math.max(0,this.drop-dt)
    if(this.moving&&dir===0&&was) this.braking=.32
    this.moving=dir!==0
    if(dir)this.facing=dir
    const prev=b.x
    b.x=clamp(b.x+dir*distance,205,width-128)
    if(was)this.walking+=Math.abs(prev-b.x)/110
    b.vy=Math.min(960,b.vy+1500*dt)
    b.y+=b.vy*dt
    this.grounded=false
    if(b.vy<0)return
    let ground=floor
    const all=decks.concat(machines.filter(m=>m.kind==='carrier'&&(m.stop>0||m.locked))
      .map(u=>({left:u.x-u.w/2,right:u.x+u.w/2,y:u.y-u.h/2})))
    if(!this.drop) {
      for(const s of all){
        if(b.x>=s.left-4&&b.x<=s.right+4&&old<=s.y+.1&&this.feet>=s.y) ground=Math.min(ground,s.y)
      }
    }
    if(this.feet<ground)return
    b.vy=0
    b.y=ground-half
    this.layer=ground
    this.grounded=true
    if(!was)this.landed=.15
  }
}
