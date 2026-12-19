// The artist's slots are uneven. A strip's scale is shared, its foot and hip anchors are not.
import sharp from 'sharp'
const cell=96, tall=128
const sprites=[]
async function pack(name, rectangles, k, row, offset=0){
  const {data,info}=await sharp('art/'+name+'.png').ensureAlpha().raw().toBuffer({resolveWithObject:true})
  for(const [i,[x0,y0,x1,y1,anchor]] of rectangles.entries()){
    let bottom=y0, top=y1, left=x1,right=x0
    function allowed(x,y){
      if(name!=='walk0'||![0,1,3,4].includes(i))return x>=x0&&x<x1
      // Legs in the two widest contact poses reach past the next figure's hair.
      const split=(i<3?370:1467)+(y>550?33:0)
      return [0,3].includes(i)?x<split&&x>=x0:x>=split&&x<x1
    }
    for(let y=y0;y<y1;y++)for(let x=x0;x<x1;x++){
      if(!allowed(x,y)||data[(y*info.width+x)*4+3]<110)continue
      bottom=Math.max(bottom,y+1);top=Math.min(top,y)
      left=Math.min(left,x);right=Math.max(right,x+1)
    }
    const width=right-left,height=bottom-top
    const rgba=Buffer.alloc(width*height*4)
    for(let y=top;y<bottom;y++)for(let x=left;x<right;x++){
      if(!allowed(x,y))continue
      const at=(y*info.width+x)*4
      if(data[at+3]<65)continue
      const idx=((y-top)*width+(x-left))*4
      rgba.writeUInt32LE(data.readUInt32LE(at),idx)
    }
    const w=Math.round(width*k),h=Math.round(height*k)
    const image=await sharp(rgba,{raw:{width,height,channels:4}}).resize(w,h,{fit:'fill',kernel:'mitchell'}).png().toBuffer()
    const start=Math.round(cell/2-(anchor-left)*k)
    const pos=Math.max(0,Math.min(cell-w,start))
    sprites.push({input:image,left:(offset+i)*cell+pos,top:(row+1)*tall-h})
  }
}
await pack('seed',[[0,0,430,887,235],[450,0,870,887,632],[870,0,1330,887,1081],[1330,0,1774,887,1560]],.156,0)
for(const [i,mid] of [[0,[208,563,914,1294,1654,2016]],[1,[177,550,923,1272,1642,2005]]]){
  const edges=i?[0,396,767,1086,1490,1851,2172]:[0,370,721,1076,1467,1809,2172]
  await pack('walk'+i,mid.map((x,j)=>[j===1||j===4?edges[j]-5:edges[j],0,edges[j+1]+(j===0||j===3?40:0),724,x]),.191,1+i)
}
await pack('jump',[[10,0,435,426,269],[450,0,835,426,652],[880,0,1300,426,1064],[1310,0,1774,435,1495],
 [0,429,440,887,260],[460,430,856,887,673],[890,430,1315,887,1100],[1320,440,1774,887,1489]],.294,3)
await pack('staff',[207,581,958,1312,218,551,959,1325].map((x,i)=>[i%4*384,Math.floor(i/4)*512,i%4*384+384,Math.floor(i/4)*512+512,x]),.245,4)
const sheet=await sharp({create:{width:cell*8,height:tall*5,channels:4,background:'#00000000'}}).composite(sprites).png().toBuffer()
await sharp(sheet).webp({lossless:true}).toFile('public/images/actors.webp')
await sharp(sheet).flatten({background:'#d4d9ce'}).toFile('check/poses.png')
