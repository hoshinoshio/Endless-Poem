import {launch} from './driver.mjs'
import {player} from './route.mjs'
const h=await launch()
try{
  const p=player(h,'open',true)
  await p.opening('reply',true)
  console.log('PASS',await h.state())
}catch(e){console.log(await h.state());await h.snap('failure',1);throw e}finally{await h.finish()}
