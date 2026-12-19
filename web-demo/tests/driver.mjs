import { chromium } from 'playwright-core'
import { pathToFileURL } from 'node:url'
import { mkdirSync, existsSync } from 'node:fs'
import assert from 'node:assert/strict'
const path='release/未尽之诗·第九阅览室.html'
export const entry=pathToFileURL(path).href+'?qa'
export async function launch({width=1280,height=720,headed=false,params='',slowMo=0}={}) {
  mkdirSync('check',{recursive:true})
  const installed=['C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe','C:/Program Files/Google/Chrome/Application/chrome.exe'].find(x=>existsSync(x))
  const browser=await chromium.launch({executablePath:process.env.EP_BROWSER||installed,headless:!headed,slowMo,
    args:['--disable-background-timer-throttling','--disable-renderer-backgrounding','--disable-backgrounding-occluded-windows','--disable-features=msEdgeSidebarV2,msUndersideButton','--no-first-run','--disable-sync','--disable-component-update','--autoplay-policy=no-user-gesture-required','--enable-webgl','--window-size='+width+','+(height+94)]})
  const context=await browser.newContext({viewport:{width,height},offline:true,locale:'zh-CN'})
  const page=await context.newPage()
  const errors=[],warnings=[],network=[]
  page.setDefaultTimeout(7200)
  page.on('console',msg=>{
    if(msg.type()==='error'){errors.push(msg.text());console.log('console-error',msg.text().slice(0,400))}
    if(msg.type()==='warning'){warnings.push(msg.text());if(warnings.length<4)console.log('warning',msg.text().slice(0,400))}
  })
  page.on('pageerror',err=>{errors.push(err.message);console.log('page-error',err.message.slice(0,400))})
  page.on('request',request=>{if(/^https?:/.test(request.url()))network.push(request.url())})
  const ready=async()=>{await page.waitForFunction(()=>window.ep?.g.page==='title',null,{timeout:20000});await page.waitForTimeout(90)}
  await page.goto(entry+params)
  await ready()
  const wait=ms=>page.waitForTimeout(ms)
  const state=()=>page.evaluate(()=>{
    const {g,world}=window.ep
    return {screen:g.page,modal:g.panel,name:g.param,room:g.room,x:Math.round(g.hero.x),y:Math.round(g.hero.feet),near:g.nearest?.id,goal:g.objective[1],
      gpu:world.gpu,phase:g.battle.phase,mana:g.hand.mana,grid:g.devices.grid,t:g.now,card:g.held?.card,clues:g.p.records,cards:g.p.cards,read:g.p.filed,flags:g.p.flags,original:g.p.original,landed:g.p.landed,hp:g.hp}
  })
  const click=async name=>{await page.locator('[data-act="'+name+'"]:visible').last().click({timeout:4000})}
  const key=code=>page.keyboard.press(code)
  const snap=async(name,delay=210)=>{await wait(delay);await page.screenshot({path:'check/'+name+'.png',timeout:10000})}
  async function reload(){await page.reload();await ready();await click('continue')}
  const until=(expr,timeout=5000)=>page.waitForFunction(expr,null,{timeout})
  async function openHall(defer=false){
    await click('new')
    if((await state()).modal==='new')await click('create')
    if(defer)await click('buoy:0:0')
    await click('buoy:0:1');await click('buoy:1:2')
    await click('channel');await click('contract')
    if(defer){
      await click('ask:ship')
      await click('ask:passengers')
      for(let i=0;i<4;i++){await click('defer');await click('channel');await click('contract')}
    }
    await click('sign')
    await until(()=>window.ep.world.frames>1||window.ep.g.panel==='arrival-intro')
    await click('close')
    assert.equal((await state()).room,'hall')
  }
  const finish=async()=>{
    await browser.close()
    assert.deepEqual(errors,[])
    assert.deepEqual(network,[])
  }
  return {page,browser,context,key,click,snap,wait,state,until,ready,reload,finish,openHall,errors,warnings,network}
}
