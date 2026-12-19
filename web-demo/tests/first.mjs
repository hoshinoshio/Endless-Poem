import {launch} from './driver.mjs'
const h=await launch({headed:process.argv.includes('--headed')})
const {page,snap,state,click}=h
try{
 await snap('title',1200)
 await click('new');await snap('cabin',480)
 await click('buoy:0:1');await click('buoy:1:2')
 await click('channel');await click('contract');await snap('contract',460)
 await click('sign');await snap('intro',1250)
 console.log(await state())
 await click('close')
 await snap('hall',540)
 console.log(await page.evaluate(()=>{
    const gl=ep.world.renderer?.getContext()
    return {renderer:gl?.getParameter(gl.getExtension('WEBGL_debug_renderer_info')?.UNMASKED_RENDERER_WEBGL||gl.RENDERER),frames:ep.world.frames}
 }))
 await page.keyboard.down('d')
 await h.wait(700)
 await page.keyboard.up('d')
 await h.key('e');await snap('clerk',400)
 console.log(await state())
}finally{await h.finish()}
