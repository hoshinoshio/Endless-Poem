import { type Room,type Station } from '../data/rooms'
import { powers } from './time'
import { solvedCount, missing, mark, canSign } from './progress'
import type {Game} from './game'

export function entrance(g:Game,to:Room){
  if(g.p.visited.includes(to))return ''
  if(to==='post'&&!g.p.cards.includes('stop'))return '先在大厅压卡机学会静止。'
  if(to==='theater'&&!g.has('sentTube'))return '等空筒通过，信管才会打开。'
  if(to==='theater'&&!Object.values(g.p.filed).some(a=>a.length))return '按 J 翻开书，先夹入一份记录。'
  if(to==='ticket'&&!g.has('curtain'))return '先让双轮合拍，再加速升幕轮。'
  if(['paper','garden'].includes(to)&&!g.has('straight'))return '试走模型道岔，比较转向孔透光和遮住时的去向。'
  if(to==='west'&&!g.has('bridge'))return g.has('trained')?'先倒转检修梯翻板，扣牢卡口。':'请先去修纸室完成倒转练习。'
  return ''
}
const cardHint=(g:Game)=>g.say('先取《六份餐单》，再到压卡机练习。')
export function interact(g:Game,s:Station){
  const id=s.id, d=g.devices
  if(s.to){
    const reason=entrance(g,s.to)
    if(reason){g.say(reason);return}
    g.travel(s.to,s.to==='west'?'return':'')
    return
  }
  if(id.startsWith('detach-')){
    const k=id.slice(7)
    g.commit('摘下传动扣',p=>mark(p,'off-'+k),()=>{g.get(k).locked=true;g.sound('stamp');g.say('传动扣已摘下，机背可以落脚。')})
    return
  }
  switch(id){
    case 'clerk':
    case 'smith':g.open('talk',id);break
    case 'clip':g.open('apology');break
    case 'slot':
      if(g.has('uncovered'))g.take('blank')
      else g.commit('挪开验票车',p=>mark(p,'uncovered'),()=>{g.sound('wheel');g.say('压纸还在槽里。再按 E 抽出。')})
      break
    case 'pedal':d.pedal=2.4;g.sound('double');g.say('踏板压到底。样纸上留下了两道平行的印子。');break
    case 'press':if(g.own('meal'))d.pressCard();else cardHint(g);break
    case 'reset':d.resetPost();break
    case 'mail':if(g.has('sentTube'))g.open('mail');else g.say('分信栅还没有让空筒通过。');break
    case 'sync':
      if(g.p.cards.includes('fast'))g.take('cue')
      else {d.resetHand();d.startReel();g.say('画卷快了半秒。在左轮轻放静止，留住这一帧。')}
      break
    case 'sound':if(g.p.cards.includes('fast')){g.sound('rain');g.take('rain')}else g.say('拍板声盖过了雨声。先让两轮合拍。');break
    case 'ending':if(g.own('film'))g.open('record','film');else d.startFilm();break
    case 'curtain':g.say(g.has('curtain')?'沿右侧台阶按 W 上楼。':'将加速放在升幕轮，幕布后有台阶。');break
    case 'punch':d.feed();break
    case 'spool':d.startSpool();break
    case 'proof':if(g.own('prints'))g.open('record','prints');else g.open('proof');break
    case 'peel':peel(g);break
    case 'window':g.open('window');break
    case 'bridge':d.startBridge();break
    case 'return':g.travel(g.has('via-garden')?'garden':'paper','to-west');break
    case 'stripe':
      if(g.own('stripe')||g.get('brush').stop>0)g.take('stripe')
      else g.say('刷子在槽口扫过。定住刷子，再按 E 抽出压条。')
      break
    case 'rise':g.hero.change(1,g.decks);g.sound('door');break
    case 'look':g.open('look');break
    case 'lift':g.open('lift');break
    case 'train':g.open('practice');break
    case 'control':
      if(g.has('sent'))g.open('complete')
      else if(!g.has('won'))g.open('fight')
      else g.open(missing(g.p).length?'check':'dispatch')
      break
    default:g.take(id)
  }
}
function peel(g:Game){
  if(g.own('split')){g.open('record','split');return}
  const d=g.devices
  if(d.clip===3){g.open('peel');return}
  if(d.clip===2){g.say('边角已经松开。给右边的风轮加速。');return}
  if(d.clip===1){g.say('等蒸汽把签尾润开。');return}
  if(g.get('roller').stop<=0){g.say('先定住晾架上的夹纸辊，再按 E 翻纸。');return}
  d.clip=1;g.sound('post');g.say('潮纸翻到了蒸汽托盘上。')
}

