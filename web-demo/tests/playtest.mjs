import {launch} from './driver.mjs'
import {player} from './route.mjs'
import assert from 'node:assert/strict'
import {writeFileSync} from 'node:fs'

const route=process.argv[2]||'reply', reply=route!=='machine', machine=route!=='reply', extra=reply&&machine
const pictures=process.argv.includes('--shots')
const h=await launch({headed:process.argv.includes('--headed'),params:process.argv.includes('--lite')?'&lite':''})
const {page,wait,state,until,snap}=h
const p=player(h,route,pictures)
const {see,log,station,walk,use,take,go,cast,press,choose,waitGoal}=p
async function firstFour(){
  await p.opening(route)
  await use('sync',-55)
  await see('theater')
  await cast('stop','reel')
  await until(()=>ep.g.panel==='unlocked')
  await press('e')
  if(machine)await take('sync',-56)
  if(extra)await take('sound',-47)
  await station('curtain',-70);await wait(270)
  await cast('fast','hoist')
  await go('ticket')
  if(machine){await take('map',-44);await take('seats',-39)}
  await use('punch',-56);await press('e')
  await see('ticket')
  await cast('fast','feed')
  await until(()=>ep.g.has('curve'))
  await cast('fast','feed')
  await until(()=>ep.g.has('straight'))
  if(extra)await take('awning',-35)
  if(reply){
    await go('garden')
    await use('window',-53);await choose('sample:1')
    await choose('rotate');await choose('rotate');await see('garden')
    await choose('take-card')
    assert((await state()).clues.includes('orange'))
    await press('e');await go('paper')
  }else await go('paper')
}
async function investigation(){
  await use('spool',-56)
  await until(()=>ep.g.has('seenTail'))
  await press('e');await press('e');await press('e')
  await until(()=>ep.g.devices.spool>1.19)
  await cast('back','spindle',{time:260})
  assert((await state()).flags.includes('trained'))
  if(reply){
    await use('proof',-62);await choose('print');await choose('print')
    await see('proof');await choose('print');await press('e')
  }
  if(machine){
    await station('peel',-59);await wait(340)
    await cast('stop','roller',{time:490})
    await press('e')
    await until(()=>ep.g.devices.clip===2)
    await cast('fast','fan')
    await press('e');await choose('along');await press('e')
    assert((await state()).clues.includes('split'))
  }
  await take('order',-43)
  if(machine){
    await use('smith',-71);await choose('signoff:smith');await choose('close')
    assert((await state()).flags.includes('permit'))
  }
  await use('bridge',-57)
  await until(()=>ep.g.devices.bridge>1)
  await cast('back','flap',{time:260})
  await see('bridge')
  assert((await state()).flags.includes('bridge'))
  await go('west')
  if(machine){
    await station('stripe',-71);await wait(230);await cast('stop','brush')
    await press('e')
    assert((await state()).clues.includes('stripe'))
    await press('e')
  }
  await take('rub',-48)
  await station('rise')
  await press('w')
  await until(()=>ep.g.hero.high)
  await station('look',-78);await see('west')
  await press('e');await see('windows');await choose('close')
  await go('yard')
}
async function fileAll(){
  await press('j')
  const proofs=reply?{what:['bill'],who:['voice'],why:['prints'],where:['view','orange'],end:['rub','order']}:
    {what:['cue','blank'],who:['seats'],why:['split','map'],where:['stripe'],end:['rub','order']}
  if(extra)Object.assign(proofs,{seat:['view','seats'],wet:['awning','split'],sound:['rain']})
  for(const [q,ids] of Object.entries(proofs))for(const id of ids){
    await choose('select:'+id)
    await choose('file:'+q)
    assert((await state()).read[q].includes(id))
  }
  await see('book',570)
  await press('j')
  if(reply){
    await use('lift');await choose('go:hall')
    await use('clerk',-65);await choose('signoff:clerk')
    await choose('close')
    assert((await state()).flags.includes('receipt'))
    await use('lift');await choose('go:yard')
  }
  await use('mail',-60);await choose('inside');await press('e')
  assert((await state()).flags.includes('inside'))
}
async function battle(){
  await use('control',-62)
  await choose('battle')
  assert.equal((await state()).phase,1)
  for(let i=0;i<2;i++){
    const id='arm'+i
    if(i===0){await walk(320);await see('arms')}
    await waitGoal(k=>ep.g.hand.cooldown.stop<=0&&ep.g.hand.mana>=0.9999&&ep.g.get(k).t%3.2<1.4,id,16000)
    await cast('stop',id,{full:true})
    await station(i?'b':'a',-78)
    await press('e')
  }
  assert.equal((await state()).phase,2)
  await cast('fast','winch',{full:true,photo:pictures?'fast':''})
  await until(()=>ep.g.battle.phase===3,10000)
  await press('e')
  await until(()=>ep.g.battle.pins>.26)
  await cast('back','pin1',{full:true,photo:pictures?'back':''})
  await until(()=>ep.g.has('won'))
  await press('e')
  assert.equal((await state()).phase,0)
  await log('停机')
}
async function returnHome(){
  await use('control')
  assert.equal((await state()).modal,'dispatch')
  await choose('set-berth:1');await choose('set-end:head');await choose('set-platform:9');await choose('trial')
  assert.match(await page.locator('.control p').innerText(),/1 号货位/)
  await choose('set-berth:2');await choose('trial')
  assert.match(await page.locator('.control p').innerText(),/前轮/)
  await choose('set-end:tail');await choose('trial')
  await see('dispatch');await choose('prepare')
  await press('e')
  if(!extra){await until(()=>ep.g.rescue.stage==='ready');await press('e')}
  await until(()=>ep.g.rescue.attempt>1.18)
  await cast('back','ring',{time:190})
  await until(()=>ep.g.rescue.stage==='hooked')
  await press('e')
  await choose('unlock')
  assert.equal(await page.evaluate(()=>ep.g.rescue.stage),'hooked')
  await choose('tighten');await press('e');await choose('unlock');await press('e')
  await choose('send')
  await until(()=>ep.g.page==='arrival')
  if(route==='machine'){
    await h.reload()
    assert.equal((await state()).screen,'arrival')
    await choose('skip')
  }else{
    await until(()=>ep.g.rescue.count===3,9500)
    await see('arrival')
    await until(()=>ep.g.page==='farewell',6500)
  }
  await see('farewell',1950)
  assert.equal((await state()).landed,6)
  assert.equal((await state()).flags.includes('encore'),extra)
  await choose('handoff')
  if(route==='machine')await h.reload()
  await choose('chart')
  assert((await state()).flags.includes('route'))
  await see('chart')
  await choose('later');await choose('ending')
  await h.reload()
  assert.equal((await state()).screen,'handoff')
  const source=reply?'painting':'ticket'
  await choose('original:'+source);await choose('lock:'+source);await choose('lock-confirm:'+source)
  await choose('ending')
  await h.reload()
  await see('ending')
  const end=await state()
  assert(end.flags.includes('route')&&end.flags.includes('won'))
  assert.equal(end.original,source)
  assert.equal(end.screen,'ending')
  assert.equal(end.landed,6)
  writeFileSync('check/'+route+'-pass.json',JSON.stringify({state:end,offlineRequests:h.network,errors:h.errors},null,2))
  console.log('PASS',route,JSON.stringify(end))
}
try {
  await firstFour()
  await investigation()
  if(reply)await fileAll()
  await battle()
  if(!reply){
    await use('control');assert.equal((await state()).modal,'check')
    await choose('close');await use('lift');await choose('go:ticket')
    await use('lift');await choose('go:yard')
    assert((await state()).flags.includes('won'))
    await fileAll()
  }
  await returnHome()
}catch(e){
  console.error('失败时',await state(),await page.evaluate(()=>document.getElementById('toast')?.textContent))
  await snap(route+'-failure',1)
  throw e
}finally{await h.finish()}
