import type {Unit} from '../sim/time'
import {unit} from '../sim/time'
export const floor=544, upper=384, half=61
export const names = {hall:'借阅大厅',post:'传信间',theater:'声画廊',ticket:'分签台',paper:'修纸室',garden:'标本庭',west:'西库检修层',yard:'牵引庭'} as const
export type Room = keyof typeof names
export const rooms = Object.keys(names) as Room[]
export type Station = {id:string,x:number,y:number,label:string,art:string,to?:Room}
export type Platform = {left:number,right:number,y:number}
type Plan = {width:number,deck:Platform[],stations:Station[], targets:()=>Unit[]}
const item=(id:string, x:number,label:string,art:string,y=floor):Station=>({id,x,y,label,art})
const door=(to:Room,x:number,y=floor):Station=>({id:'to-'+to,x,y,label:names[to],art:'door',to})
const deck=(left:number,right:number):Platform=>({left,right,y:upper})
const rig=(id:string,name:string,x:number,y:number,w=88,h=w)=>unit(id,name,id,x,y,w,h)
const carrier=(id:string,x:number)=>unit(id,'运架机','carrier',x,floor-42,110,84)
export const plans:Record<Room,Plan>={
  hall:{width:1990,deck:[deck(960,1450)],stations:[
    item('lift',212,'回访梯','lift'), item('clerk',471,'接待员 · 小满','clerk'),
    item('slot',738,'九号泊位','berth'), item('pedal',919,'试踩踏板','pedal'),
    item('bill',1110,'翻阅借阅柜','cabinet'), item('clip',1250,'留言夹','clip',upper),
    item('press',1470,'压卡机','press'), item('mail',1640,'信口','mail'),door('post',1830)
  ],targets:()=>[unit('clerk','小满','person',471,485,57,118),rig('press','压卡机',1470,463,96,128),carrier('cart',1320)]},
  post:{width:1510,deck:[],stations:[
    door('hall',217),item('reset',530,'黄铜脚印 · 复位柄','foot'),
    item('mail',1080,'传信口','mail'),door('theater',1340)
  ],targets:()=>[rig('grid','分信栅',750,411,68,112),rig('wheel','送信轮',894,411,88)]},
  theater:{width:1810,deck:[deck(1310,1745)],stations:[
    door('post',211),item('sound',440,'音效盒','sound'),
    item('sync',667,'放映画卷','foot'), item('ending',1060,'片尾取景框','film'),
    item('curtain',1300,'升幕轮','foot'),door('ticket',1630,upper)
  ],targets:()=>[rig('reel','画卷',670,370,96),rig('horn','声筒',815,370,90),
    rig('film','片尾胶片',1060,448,80,52),rig('hoist','升幕轮',1300,422,98)]},
  ticket:{width:1910,deck:[deck(955,1825)],stations:[
    door('theater',210), item('map',416,'查看分道图','map'),
    item('seats',585,'乘员抽屉','cabinet'),item('punch',820,'练习签 · 读孔器','punch'),
    item('awning',1110,'收篷机','awning',upper),item('lift',1440,'回访梯','lift'),
    door('paper',1740),door('garden',1740,upper)
  ],targets:()=>[rig('feed','送料轮',937,459,82),carrier('patrol',1230)]},
  paper:{width:2110,deck:[deck(210,580),deck(1510,2020)],stations:[
    door('ticket',221),door('garden',325,upper), item('smith',460,'修纸师 · 乌桐','smith'),
    item('spool',720,'练习卷轮','foot'),item('proof',1020,'读孔压样','proof'),
    item('peel',1270,'九室晾架','rack'),item('order',1520,'检修侧柜','cabinet'),
    item('bridge',1730,'检修梯翻板','foot'),door('west',1930,upper)
  ],targets:()=>[unit('smith','乌桐','person',460,480,60,128),
    rig('spindle','卷轮',720,398,98),rig('roller','夹纸辊',1230,435,78),
    rig('fan','风轮',1380,437,82),rig('flap','翻板',1730,332,116,48)]},
  garden:{width:1520,deck:[deck(850,1450)],stations:[
    door('ticket',210),item('window',555,'花窗 · 三张藏卡','window'),
    item('mail',790,'传信口','mail'),door('paper',1120),item('bridge',1070,'检修梯翻板','foot',upper),
    door('west',1350,upper)
  ],targets:()=>[rig('flap','翻板',1070,300,116,48)]},
  west:{width:2100,deck:[deck(845,2020)],stations:[
    item('return',220,'返回检修梯','lift'),item('stripe',490,'三槽压纸','slots'),
    item('rub',762,'防溜钳剖面','clamp'),item('rise',1000,'检修升降台','lift'),
    item('look',1540,'举着白纸的乘客','glass',upper),door('yard',1920,upper)
  ],targets:()=>[rig('brush','刷子',490,446,94,48),carrier('freight1',1180),carrier('freight2',1540)]},
  yard:{width:1400,deck:[deck(420,1250)],stations:[
    door('west',207), item('lift',380,'回访梯','lift'), item('train',578,'空架练习','lever'),
    item('control',825,'调车机控制台','desk'), item('mail',1100,'车内传信','mail')
  ],targets:()=>[unit('old','旧路签','old',980,457,50,68,true),rig('ring','拖环',712,342,65,74)]}
}
export function arena(phase:number){
  if(phase===1) return [rig('arm0','左夹臂',585,401,108,96),rig('arm1','右夹臂',973,401,108,96)]
  if(phase===2) return [rig('winch','卷扬轮',630,420,116)]
  return [0,1,2].map(i=>unit('pin'+i,['左夹','中夹','右夹'][i],'pin',542+i*178,328,56,62))
}
export const chapters:Record<Room,string>={hall:'六份午饭',post:'没有站名的回信',theater:'慢半拍',ticket:'直行的纸签',paper:'藏在背面',garden:'窗外的枝梢',west:'隔窗相望',yard:'归途'}
export const stationOf=(room:Room,id:string)=>plans[room].stations.find(s=>s.id===id)
