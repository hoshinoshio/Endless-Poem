import * as T from 'three'
import {art} from '../assets'
import type {Game} from '../sim/game'
import {Orrery} from './clock'
import {drawStage} from './stage'
import {grad,star} from './paint'

/** A pixel in the illustration plane is a world unit. The clock is in front of the
 * painted planes, not in HUD coordinates. Screen resize changes raster density only. */
export class World {
  el:HTMLElement
  renderer?:T.WebGLRenderer
  screen=document.createElement('canvas')
  stage=document.createElement('canvas')
  sky=document.createElement('canvas')
  camera=new T.OrthographicCamera(0,1280,720,0,.1,1300)
  scene=new T.Scene()
  clock?:Orrery
  plate?:T.CanvasTexture
  env?:T.Mesh<T.PlaneGeometry,T.MeshBasicMaterial>
  textures=new Map<string,T.Texture>()
  lost=false
  frames=0
  initialized=false
  get gpu(){return !!this.renderer&&!this.lost}
  constructor(root:HTMLElement){
    this.el=root
    for(const c of [this.screen,this.stage,this.sky]){
      c.width=1280;c.height=720
    }
    this.camera.position.set(0,0,705)
  }
  init(){
    if(this.initialized)return
    this.initialized=true
    const settings={alpha:false,antialias:true,powerPreference:'high-performance' as const}
    const ctx=new URLSearchParams(location.search).has('canvas')?null:this.screen.getContext('webgl2',settings) as WebGL2RenderingContext|null
    if(!ctx){this.fallback();return}
    try{
      const r=this.renderer=new T.WebGLRenderer({canvas:this.screen,context:ctx,...settings})
      r.outputColorSpace=T.SRGBColorSpace
      r.setClearColor(0xf2e1bd,1)
      this.env=new T.Mesh(new T.PlaneGeometry(1280,720),new T.MeshBasicMaterial())
      this.env.position.set(640,360,-50)
      this.scene.add(this.env)
      this.plate=new T.CanvasTexture(this.stage)
      this.plate.colorSpace=T.SRGBColorSpace
      this.plate.generateMipmaps=false
      this.plate.minFilter=T.LinearFilter
      const surface=new T.Mesh(new T.PlaneGeometry(1280,720),new T.MeshBasicMaterial({map:this.plate,transparent:true,depthWrite:false}))
      surface.renderOrder=-5
      surface.position.set(640,360,1)
      this.scene.add(surface)
      this.clock=new Orrery(this.scene)
      this.el.replaceChildren(this.screen)
      this.resize()
      this.screen.addEventListener('webglcontextlost',event=>{
        event.preventDefault();this.lost=true;this.fallback()
      })
      this.screen.addEventListener('webglcontextrestored',()=>{
        this.lost=false
        this.el.replaceChildren(this.screen);this.resize()
      })
      // Pre-warm physical materials so the first short cast has no shader compilation pause.
      this.clock.root.visible=true
      this.renderer.compileAsync(this.scene,this.camera).catch(()=>{})
      this.clock.root.visible=false
    }catch(error){
      console.warn('三维渲染不可用，已保留二维操作。',error)
      this.renderer=undefined
      this.fallback()
    }
  }
  private fallback(){
    this.el.replaceChildren(this.sky,this.stage)
  }
  resize(){
    if(this.gpu)this.renderer!.setSize(1280*Math.min(1.5,devicePixelRatio*innerWidth/1280),720*Math.min(1.5,devicePixelRatio*innerWidth/1280),false)
  }
  render(g:Game,dt:number){
    if(!['explore','arrival'].includes(g.page))return
    this.init()
    const phase=g.options.motion?g.now:0
    const arrival=g.page==='arrival'
    const shift=arrival?0:g.cam/Math.max(1,g.plan.width-1280)
    const ctx=this.stage.getContext('2d',{alpha:true})!
    drawStage(ctx,g,!this.gpu)
    this.air(ctx,phase,shift)
    this.frames++
    if(!this.gpu){
      this.sky.getContext('2d')!.drawImage(art[g.room],-124*shift,-26,1404,772)
      return
    }
    if(!this.textures.has(g.room)){
      const t=new T.Texture(art[g.room])
      t.colorSpace=T.SRGBColorSpace;t.needsUpdate=true
      this.textures.set(g.room,t)
    }
    const b=this.env!
    const img=this.textures.get(g.room)!
    if(b.material.map!==img){b.material.map=img;b.material.needsUpdate=true}
    const zoom=arrival?1:1.075
    b.position.x=640+1280*(zoom-1)*(.5-shift)
    b.scale.set(zoom,zoom,1)
    this.plate!.needsUpdate=true
    this.clock!.update(g,dt)
    this.renderer!.render(this.scene,this.camera)
  }
  air(a:CanvasRenderingContext2D,t:number,shift:number){
    a.save()
    a.globalAlpha=.54
    for(let i=0;i<4;i++){
      const x=230+i*328+Math.sin(t*.23)*22-shift*75
      a.beginPath();a.moveTo(x,0);a.lineTo(x+80,0);a.lineTo(x-76,530);a.lineTo(x-258,530);a.closePath()
      a.fillStyle=grad(a,x-165,0,x-165,530,['#fffdd957','#fff6ce19','#ffe9a900'])
      a.fill()
    }
    for(let i=0;i<60;i++){
      const x=(Math.sin(i*81.1)*626+648+37*Math.sin(i*1.7+t*.31)-shift*100+1280)%1280
      const y=(t*(4+(i*3%11))+45*i)%524
      a.globalAlpha=.53+.42*Math.sin(i+t*1.48)
      if(i%7===0)star(a,x,y,5,'#ffffea')
      else{a.fillStyle='#fffbd2';a.fillRect(x,y,2,2)}
    }
    a.restore()
  }
}