function hall(g:Game){
  if(!g.own('meal'))return ['clerk','问问提着午饭篮的接待员']
  if(!g.p.cards.includes('stop'))return ['press',g.devices.press>=1?'压头到底了，按 E 扣住手闸':g.devices.press>=0?'看压头落下，等双线亮起':'查一查空泊位，去右侧压卡机练习']
  if(g.has('won')&&canSign(g.p,'clerk')&&!g.has('receipt'))return ['clerk','请小满查验记录，签发接车联']
  if(g.has('lift'))return ['lift','乘回访梯前往分签台或牵引庭']
  return ['to-post','沿亮边前往传信间']
}
function post(g:Game){
  if(!g.has('sentTube'))return ['reset',g.devices.grid==='miss'?'到脚印处按 E 复位':'把静止拖至分信栅，轻放让空筒通过']
  if(!Object.keys(g.p.filed).length)return ['mail','按 J 翻书，把一份记录夹到疑问旁']
  return ['to-theater','可以先给弥夏回信，或前往声画廊']
}
function theater(g:Game){
  if(!g.p.cards.includes('fast'))return ['sync','轻放静止，等声音追上左侧画卷']
  if(!g.has('curtain'))return ['curtain','给右侧升幕轮加速，露出台阶']
  return ['to-ticket','按 W 登上右侧的台阶，通往分签台']
}
function ticket(g:Game){
  if(!g.has('straight'))return ['punch',g.devices.punch<2?'到读孔器前按 E 压号、打孔':g.devices.blocked?'弧孔已遮住，再加速送料轮':'给送料轮加速，观察道岔的方向']
  if(g.has('lift')&&solvedCount(g.p)===5)return ['lift','乘回访梯返回牵引庭']
  return ['to-paper','右端上层去标本庭，下层去修纸室']
}
function paper(g:Game){
  if(!g.p.cards.includes('back'))return ['spool',g.has('seenTail')?'按 E 取卷轮上的倒转牌':'到卷轮送入一张练习签']
  if(!g.has('trained'))return ['spool',g.devices.spool>=0?'签尾脱夹后，把卷轮倒转回铜线':'按 E 再送一张，准备倒转']
  if(!g.own('split')&&!g.own('prints'))return ['proof','对照两次试印，或在晾架揭开原签']
  if(!g.has('bridge'))return ['bridge','拉动下层手柄，翻板落下后立即倒转']
  return ['to-west','从右侧上层检修梯进入西库']
}
function garden(g:Game){
  if(!g.own('orange'))return ['window','对照花窗，辨认枝梢转折']
  if(!g.has('trained'))return ['to-paper','沿下层侧梯去修纸室学习倒转']
  if(!g.has('bridge'))return ['bridge','到上层拉柄，倒转并扣牢翻板']
  return ['to-west','沿上层检修梯进入西库']
}
function yard(g:Game){
  if(g.fighting)return ['',g.battle.prompt]
  if(g.rescue.busy)return ['rope',g.rescue.prompt]
  if(!g.has('won'))return ['control','去控制台解除自动排架']
  if(!g.has('inside'))return ['mail','向弥夏索取六人就座回条']
  return ['control',missing(g.p).length?'在调度台核对缺项，回访可保留胜场':'在调度台安排回程']
}
export function status(g:Game) {
  if(g.revisit&&!g.fighting)return ['','重访馆区　·　原件与返航记录已留存']
  switch(g.room){
    case 'hall':return hall(g)
    case 'post':return post(g)
    case 'theater':return theater(g)
    case 'ticket':return ticket(g)
    case 'paper':return paper(g)
    case 'garden':return garden(g)
    case 'west':return ['to-yard','查低层压纸槽，或走上层去牵引庭']
    case 'yard':return yard(g)
  }
}
export function labelFor(g:Game,s:Station){
  if(s.to)return (s.x<400?'← ':'')+s.label+(s.x>1000?' →':'')
  if(s.id==='slot')return g.has('uncovered')?'抽出空泊位压纸':'挪开验票车'
  if(s.id==='press'&&g.devices.press>=0)return '扣住手闸'
  if(s.id==='spool'&&!g.p.cards.includes('back')&&g.has('seenTail'))return '取下'+powers.back.title
  if(s.id==='sync'&&g.p.cards.includes('fast'))return '读取谢幕刻痕'
  if(s.id==='control'&&g.has('won'))return '回程调度'
  if(s.id==='mail'&&g.room==='yard')return '确认车内就座'
  return s.label
}
