// Offline atlas slicing and delivery encoding. Keep all original reference images unchanged.
import sharp from 'sharp'
import { mkdirSync } from 'node:fs'
mkdirSync('public/images',{recursive:true})
const asset=name=>sharp('art/'+name+'.png')
async function emit(img,name,width,quality=92) {
  await img.resize({width,withoutEnlargement:true}).webp({quality,alphaQuality:100,effort:5}).toFile('public/images/'+name+'.webp')
}
const scenes='hall post theater ticket garden paper west yard cabin'.split(' ')
for(const name of scenes){
  await Promise.all([emit(asset(name),name,1660,91),emit(asset(name),name+'-alt',800,80)])
}
for(const [name,width] of [['yueli',990],['head',490],['title',1086],['coach',1120]]){
  await emit(asset(name),name,width,94)
  await emit(asset(name),name+'-alt',Math.round(width/2),85)
}
const grid=(left,top,right,bottom)=>({left,top,width:right-left,height:bottom-top})
const props=[
  ['cabinet',26,0,396,410],['postbox',426,5,815,409],['door',851,0,1222,409],
  ['cart',20,430,408,805],['press',428,412,826,812],['rack',840,422,1248,806],
  ['projector',22,812,390,1253],['desk',415,820,820,1253],['lift',848,810,1239,1253]]
for(const [name,l,t,r,b] of props){
  const sprite=await asset('props').extract(grid(l,t,r,b)).png().toBuffer()
  await emit(sharp(sprite).trim({threshold:24}),name,350,93)
}
for(const [name,l,r] of [['clerk',0,460],['smith',460,1023],['artist',1023,1536]]){
  await emit(asset('cast').extract(grid(l,0,r,1018)),name,510,94)
}
for(const [i,name] of ['stop','fast','back'].entries()) {
  const left=Math.floor(i*1774/3)
  await emit(asset('cards').extract(grid(left+6,0,left+580,887)),name,408,94)
}
console.log('已编码场景、角色、互动部件、卡面和备用图。')
