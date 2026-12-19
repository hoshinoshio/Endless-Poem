import './ui/style.css'
import './ui/surfaces.css'
import './ui/hud.css'
import {preload} from './assets'
import {App} from './ui/app'

async function start(){
  await preload()
  const app=new App()
  if(new URLSearchParams(location.search).has('qa')){
    // The harness drives real input and only observes the chapter through this bridge.
    Object.assign(window,{ep:app})
  }
}
start().catch(e=>{
  console.error(e)
  document.getElementById('loading')!.textContent='开馆时有一页未能载入。请重新打开完整的离线网页。'
})
