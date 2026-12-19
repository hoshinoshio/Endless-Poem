import assert from 'node:assert/strict'
import {appendFileSync,writeFileSync} from 'node:fs'
/** Real key and mouse input. Read positions for timing and never change chapter state. */
export function player(h,prefix='run',saveShots=false){
  const {page,key,click,state,snap,wait,until}=h
  const file='check/'+prefix+'.jsonl'
  writeFileSync(file,'')
  const begin=Date.now()
  const log=async(action,detail={})=>{
    const s=await state()
    appendFileSync(file,JSON.stringify({ms:Date.now()-begin,action,room:s.room,near:s.near,x:s.x,y:s.y,modal:s.modal,phase:s.phase,...detail})+'\n')
  }
  const see=async(name,delay=245)=>{if(saveShots)await snap(prefix+'-'+name,delay)}
  const press=async(code)=>{await key(code);await log(code)}
  const choose=async(name)=>{await click(name);await log(name)}
  const waitGoal=async(fn,arg,timeout=6000)=>page.waitForFunction(fn,arg,{timeout})
  const climb=async (y)=>{
    const s=await state()
    if(Math.abs(s.y-y)<8)return
    await press(y<450?'w':'s')
    await waitGoal(v=>ep.g.hero.grounded&&Math.abs(ep.g.hero.feet-v)<8,y,2200)
  }
  const walk=async(x,run=true)=>{
    const s=await state()
    if(Math.abs(s.x-x)<18)return
    const dir=s.x<x?'d':'a'
    if(run)await page.keyboard.down('Shift')
    await page.keyboard.down(dir)
    try{await waitGoal(([sign,target])=>sign*(ep.g.hero.x-target)>=-10,[s.x<x?1:-1,x],9700)}
    finally{await page.keyboard.up(dir);if(run)await page.keyboard.up('Shift')}
    await log('走到 '+x)
  }
  const station=async(id,offset=0)=>{
    const spot=await page.evaluate(k=>ep.g.stations.find(s=>s.id===k),id)
    if(!spot)throw new Error('没有可用站点 '+id)
    const s=await state()
    if(spot.y===544&&s.y<530)await climb(544)
    await walk(spot.x+offset)
    if(spot.y===384)await climb(384)
    await waitGoal(k=>ep.g.nearest?.id===k,id,1900)
  }
  const use=async(id,offset=0)=>{await station(id,offset);await press('e')}
  const go=async(room)=>{
    await use('to-'+room)
    assert.equal((await state()).room,room)
    console.log(prefix,'到达',room)
  }
  const take=async(id,offset=0)=>{
    await use(id,offset)
    assert.equal((await state()).modal,'record','取证 '+id)
    await press('e')
  }
  const point=async(id)=>{
    return await page.evaluate(id=>{
      const u=ep.g.all.find(t=>t.id===id)
      const r=document.getElementById('stage').getBoundingClientRect()
      if(!u)throw Error('找不到施法目标 '+id)
      return [(u.x-ep.g.cam)*ep.scale+r.left,u.y*ep.scale+r.top]
    },id)
  }
  async function target(id){
    const [x,y]=await point(id)
    await page.mouse.move(x,y)
  }
  const cast=async(card,id,{full=false,cancel='',photo='',time=0,two=false,waitCool=true}={})=>{
    if(waitCool)await waitGoal(([c,m])=>!ep.g.hand.blocked(c)&&ep.g.hand.mana>=m,[card,full?.9999:.25],14500)
    const hand=page.locator('[data-card="'+card+'"]')
    const box=await hand.boundingBox()
    if(!box)throw Error('手牌不可用 '+card)
    const x=box.x+box.width*.5,y=box.y+box.height*.44
    await page.mouse.move(x,y)
    await page.mouse.down()
    if(two)await page.mouse.up()
    await target(id)
    if(two)await page.mouse.down()
    if(full)await until(()=>ep.g.aiming?.p>=.999,4000)
    else if(time)await wait(time)
    if(photo){await snap(prefix+'-'+photo,full?60:85)}
    await target(id)
    const preview=await page.evaluate(()=>{
      const c=ep.g.aiming
      if(!c)return null
      return {p:c.p,hits:c.targets.map(t=>t.u.id),miss:c.misses.map(t=>t.u.id),radius:c.radius,deltaX:ep.world.clock?.root.position.x-(ep.g.hero.x-ep.g.cam)}
    })
    if(cancel==='esc')await key('Escape')
    if(cancel==='right'){await page.mouse.down({button:'right'});await page.mouse.up({button:'right'})}
    await page.mouse.up()
    await log('施法 '+card+' → '+id,{preview,cancel})
    assert(preview,'施法未开始 '+id)
    return preview
  }
  async function opening(route='reply',verify=false){
    await h.openHall(verify)
    await log('进馆')
    await use('clerk',-69)
    await choose('receive')
    await see('meal')
    await press('e')
    if(route!=='reply'){
      await use('slot',-52)
      await take('slot',-52)
      await use('pedal',-38)
    }
    if(route!=='machine')await take('bill',-57)
    await use('press',-49)
    if(verify){
      await press('e')
      assert.equal(await page.evaluate(()=>ep.g.devices.press),-1)
      await press('e')
    }
    await until(()=>ep.g.devices.press>=1)
    await press('e')
    await see('unlock')
    assert.deepEqual((await state()).cards,['stop'])
    await press('e')
    await go('post')
    await station('reset')
    await wait(260)
    await see('post-ready')
    if(verify){
      const a=await cast('stop','grid',{cancel:'esc'})
      assert.deepEqual(a.hits,['grid'])
      assert.equal((await state()).mana,1)
      const b=await cast('stop','grid',{full:true,photo:'brass'})
      console.log('满蓄',b)
      assert.deepEqual(b.hits,['grid','wheel'])
      assert(Math.abs(b.deltaX+139)<.01)
      await until(()=>ep.g.devices.grid==='miss')
      await press('e')
      await see('reset')
    }
    const l=await cast('stop','grid')
    console.log('轻放',l)
    assert.equal(l.p,.25)
    assert.deepEqual(l.hits,['grid'])
    await until(()=>ep.g.panel==='tube')
    await choose('book')
    await choose('select:meal')
    await choose('file:who')
    await see('first-file')
    await press('j')
    if(route!=='machine'){
      await use('mail',-57);await choose('reply:view');await press('e')
      await use('mail',-57);await choose('reply:voice');await press('e')
    }
    await go('theater')
  }
  return {see,log,press,choose,climb,walk,station,use,go,take,target,cast,opening,waitGoal}
}
