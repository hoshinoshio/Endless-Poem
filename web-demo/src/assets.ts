declare global { interface Window { __epArt?:Record<string,string> } }
export const art:Record<string,HTMLImageElement>={}
const urls=new Map<string,string>()
export const roomsArt='hall post theater ticket garden paper west yard cabin'.split(' ')
const critical=[...roomsArt,'title','head','yueli','coach']
const parts='actors cabinet postbox door cart press rack projector desk lift clerk smith artist stop fast back'.split(' ')
function source(name:string){
  const filename=name+'.webp'
  const embedded=window.__epArt?.[filename]
  if(!embedded)return './images/'+filename
  if(urls.has(name))return urls.get(name)!
  // Decoded once. DOM images never duplicate the inline payload when changing menus.
  const bytes=Uint8Array.from(atob(embedded.slice(embedded.indexOf(',')+1)),c=>c.charCodeAt(0))
  const path=URL.createObjectURL(new Blob([bytes],{type:'image/webp'}))
  urls.set(name,path)
  return path
}
export const url=(name:string)=>art[name]?.src||source(name)
async function decode(name:string){
  const img=new Image()
  img.src=source(name)
  await img.decode()
  return img
}
export async function preload(){
  const alt=new URLSearchParams(location.search).has('lite')
  await Promise.all([...critical,...parts].map(async name=>{
    const hasAlt=critical.includes(name)
    const useAlt=alt&&hasAlt
    try{art[name]=await decode(name+(useAlt?'-alt':''))}
    catch(err){
      if(!hasAlt)throw err
      art[name]=await decode(name+(useAlt?'':'-alt'))
    }
    document.documentElement.style.setProperty('--im-'+name,`url("${art[name].src}")`)
  }))
}
