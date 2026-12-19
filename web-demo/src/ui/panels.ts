import type {App} from './app'
import type {Game} from '../sim/game'
import {canSign,has,missing,solvedCount,type Slot} from '../sim/progress'
import {records,people,type Person,questions} from '../data/records'
import {powers,type Card} from '../sim/time'
import {names} from '../data/rooms'
import {act,primary,actions,esc,cardFace,panel,talk,stamp,portrait} from './kit'
import {book} from './book'
import {saveCaption} from './pages'
import {ticketArt,branchArt,specimen} from './sketch'

const range=(key:string,title:string,value:number,min:number,max:number,step=1)=>`<label class="setting"><span>${title}</span><input type="range" min="${min}" max="${max}" step="${step}" data-opt="${key}" value="${Math.round(value*100)}"><output>${Math.round(value*100)}%</output></label>`
const toggle=(key:string,title:string,value:boolean)=>`<label class="setting"><span>${title}</span><input type="checkbox" data-opt="${key}" ${value?'checked':''}><i></i></label>`
function settings(g:Game){
  const o=g.options
  return panel('游戏设置',[
    range('volume','总音量',o.volume,0,100),range('music','背景音乐',o.music,0,100),
    range('scale','界面缩放',o.scale,80,140,5),range('slow','拖牌时世界速度',o.slow,2,30),
    toggle('two','点选施法 · 选牌后再点目标',o.two),
    toggle('flash','施法闪光与受击闪烁',o.flash),toggle('motion','环境动效与转场',o.motion),
    toggle('hints','指引下一处地点',o.hints),
    actions(act('reset-options','恢复默认'),primary('close','完成','check'))
  ].join(''),'航行偏好','options')
}
function helpPage(){
  const hints=[
    ['A　D / ←　→','沿亮边行走。按住 Shift 奔跑，空格跳跃。'],
    ['W　S / ↑　↓','靠近亮边平台选择上、下层。落稳后才能交互。'],
    ['E','与最近的标记交谈、取物或操作。也可点击地面走过去，再点互动提示。'],
    ['拖动手牌','左键拖向目标，松开施放。轻放投入 25%，蓄力会扩大范围。右键取消。'],
    ['1　2　3','选牌，再点目标。按住目标蓄力。设置中也能开启全程点选。'],
    ['J / Tab','打开魔法书。记录可拖放或点选，按 M 直接查看馆图。'],
    ['Esc','先取消施法，再逐层返回。探索中打开暂停菜单。']
  ]
  return panel('操作指南',`<div class="instructions">${hints.map(([key,v])=>'<div><b>'+key+'</b><span>'+v+'</span></div>').join('')}</div>
    <p>每隔五秒记录一次安全落脚点。关键决定立即保存到当前浏览器，航行记录中可另存副本。</p>
    ${actions(primary('close','返回'))}`,'第一章　/　键盘与鼠标','wide')
}
function saves(slots:Slot[]){
  const section=slots.map((slot,i)=>{
    const p=slot.data
    if(!p)return `<article><b>${slot.legacy==='damaged'?'记录校验未通过':slot.legacy==='older'?'同章早期记录':'其他章节或布局'}</b><p>原记录保持不变。${slot.legacy==='older'?'可以备份后迁移至新位置。':'可以另建旅程。'}</p>${slot.legacy==='older'?act('migrate:'+i,'查看迁移说明'):''}</article>`
    return `<article><div class="row"><b>${saveCaption(slot)} ${slot.recover?'· 上次有效记录':''}</b><small>${new Date(p.stamp).toLocaleString('zh-CN',{hour12:false})}</small></div><p>时间牌 ${p.cards.length}/3　证实 ${solvedCount(p)}/5　到站 ${p.landed}/6　${p.original?(p.original==='ticket'?'回程签':'窗景速写')+'原件':''}</p>
      ${actions(act('export:'+i,'另存副本','link','save'),has(p,'route')?act('read:'+i,'通关书页'):'',primary('load:'+i,'继续','play'))}</article>`
  }).join('')
  return panel('航行记录',`<div class="saveList">${section||'<p>星图还没有留下笔迹。</p>'}</div>${actions(act('import','导入副本'),act('new','新旅程','primary','star'))}<input type="file" id="loadFile" accept=".json" hidden>`,'独立旅程　/　本机保存','wide')
}
function dialogue(g:Game,id:Person){
  const p=people[id],r=g.p.npc[id],clerk=id==='clerk'
  const signed=g.has(clerk?'receipt':'permit')
  if(r.refused)return talk(p.name,p.role,'她把手里的东西收了起来。大厅上层的留言夹还开着。'.replace('她',clerk?'她':'他'),actions(primary('close','先离开')),id)
  if(clerk&&!g.own('meal'))return talk('小满','接待员','「九号泊位就在右边。你看，踏板还翘着呢。」<br>她换了只手提篮子，把一张卷起来的纸递给你。「可管子里刚掉出来这个……」',actions(primary('receive','翻到餐单背面','mail')),id)
  const proof=canSign(g.p,id)
  const text=clerk?(signed?'「这下我盯着这张。你去吧。」':proof?'小满看了看你夹在书里的两处凭据，从柜下抽出一张空白泊位纸。':'「我把总目翻了三遍。你手上有借阅和乘客两边的凭据吗？」'):
    signed?'「我把夹子装回去了，走的时候轻一点。」':proof?'乌桐把小灯转过来。「这里有个洞。把它举高一点。现在呢？」':'「干纸碰水会起毛，得顺着纹路揭。怕伤了它，就用同号的签试走两回。」'
  const choices=[
    !signed?act('signoff:'+id,'出示记录，领取'+(clerk?'接车联':'检修联'),proof?'primary':''):stamp(clerk?'接车联':'检修联'),
    r.repair?act('fix:'+id,p.fix,'primary'):'',
    r.score>=20?act('chat:'+id,'多聊几句'):'',
    r.score>=60&&!r.gift?act('gift:'+id,'接过礼物'):'',act('close','离开')
  ]
  return talk(p.name,p.role+'　·　态度 '+r.score,text,actions(...choices),id)
}
function letter(g:Game){
  const answer=(key:string,title:string)=>act('reply:'+key,title+(g.own(key)?'　✓':''),'','mail')
  return talk('弥夏','玻璃房里的绘景师','「纸管只有房号，没写站名。我在窗边等着，你还想知道什么？」',
   actions(answer('view','窗外有什么'),answer('voice','车上有谁，刚才经过哪里'),
     g.room==='yard'?primary('inside',g.has('inside')?'查看就座回条':'请六人坐好'):'',act('close','稍后再问')),'artist')
}
function apology(g:Game){
  const notes=(['clerk','smith'] as const).map(k=>{
    const r=g.p.npc[k]
    return `<article><h3>${people[k].name}</h3>${r.refused?'时间干扰打乱了手头的工作。'+act('sorry:'+k,'写下致歉','primary'):r.repair?people[k].fix+'。请回到本人身边。':'没有需要补救的事。'}</article>`
  })
  return panel('留言夹',notes.join('')+actions(act('close','合上')),'借阅大厅　/　上层')
}
function specimenPanel(a:App){
  const known=a.g.own('view')
  return panel('花窗里的三张藏卡',`<p>${known?'蓝色虚线是弥夏的笔迹。选择一张藏卡，转动小框，让枝梢与速写吻合。':'没有带速写也能取走橘园藏卡。日后取得速写，可在书中重新对照。'}</p>
    <div class="samples">${[0,1,2].map((i)=>`<button class="${a.sample===i?'active':''}" data-act="sample:${i}">${branchArt(i,a.sample===i?a.angle:0,known)}<span>${['西廊花窗','屋顶橘园','下沉花园'][i]}</span></button>`).join('')}</div>
    <p class="center">${a.sample<0?'选择一个窗景':known?(a.sample===1&&a.angle===0?'枝梢向下，再贴着玻璃向上折。两处痕迹重合了。':'橘枝的末端还没有对齐。'):'可收下橘园藏卡。'}</p>
    ${actions(known?act('rotate','转动小框','','back'):'',primary('take-card','收下藏卡'))}`,'标本庭　/　核对窗景','wider')
}
function check(g:Game){
  return panel('回程前还缺什么',`<p>已完成的交锋与签联会保留。点选一行查看去处。</p><div class="gaps">${missing(g.p).map(m=>act('gap:'+m.where,m.label+'　·　'+(m.where==='book'?'魔法书':names[m.where]),'','route')).join('')}</div>${actions(act('close','返回'),primary('lift','去回访梯','map'))}`,'牵引庭　/　调度台')
}
function dispatch(g:Game){
  const r=g.rescue
  const group=(label:string,items:[string|number,string][],current:string|number,id:string)=>`<div><h4>${label}</h4><div class="row">${items.map(([k,v])=>act('set-'+id+':'+k,v,k===current?'selected':'')).join('')}</div></div>`
  return panel('安排九室回程',`<div class="columns">
    <div class="readproof"><h3>已归档的凭据</h3>${['where','end','who'].map(k=>'<p>'+questions[k].answer+'</p><small>'+g.p.filed[k].map(id=>records[id][0]).join('　·　')+'</small>').join('')}
      <div class="stamps">${g.has('receipt')?stamp('接车联'):''}${g.has('permit')?stamp('检修联'):''}${stamp('已就座')}</div>
    </div>
    <div class="control">
      ${group('西库货位',[[1,'Ⅰ　1 号'],[2,'Ⅱ　2 号'],[3,'Ⅲ　3 号']],r.berth,'berth')}
      ${group('牵引端',[['head','车头前轮'],['tail','车尾拖环']],r.end,'end')}
      ${group('大厅泊位',[[6,'06 泊位'],[9,'09 泊位'],[12,'12 泊位']],r.platform,'platform')}
      <div class="hooktrack"><i style="left:${r.berth?((r.berth-1)*43+6):0}%">⚓︎</i></div>
      <p>${r.message||'先选择三项，再让空钩试走。'}</p>
    </div>
   </div>${actions(act('close','返回'),act('trial','空钩试走',r.test?'':'primary'),r.test?primary('prepare','准备送钩','check'):'')}`,'牵引庭　/　手动调度','wider')
}
function proof(g:Game){
  const k=g.devices.test
  return panel('同号练习签',`<div class="samples pair"><div>${ticketArt(true)}<b>九室压样</b></div><div>${ticketArt(k===0)}<b>${k===0?'衬纸覆盖弧孔':'衬纸已揭下'}</b></div></div>
   <p>${['先带着衬纸送入，看看哪一处透光。','只读出方孔，模型沿直轨驶出。与九室压样吻合。揭衬后再试。','弧孔也透光了。模型转向大厅。'][k]}</p>
   ${actions(primary('print',['带衬试走','揭衬再试','收下两次试印'][k]))}`,'修纸室　/　读孔压样')
}
export function panels(a:App):string {
  const g=a.g,k=g.panel,v=g.param
  const ok=actions(primary('close','知道了'))
  const dialogueEnd=(who:string,body:string,face='')=>talk(who,'',body,ok,face)
  const msg=(title:string,txt:string,tag='晴庭档案馆')=>panel(title,'<p>'+txt+'</p>'+ok,tag)
  const r=g.rescue
  switch(k){
    case '':return ''
    case 'help':return helpPage()
    case 'settings':return settings(g)
    case 'saves':return saves(a.slots)
    case 'new':return panel('开始一段新旅程','<p>从驾驶席重新出发。时间牌、调查、馆员态度和原件会写入新的独立记录。当前旅程仍可在航行记录里继续。</p>'+actions(act('close','取消'),primary('create','启程')),'航行记录')
    case 'migrate':return panel('备份早期记录','<p>此记录属于同章早期版本，缺少新的补救与返航字段。先逐字保存原始副本，再新建一份兼容记录。原始记录保留在原位。</p>'+actions(act('close','取消'),primary('migrate-confirm:'+v,'备份并迁移')))
    case 'write-error':return panel('未能保存','<p>'+esc(v)+'</p><p>上次有效记录仍在。可以释放浏览器存储空间再重试，或返回当前步骤。</p>'+actions(act('cancel-write','返回'),primary('retry','重试保存')),'航行记录')
    case 'history':return panel('航行记录',`<div class="timeline">${g.p.history.map(h=>'<div>'+esc(h)+'</div>').reverse().join('')}</div>${actions(act('export-current','另存副本'),primary('close','合上'))}`,'本次旅程　/　操作时间')
    case 'pause':return panel('暂停',`<div class="pauseList">${primary('close','继续旅程','play')}${act('help','操作指南','','info')}${act('settings','游戏设置','','gear')}${g.page==='explore'?act('history','航行记录','','book'):''}${g.fighting?act('withdraw','退出交锋'):g.rescue.busy?act('stand-down','退出调度'):''}${act('new','新旅程','','star')}${act('title','返回标题','','home')}</div>`,'未尽之诗','narrow')
    case 'withdraw':return panel('离开自动排架','<p>未完成的交锋将在下一次从双臂开始。证据、签联与掉落的生命保留。</p>'+actions(act('close','留在这里'),primary('withdraw-yes','退出交锋')))
    case 'logs':return panel('驾驶席的旧物','<article><h3>手抄星图</h3>二号泊位旁，有一枝梨花盖住了半行坐标。</article><article><h3>旧通行牌</h3>她把背面磨得最亮的那一块拢在掌心。义体的拇指蹭了两下中指，握笔留下的茧已经没有了。</article><article><h3>交接录音</h3>「渡七号领航舱。最后定位……」隔了三十一个小时，电流里有人答了一声「收到」。</article>'+actions(act('play-log','重听录音','','audio'),primary('close','回到驾驶席')),'渡七号　/　司辰')
    case 'channel':return talk('克洛诺斯','交接频道','「我可以把这段路替你展开。你肯替我领一次航吗？」<br>月璃把星图沿旧折痕叠了三层。对着灯一照，三个点合在一起。',actions(act('close','稍后再听'),primary('contract','翻开契约','book')))
    case 'arrival-intro':return talk('洛笺','书灵','「先别合上，我还在签名背面呢。」<br>「看，柜台边那个人手里提着午饭。用 A、D 走近，按 E 问问她。」',actions(primary('close','走近柜台')))
    case 'talk':return dialogue(g,v as Person)
    case 'chat':return dialogueEnd(people[v as Person].name,people[v as Person].chat,v)
    case 'apology':return apology(g)
    case 'mail':return letter(g)
    case 'inside':return dialogueEnd('弥夏','「六个人都坐稳了。」回条背面又画了一只饭盒。<br>「第七份。外头替我们跑腿的那位，吃葱吗？」','artist')
    case 'tube':return talk('洛笺','第一次投递','「筒过去了。刚才还有什么在转？」<br>「放一份记录到左页吧。只夹好一角也没关系，以后还能添。」',actions(act('close','等会儿按 J'),primary('book','打开魔法书','book')))
    case 'record':{
      const e=records[v]
      return panel(e[0],`<div class="evidence">${specimen(v)}<div><small>${e[2]}</small><p>${e[3]}</p></div></div>${actions(v==='rain'?act('rain','再摇一次','','audio'):'',act('close','收好'),primary('book:'+v,'放入书页','book'))}`,'记录　/　'+e[1],'wide')
    }
    case 'book':return book(g,a.journal)
    case 'unlocked':{
      const c=v as Card
      return panel('习得'+powers[c].title,`<div class="unlocked">${cardFace(c)}<div><p>${({stop:'拖出静止牌，对准活动的部件，松开鼠标。轻放只停住小范围内的目标。',fast:'拖出加速牌，给升幕轮加速。两倍速也可以用在自己身上。',back:'再次送签。等签尾越过铜线，拖出倒转牌。预览退回铜线以内时松手。'})[c]}</p><p>${powers[c].seconds/4} 至 ${powers[c].seconds} 秒　·　冷却 ${powers[c].cooldown} 秒</p></div></div>${actions(primary('close','收入手牌','check'))}`,'时间的权柄','wide')
    }
    case 'window':return specimenPanel(a)
    case 'proof':return proof(g)
    case 'peel':return panel('揭下衬纸','<p>透过背灯，纸纹从签头一直伸向签尾。乌桐用手背挡住了翘起的横边。</p>'+actions(act('across','横向拉开'),primary('along','沿纹路揭开')))
    case 'look':return panel('隔窗相望',`<div class="coachView">${portrait('coach')}${Array.from({length:6},(_,i)=>`<i style="--n:${i}"></i>`).join('')}</div><p>玻璃后举起一张白纸。最小的孩子把那张缺了角的座签也贴到窗上。</p>${ok}`,'西库检修层　/　上层','wide')
    case 'lift':return panel('回访梯','<p>已开通的馆区可以往返，已取得的记录与交锋胜场会保留。</p>'+actions(...(['hall','ticket','yard'] as const).filter(id=>id!==g.room).map(id=>primary('go:'+id,names[id],'route'))))
    case 'practice':
    case 'fight':return panel(k==='fight'?'解除自动排架':'空架练习','<p>调车机还在搬运布景。先定住张开的夹臂，走近松开两枚锁扣。再升止挡，最后收回三枚定位夹。</p><p>'+(k==='fight'?'第一轮空行程不伤人。未胜退出会从第一段重来。':'三段均不受伤。练习不会写入胜场。')+'</p>'+actions(act('close','先离开'),primary(k==='fight'?'battle':'drill','开始','play')),'牵引庭　/　九室已停稳')
    case 'cleared':return panel('侧线已交还','<p>三枚定位夹都已扣牢。现在可以手动调度。回访和读档都不用重打。</p>'+actions(act('close','回控制台'),primary('requirements','检查发车条件')))
    case 'check':return check(g)
    case 'dispatch':return dispatch(g)
    case 'levers':return panel('挂索与联锁',`<p>${r.prompt}</p><div class="tension ${r.stage==='hooked'?'loose':''}">${r.stage==='hooked'?'回程索松弛':'回程索绷紧'}</div>${actions(r.stage==='hooked'?primary('tighten','收紧回程索'):'',r.stage!=='released'?act('unlock','松防溜钳'):primary('send','确认发车','route'))}`,'牵引庭　/　已挂车尾')
    case 'complete':return msg('回程已完成','九号玻璃房已经回到大厅。重访时可进行空架练习。')
    case 'original':
    case 'lock':return panel(v==='ticket'?'修好的回程签':'窗景速写',`<div class="largeArt">${v==='ticket'?ticketArt(false):branchArt(1)}</div><p>${k==='lock'?'确认后这段旅程的原件不再更换。另一份留在馆内，书中保留抄本。':v==='ticket'?'乌桐补齐了签尾缺口，灯光又从弧孔里透过去。':'弥夏添了最后一笔。一只新饭盒搁在小姑娘脚边。'}</p>${actions(act('close','返回比较'),primary((k==='lock'?'lock-confirm:':'lock:')+v,k==='lock'?'确认留存':'选择这件原件'))}`,'通关收藏　/　原件')
    default:return msg('记录',esc(v))
  }
}
