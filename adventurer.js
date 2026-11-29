function drawEldervaleAdventurer(mesh, pos, heading, phase, walking, run, S, npc=null) {
const {h,tri,quad,cub,roundedTaper,beam,roundLimb,gem,roundMesh,walkBlend,sceneTick}=mesh;
const ground=h(pos.x,pos.z),shape=npc?Math.abs(Math.round(npc.x*13+npc.z*7))%7:3,stature=.95+shape*.018,build=.87+shape*.025,rot=p=>{
  const x=p[0]*build, z=p[2];
  return [pos.x+x*Math.cos(heading)-z*Math.sin(heading),ground+p[1]*stature,pos.z+x*Math.sin(heading)+z*Math.cos(heading)];
},k=(s,f)=>item(S.equip[s])?.c||f;
let torso=npc?.info[3]||k('body','#819354'),legs=k('legs','#48533e'),boots=k('feet','#60452d'),skin=npc?['#b99471','#a57c59','#c5a17e','#8b654b','#d0ad86'][Math.abs(Math.round(npc.x*13+npc.z*7))%5]:'#ce9e77',hand=k('hands',skin),helmet=k('head','#86664b'),bob=walking?Math.abs(Math.sin(phase))*.042:audioPrefs().reduce?0:Math.sin(sceneTick*.002+(npc?npc.x:0))*.012,amp=npc?0:(run?.42:.27)*walkBlend;

const headDesign=designOf(item(S.equip.head)),bodyDesign=designOf(item(S.equip.body)),capeDesign=designOf(item(S.equip.cape)),weaponDesign=designOf(item(S.equip.weapon)),shieldDesign=designOf(item(S.equip.shield)),toolDesign=designOf(item(S.equip.tool));

function b(px,y,pz,w,hh,d,col){cub(...rot([px,y+bob,pz]),w,hh,d,col,heading)}
function t(px,y,pz,w1,d1,w2,d2,hh,col){roundedTaper(...rot([px,y+bob,pz]),w1,d1,w2,d2,hh,col,heading)}
function limb(a,b,w,d,col){let aa=rot([a[0],a[1]+bob,a[2]]),bb=rot([b[0],b[1]+bob,b[2]]);if(w>.1)roundLimb(aa,bb,w,d,col);else beam(aa,bb,w,d,col)}
function f(a,b,c,d,col){quad(...[a,b,c,d].map(p=>rot([p[0],p[1]+bob,p[2]])),col,1,false)}
function bodyMesh(rings,col,n=8){
 const radius=Math.max(...rings.map(r=>Math.max(r[3],r[4]))),height=rings.at(-1)[1]-rings[0][1],segments=radius<.035?10:radius<.075?14:Math.max(24,n),rows=[];
 const sample=(p0,p1,p2,p3,t)=>{let v=.5*((2*p1)+(-p0+p2)*t+(2*p0-5*p1+4*p2-p3)*t*t+(-p0+3*p1-3*p2+p3)*t*t*t);return Math.max(Math.min(p1,p2),Math.min(Math.max(p1,p2),v))};
 for(let j=0;j<rings.length-1;j++){let p=rings[Math.max(0,j-1)],q=rings[j],r=rings[j+1],s=rings[Math.min(rings.length-1,j+2)],sub=radius<.035?1:Math.max(1,Math.min(4,Math.ceil(Math.abs(r[1]-q[1])/.045)));for(let k=0;k<sub;k++){let t=k/sub;rows.push(q.map((v,i)=>i===1?v+(r[i]-v)*t:sample(p[i],v,r[i],s[i],t)))}}rows.push(rings.at(-1));
 let v=rows.map(([x,y,z,rx,rz])=>Array.from({length:segments},(_,i)=>{let a=(i+.5)*Math.PI*2/segments;return rot([x+Math.cos(a)*rx,y+bob,z+Math.sin(a)*rz])}));
 for(let j=0;j<v.length-1;j++)for(let i=0;i<segments;i++){let q=(i+1)%segments;quad(v[j][i],v[j+1][i],v[j+1][q],v[j][q],col,1,false)}
 for(let i=1;i<segments-1;i++){tri(v[0][0],v[0][i],v[0][i+1],col,1,false);tri(v.at(-1)[0],v.at(-1)[i+1],v.at(-1)[i],col,1,false)}
}
function faceTri(a,b,c,col){tri(...[a,b,c].map(q=>rot([q[0],q[1]+bob,q[2]])),col,1,false)}
mesh.beginPart?.('cape');if(S.equip.cape){let sw=walking?Math.sin(phase)*.07:0,cc=k('cape','#803f32');if(capeDesign==='satchel'){limb([-.23,1.4,.15],[.21,.94,.18],.055,.035,'#94774c');bodyMesh([[.14,.91,-.20,.18,.12],[.14,1.11,-.22,.19,.14],[.14,1.25,-.20,.13,.10]],cc,8);b(.14,1.03,-.35,.17,.06,.04,'#c7ab69')}else{for(let j=0;j<12;j++)for(let i=0;i<14;i++){let pt=(u,v)=>{let x=(u*2-1)*(.245+.075*v),y=1.42-v*.99,z=-.145-.10*v-sw*v+.047*Math.cos(u*Math.PI*4)*Math.sin(v*Math.PI*.85)-v*v*(walking?(run?.16:.085):.025)*Math.sin(phase*.75+u*2);return [x,y+.018*Math.cos(u*Math.PI*4)*v,z]};f(pt(i/14,j/12),pt((i+1)/14,j/12),pt((i+1)/14,(j+1)/12),pt(i/14,(j+1)/12),cc)}f([-.255,1.42,-.154],[-.21,1.42,-.155],[-.25,.44,-.30-sw],[-.30,.42,-.30-sw],'#bda56d');f([.21,1.42,-.154],[.255,1.42,-.155],[.30,.42,-.30-sw],[.25,.44,-.30-sw],'#bda56d');if(capeDesign==='leafcape')f([0,1.14,-.24],[.085,.94,-.25],[0,.73,-.28],[-.085,.94,-.25],'#b0b17b')}}
if(S.equip.cape&&item(S.equip.cape)?.relic65&&capeDesign!=='satchel'){let a=item(S.equip.cape).accent||'#d4b989';for(let s of [-1,1]){limb([s*.20,1.35,-.19],[s*.26,.48,-.31],.015,.014,a);limb([s*.04,1.09,-.24],[s*.12,.96,-.27],.012,.012,a)}f([0,1.15,-.25],[.075,1.0,-.27],[0,.85,-.29],[-.075,1,-.27],a);f([0,1.10,-.263],[.035,1,-.281],[0,.90,-.303],[-.035,1,-.281],k('cape','#536846'))}mesh.endPart?.('cape');
// Boots narrow at the instep. The calf and thigh have separate volumes around a bent knee.
for (const side of [-1,1]) {
  const stride=Math.sin(phase)*amp*side+side*.035*(1-walkBlend), lift=walking?Math.max(0,stride)*.34:0;
  const hip=side*.116, knee=side*.131, ankle=side*.144;
  bodyMesh([[ankle,.017+lift,stride+.063,.075,.136],[ankle,.055+lift,stride+.073,.084,.148],
    [ankle,.106+lift,stride+.034,.077,.113],[ankle,.17+lift,stride-.014,.060,.074],
    [ankle,.225+lift,stride-.014,.065,.078]],boots);if(S.equip.feet){bodyMesh([[ankle,.176+lift,stride-.014,.065,.080],[ankle,.207+lift,stride-.014,.074,.086],[ankle,.236+lift,stride-.014,.071,.085]],boots,16);bodyMesh([[ankle,.043+lift,stride+.073,.085,.149],[ankle,.065+lift,stride+.066,.086,.143]],'#514439',16);}
  bodyMesh([[ankle,.193+lift,stride-.012,.057,.067],[ankle,.296+lift*.66,stride*.81-.028,.073,.085],
    [knee,.375+lift*.50,stride*.66-.035,.086,.093],[knee,.487+lift*.32,stride*.54+.02,.068,.076],
    [knee,.54+lift*.25,stride*.49+.032,.081,.089],[hip,.67,stride*.23,.103,.114],
    [hip,.81,stride*.09,.119,.126],[hip,.94,0,.113,.117]],legs,12);
  if(S.equip.legs) bodyMesh([[ankle,.21+lift,stride,.068,.078],[knee,.40+lift*.4,stride*.62,.094,.105],
    [knee,.49+lift*.32,stride*.54+.022,.084,.09]],legs);if(S.equip.legs){bodyMesh([[knee,.413+lift*.40,stride*.60+.015,.088,.104],[knee,.47+lift*.34,stride*.55+.04,.095,.113],[knee,.514+lift*.28,stride*.52+.035,.085,.098]],legs,18);}
}
const jacket = [[0,.865,-.005,.218,.143],[0,.917,-.009,.224,.145],[0,1.00,-.006,.18,.124],
  [0,1.095,-.004,.174,.127],[0,1.185,.002,.192,.145],[0,1.285,.012,.233,.157],
  [0,1.355,.011,.254,.147],[0,1.405,-.003,.233,.124],[0,1.445,-.008,.168,.095],
  [0,1.47,0,.084,.075]];
bodyMesh(jacket,torso,20);
if(!S.equip.body){
  // Flared tunic skirts, overlapping collar and a leather baldric read from the rear camera.
  bodyMesh([[0,.79,-.005,.237,.15],[0,.814,-.004,.239,.151],[0,.9,-.005,.224,.147],[0,.99,0,.183,.128]],torso,14);
  bodyMesh([[0,.79,-.005,.238,.151],[0,.811,-.004,.240,.153]],'#aea067',14);
  function fitted(x,y,side){
    const j=jacket.findIndex(row=>row[1]>=y),lo=jacket[j-1],hi=jacket[j],t=(y-lo[1])/(hi[1]-lo[1]);
    const rx=lo[3]+(hi[3]-lo[3])*t,rz=lo[4]+(hi[4]-lo[4])*t;
    return [x,y,lo[2]+(hi[2]-lo[2])*t+side*(rz*Math.sqrt(Math.max(.02,1-(x/rx)**2))+.008)];
  }
  for(const side of [-1,1]){
    let prev;
    for(let j=0;j<=14;j++){
      const t=j/14,y=1.423-.435*t,x=-.159+.313*t;
      const row=[fitted(x-.022,y,side),fitted(x+.022,y,side)];
      if(prev) f(prev[0],prev[1],row[1],row[0],side>0?'#926740':'#7f563a');
      prev=row;
    }
  }
  // Folded travel scarf with a scalloped lower edge and a brass pin.
  bodyMesh([[0,1.399,-.002,.117,.118],[0,1.431,0,.143,.121],[0,1.47,0,.111,.096],
    [0,1.491,0,.085,.084]],'#864d3f',14);
  f([-.095,1.451,.095],[.103,1.451,.095],[.06,1.388,.132],[-.024,1.326,.163],'#995a46');
  faceTri([-.095,1.451,.095],[-.024,1.326,.163],[-.109,1.403,.118],'#ad7050');
  roundMesh(...rot([.087,1.437+bob,.093]),.016,.017,.010,'#dbb26b',8,4,heading);
}
bodyMesh([[0,.956,0,.204,.138],[0,.989,0,.197,.136],[0,1.014,0,.186,.132]],'#533b2d',14);
b(.012,.961,.131,.062,.045,.015,'#c3a464');
for (const side of [-1,1]) {
  const swing=-Math.sin(phase)*amp*side*.45;
  const shoulder=side*.239, elbow=side*.324, wrist=side*.363;
  bodyMesh([[side*.294,1.20,swing*.41,.079,.09],[side*.281,1.26,swing*.24,.093,.107],
    [shoulder,1.349,0,.099,.110],[side*.217,1.385,-.002,.093,.095],[side*.195,1.405,-.002,.068,.071],[side*.19,1.421,-.002,.035,.038]],torso,16);
  if(!S.equip.body){
    const cuffX=side*.294, cuffZ=swing*.41;
    bodyMesh([[cuffX,1.195,cuffZ,.079,.091],[cuffX,1.209,cuffZ,.082,.093]],'#ac9b63',12);
    for(let j=0;j<10;j++){
      const a=j*Math.PI/5,p=(angle,y)=>[cuffX+.082*Math.cos(angle),y,cuffZ+.095*Math.sin(angle)];
      faceTri(p(a-.19,1.211),p(a+.19,1.211),p(a,1.226),'#baaa76');
    }
  }
  bodyMesh([[wrist,.805,.10+swing,.045,.052],[side*.358,.89,.073+swing,.057,.066],
    [side*.344,.984,.037+swing*.9,.072,.081],[elbow,1.059,-.004+swing*.75,.055,.064],
    [side*.316,1.138,.003+swing*.62,.076,.086],[side*.295,1.225,swing*.39,.077,.087],[side*.287,1.245,swing*.34,.078,.087]],skin,16);
  bodyMesh([[side*.38,.706,.129+swing,.043,.047],[side*.376,.753,.129+swing,.055,.054],
    [wrist,.81,.10+swing,.044,.052]],hand);
  for(let j=0;j<4;j++){
    const z=.098+swing+j*.021, x=side*(.395-.005*j);
    bodyMesh([[x,.661+Math.abs(j-1)*.009,z+.009,.013,.012],[x+side*.008,.683,z,.016,.014],
      [x,.727,z,.016,.015]],hand,6);
  }
  bodyMesh([[side*.344,.693,.168+swing,.014,.015],[side*.336,.73,.169+swing,.022,.021],
    [side*.354,.764,.149+swing,.024,.023]],hand,6);
  bodyMesh([[wrist,.80,.103+swing,.048,.054],[side*.359,S.equip.hands?.89:.834,.092+swing,.054,.060]],
    S.equip.hands?hand:'#a58857',10);
}
mesh.beginPart?.('body-detail');if(bodyDesign==='apron'){f([-.12,1.31,.154],[.12,1.31,.154],[.19,.73,.19],[-.19,.73,.19],torso);f([-.135,.98,.171],[.135,.98,.171],[.135,.83,.183],[-.135,.83,.183],'#93734b');limb([-.10,1.31,.16],[-.10,1.46,.06],.025,.024,'#b3986c');limb([.10,1.31,.16],[.10,1.46,.06],.025,.024,'#b3986c')}
if(bodyDesign==='coat'||bodyDesign==='robe'){let length=bodyDesign==='robe'?.33:.56;for(let side of [-1,1])for(let j=0;j<10;j++)for(let i=0;i<9;i++){let pt=(u,v)=>{let x=side*(.028+u*(.19+.075*v)),y=.94-(.94-length)*v,z=.145+.052*v+.025*Math.cos(u*Math.PI*3)*Math.sin(v*Math.PI*.85);return [x,y,z]};f(pt(i/9,j/10),pt((i+1)/9,j/10),pt((i+1)/9,(j+1)/10),pt(i/9,(j+1)/10),torso)}for(let j=0;j<10;j++)for(let i=0;i<14;i++){let pt=(u,v)=>[(u*2-1)*(.22+.07*v),.94-(.94-length)*v,-.13-.05*v-.027*Math.cos(u*Math.PI*5)*Math.sin(v*Math.PI*.85)];f(pt(i/14,j/10),pt((i+1)/14,j/10),pt((i+1)/14,(j+1)/10),pt(i/14,(j+1)/10),torso)}for(let side of [-1,1]){limb([side*.04,.93,.173],[side*.04,1.31,.18],.025,.022,'#b6a275');limb([side*.032,.94,.18],[side*.032,length,.20],.021,.020,'#b6a275');for(let j=0;j<4;j++)roundMesh(...rot([side*.075,1.02+j*.084+bob,.177]),.013,.014,.008,'#b99f6e',10,5,heading)}}
if(bodyDesign==='brigandine'){
 for(let s of [-1,1]){
  bodyMesh([[s*.274,1.28,0,.092,.111],[s*.269,1.322,0,.132,.139],[s*.252,1.39,-.005,.124,.130],[s*.217,1.435,-.005,.081,.090],[s*.191,1.451,-.005,.045,.054]],torso,20);
  bodyMesh([[s*.274,1.277,0,.095,.115],[s*.272,1.300,0,.111,.126]],'#b39a69',20);
  for(let j=0;j<3;j++){let y=1.03+j*.096;for(let i=0;i<8;i++){let p=(u,v)=>[s*(.035+u*.16),y+v*.071,.148+.034*Math.sin(u*Math.PI)+.014*v];f(p(i/8,0),p((i+1)/8,0),p((i+1)/8,1),p(i/8,1),torso)}}
  roundMesh(...rot([s*.102,1.30+bob,.163]),.075,.097,.022,torso,18,8,heading);
  roundMesh(...rot([s*.104,1.295+bob,.183]),.018,.018,.009,'#bba16c',10,5,heading)
 }
 bodyMesh([[0,.91,-.007,.226,.155],[0,.94,-.007,.23,.157],[0,.98,0,.213,.146]],torso,20);
 for(let s of [-1,1])limb([s*.028,.99,.157],[s*.043,1.36,.172],.024,.018,'#b39a69')
}
mesh.endPart?.('body-detail');bodyMesh([[0,1.42,-.012,.084,.075],[0,1.47,-.011,.078,.071],[0,1.51,-.007,.059,.061],[0,1.553,0,.055,.057]],skin);
const headStart=mesh.beginHead();
bodyMesh([[0,1.535,.041,.058,.07],[0,1.565,.028,.089,.091],[0,1.613,.006,.119,.108],
  [0,1.674,-.003,.139,.122],[0,1.713,-.014,.142,.128],[0,1.758,-.012,.14,.137],
  [0,1.814,-.016,.141,.135],[0,1.869,-.022,.112,.113],[0,1.893,-.025,.064,.07]],skin,16);
const hair=npc&&shape%3===1?'#4d382b':'#44322b', highlight=npc&&shape%3===1?'#735541':'#624a38';
const openFace=!S.equip.head||['hood','cap','strawhat','tricorne','toque','circlet','goggles','spectacles','headphones','openhelm','antler'].includes(headDesign);
if(openFace){
  for(const side of [-1,1]){
    bodyMesh([[side*.132,1.638,-.005,.017,.02],[side*.143,1.69,-.002,.026,.027],
      [side*.134,1.72,-.008,.016,.019]],skin);
    f([side*.029,1.717,.122],[side*.105,1.719,.087],[side*.086,1.702,.103],[side*.046,1.702,.12],'#dfc9a3');
    roundMesh(...rot([side*.065,1.709+bob,.121]),.013,.011,.007,'#45392c',14,7,heading);roundMesh(...rot([side*.065,1.709+bob,.128]),.006,.007,.003,'#241f1b',12,6,heading);
    f([side*.023,1.731,.13],[side*.081,1.75,.117],[side*.111,1.736,.092],[side*.047,1.725,.13],hair);
  }
  bodyMesh([[0,1.650,.128,.018,.012],[0,1.662,.143,.024,.025],[0,1.676,.143,.020,.023],[0,1.700,.135,.014,.017],[0,1.733,.122,.013,.012]],skin,16);for(let side of [-1,1])roundMesh(...rot([side*.020,1.657+bob,.137]),.013,.011,.014,skin,14,7,heading);
  bodyMesh([[0,1.599,.113,.035,.008],[0,1.605,.119,.040,.009],[0,1.610,.114,.034,.007]],'#a16e58',16);
  bodyMesh([[0,1.754,-.032,.145,.123],[0,1.83,-.019,.148,.134],
    [-.014,1.895,-.014,.119,.112],[-.03,1.922,-.012,.059,.061]],hair,14);
  if(!S.equip.head || ['circlet','headphones','goggles','spectacles','antler'].includes(headDesign)){
    // Overlapping ridged locks follow the skull. The hairline rises over the eyes and drops at the nape.
    for(let j=0;j<13;j++){
      const angle=j*Math.PI*2/13,front=Math.sin(angle),end=1.701+.085*front+.012*Math.sin(j*2.7),cx=Math.cos(angle)*.099-.007,cz=Math.sin(angle)*.084-.018;
      // Rounded overlapping hair locks, tapering into the skull rather than spiky triangles.
      bodyMesh([[cx*1.35,end,cz*1.4,.015,.017],[cx*1.31,end+.035,cz*1.32,.031,.034],[cx,1.835,cz,.039,.037],[cx*.52,1.898,cz*.56,.027,.028],[cx*.28,1.917,cz*.25,.008,.009]],j%3===0?highlight:hair,12);
    }
  }
}
if(!npc && !S.equip.head){
  // Short beard follows the jaw on both sides, leaving the mouth readable in profile.
  for(const side of [-1,1]){
    f([side*.127,1.678,.048],[side*.109,1.645,.074],[side*.055,1.59,.111],[side*.094,1.582,.084],'#624737');
    f([side*.094,1.582,.084],[side*.055,1.59,.111],[0,1.568,.131],[0,1.536,.103],'#564033');
    faceTri([0,1.536,.103],[side*.094,1.582,.084],[side*.073,1.553,.068],'#644736');
    f([side*.007,1.628,.125],[side*.037,1.623,.121],[side*.062,1.609,.11],[side*.009,1.616,.125],'#654635');
  }
}
const headGearStart=mesh.beginHead();if(S.equip.head && (openFace||headDesign==='antler')){
 if(headDesign==='hood'){bodyMesh([[0,1.54,-.055,.155,.13],[0,1.70,-.06,.184,.16],[0,1.86,-.04,.18,.15],[0,1.99,-.025,.11,.10],[0,2.02,-.025,.04,.05]],helmet,8);for(let s of [-1,1])f([s*.12,1.83,.08],[s*.17,1.77,.08],[s*.15,1.58,.08],[s*.105,1.56,.10],helmet)}
 else if(headDesign==='strawhat'){bodyMesh([[0,1.80,0,.27,.24],[0,1.83,0,.28,.25],[0,1.86,0,.17,.14],[0,1.98,0,.135,.13],[0,2.01,0,.11,.10]],helmet,10);bodyMesh([[0,1.85,0,.17,.14],[0,1.88,0,.17,.14]],'#76563a',10)}
 else if(headDesign==='toque'){bodyMesh([[0,1.82,0,.155,.135],[0,1.95,0,.16,.14],[0,2.03,0,.205,.18],[0,2.17,0,.17,.16],[0,2.20,0,.09,.08]],helmet,10);for(let s of [-1,1])roundMesh(...rot([s*.12,2.06+bob,.015]),.075,.115,.10,helmet,8,4,heading)}
 else if(headDesign==='tricorne'){bodyMesh([[0,1.81,0,.17,.14],[0,1.89,0,.24,.21],[0,1.95,0,.14,.12]],helmet,6);for(let s of [-1,1])f([s*.11,1.87,.08],[s*.25,1.99,.08],[s*.19,1.95,-.14],[s*.08,1.87,-.10],helmet);limb([-.22,1.98,.08],[0,1.89,.18],.026,.025,'#c7ab69');limb([.22,1.98,.08],[0,1.89,.18],.026,.025,'#c7ab69')}
 else if(headDesign==='cap'){bodyMesh([[0,1.81,0,.16,.14],[0,1.90,0,.17,.15],[0,1.97,0,.11,.09]],helmet,8);f([-.14,1.81,.08],[.14,1.81,.08],[.10,1.81,.27],[-.10,1.81,.27],helmet)}
 else if(headDesign==='antler'){let a=item(S.equip.head)?.accent||'#c9a56d';bodyMesh([[0,1.79,0,.155,.14],[0,1.84,0,.164,.145]],helmet,14);gem(...rot([0,1.828+bob,.15]),.047,.063,.029,a,6);for(let s of [-1,1]){let p=[[s*.12,1.82,-.01],[s*.21,2.00,-.025],[s*.24,2.19,-.045],[s*.20,2.31,-.055]];for(let j=1;j<p.length;j++)limb(p[j-1],p[j],.045-j*.008,.038-j*.006,a);limb(p[1],[s*.11,2.16,-.02],.025,.023,a);limb(p[2],[s*.34,2.29,-.06],.020,.018,a)}}else if(headDesign==='circlet'){bodyMesh([[0,1.79,0,.155,.14],[0,1.82,0,.156,.141]],helmet,10);gem(...rot([0,1.815+bob,.15]),.047,.06,.026,'#d6c578',5)}
 else if(headDesign==='headphones'){for(let i=0;i<24;i++){let p=i*Math.PI/24,q=(i+1)*Math.PI/24;limb([Math.cos(p)*.155,1.765+Math.sin(p)*.19,-.018],[Math.cos(q)*.155,1.765+Math.sin(q)*.19,-.018],.022,.032,'#4e4248')}for(let s of [-1,1]){roundMesh(...rot([s*.155,1.715+bob,-.008]),.032,.071,.061,'#3c3438',18,10,heading);roundMesh(...rot([s*.181,1.715+bob,-.008]),.025,.064,.053,helmet,18,10,heading);roundMesh(...rot([s*.198,1.715+bob,-.008]),.012,.045,.039,'#b19b7c',18,8,heading);limb([s*.15,1.76,-.018],[s*.17,1.745,-.008],.014,.016,'#b69c76')}}else if(['goggles','spectacles'].includes(headDesign)){let spec=headDesign==='spectacles',rad=spec?.043:.052,thick=spec?.006:.012,col=spec?'#c2a472':'#a58a55';for(let side of [-1,1]){const at=t=>[side*.061+rad*Math.cos(t),1.746+(rad*.86)*Math.sin(t),.145-.009*Math.cos(t)*side];for(let i=0;i<24;i++)limb(at(i*Math.PI/12),at((i+1)*Math.PI/12),thick,thick,col);limb([side*(.061+rad),1.746,.14],[side*.14,1.745,-.045],.006,.007,'#867049');limb([side*.14,1.745,-.045],[side*.143,1.714,-.055],.006,.006,'#654e39')}limb([-.018,1.75,.15],[0,1.761,.161],.006,.007,col);limb([0,1.761,.161],[.018,1.75,.15],.006,.007,col)}


 else{bodyMesh([[0,1.74,0,.176,.15],[0,1.87,0,.18,.15],[0,1.96,0,.11,.10],[0,1.99,0,.05,.05]],helmet,8);for(let s of [-1,1])f([s*.14,1.78,.07],[s*.17,1.76,-.07],[s*.15,1.60,-.04],[s*.09,1.64,.10],helmet)}
}else if(S.equip.head){
  bodyMesh([[0,1.56,0,.114,.102],[0,1.65,-.01,.157,.139],[0,1.80,-.01,.169,.142],
    [0,1.91,-.015,.13,.118],[-.016,1.989,-.02,.042,.044]],helmet,12);
  for(const side of [-1,1]){
    f([0,1.78,.174],[side*.144,1.806,.096],[side*.123,1.751,.118],[0,1.697,.176],'#263039');
    for(let j=0;j<6;j++){let t=j/6,u=(j+1)/6,p=(v,h)=>[side*.151*v,1.802+.024*v+h,.191-.095*v+.012*Math.sin(v*Math.PI)];f(p(t,0),p(u,0),p(u,-.033),p(t,-.033),helmet)}limb([side*.011,1.804,.195],[side*.142,1.826,.109],.024,.018,'#9b9d9a');
    faceTri([0,1.693,.18],[side*.121,1.744,.121],[0,1.569,.15],helmet);limb([side*.128,1.742,.12],[side*.04,1.59,.16],.023,.018,'#b0a38b');
  }
}

if(S.equip.head&&item(S.equip.head)?.relic65&&headDesign!=='antler'){let a=item(S.equip.head).accent||'#d4b989';for(let s of [-1,1])limb([s*.05,1.87,.136],[s*.13,1.82,.095],.014,.014,a)}const headGearEnd=mesh.beginHead();if(npc&&shape%3===0&&!['greathelm','openhelm'].includes(headDesign)){bodyMesh([[0,1.535,.07,.07,.05],[0,1.59,.08,.105,.07],[0,1.64,.075,.117,.075]],'#64513d',12)}mesh.endHead(headStart,pos,ground+(1.5+bob)*stature);mesh.capturePart?.('headgear',headGearStart,headGearEnd);
if(npc&&shape%2===0){b(0,.92,.16,.17,.07,.045,'#b59a62');for(let s of [-1,1])limb([s*.10,1.36,.16],[s*.17,1.05,.17],.026,.022,'#c7ae77')}mesh.beginPart?.('neck');if(S.equip.neck){limb([-.15,1.4,.19],[0,1.17,.21],.035,.025,'#c3a665');limb([.15,1.4,.19],[0,1.17,.21],.035,.025,'#c3a665');gem(...rot([0,1.15+bob,.23]),.055,.07,.036,k('neck','#a43b30'),5)}
mesh.endPart?.('neck');mesh.beginPart?.('weapon');
if(S.equip.weapon){let w=S.equip.weapon,co=k('weapon','#b2b5ae'),p=-Math.sin(phase)*amp*.45,d=weaponDesign,zz=.13+p;
if(d==='greatsword'){let a=item(w)?.accent||'#c4a26c';limb([.40,.63,zz],[.42,.97,zz],.078,.075,'#584235');for(let j=0;j<5;j++)limb([.375,.67+j*.05,zz],[.46,.69+j*.05,zz],.014,.016,a);limb([.23,.96,zz],[.61,1.02,zz],.085,.065,a);gem(...rot([.39,.62+bob,zz]),.067,.06,.062,a,8);for(let side of [-1,1]){f([.32,1.01,zz],[.42,1.01,zz+side*.038],[.49,2.13,zz+side*.025],[.40,2.13,zz],co);f([.42,1.01,zz+side*.038],[.53,1.01,zz],[.57,2.13,zz],[.49,2.13,zz+side*.025],'#9daeb4');faceTri([.40,2.13,zz],[.49,2.13,zz+side*.025],[.50,2.37,zz],co);faceTri([.49,2.13,zz+side*.025],[.57,2.13,zz],[.50,2.37,zz],co);limb([.42,1.07,zz+side*.041],[.49,2.04,zz+side*.027],.012,.013,a)}}else if(d==='spear'){let a=item(w)?.accent||'#c9b17c';limb([.40,.09,zz],[.47,2.04,zz],.061,.061,'#795b3f');for(let y of [.22,.72,.87,1.82,1.93])bodyMesh([[.425,y,zz,.038,.038],[.426,y+.028,zz,.039,.039]],a,8);for(let side of [-1,1]){let ridge=zz+side*.034;faceTri([.47,1.92,zz],[.36,2.08,zz],[.47,2.15,ridge],co);faceTri([.47,1.92,zz],[.58,2.08,zz],[.47,2.15,ridge],co);faceTri([.36,2.08,zz],[.47,2.15,ridge],[.47,2.47,zz],'#bac8c9');faceTri([.58,2.08,zz],[.47,2.15,ridge],[.47,2.47,zz],co)}}else if(d==='crossbow'){let a=item(w)?.accent||'#c8ac73';limb([.41,.60,zz],[.45,1.55,zz],.105,.074,'#80583a');limb([.43,.83,zz+.04],[.45,1.55,zz+.04],.045,.04,co);let pts=[[.12,1.36,zz],[.20,1.55,zz],[.45,1.48,zz],[.69,1.55,zz],[.80,1.36,zz]];for(let j=1;j<pts.length;j++)limb(pts[j-1],pts[j],.057,.05,co);limb(pts[0],[.45,1.06,zz+.025],.013,.013,'#e0cba1');limb(pts[4],[.45,1.06,zz+.025],.013,.013,'#e0cba1');gem(...rot([.45,1.48+bob,zz+.06]),.048,.06,.035,a,6);limb([.45,1.1,zz+.065],[.45,1.63,zz+.065],.018,.018,'#d7c6a4')}else if(d==='wand'){let a=item(w)?.accent||'#ddc6ef';limb([.4,.62,zz],[.46,1.45,zz],.049,.049,'#5f4359');for(let j=0;j<5;j++)limb([.39,.82+j*.11,zz-.025],[.46,.85+j*.11,zz+.025],.016,.016,a);gem(...rot([.46,1.49+bob,zz]),.07,.11,.07,co,8);for(let j of [-1,1])limb([.46+j*.06,1.40,zz],[.46+j*.055,1.53,zz],.023,.022,a)}else if(d==='longbow'){let pts=[[.4,.48,zz],[.65,.7,zz],[.75,1,zz],[.62,1.36,zz],[.37,1.54,zz]];for(let i=1;i<pts.length;i++)limb(pts[i-1],pts[i],.065,.065,co);limb(pts[0],pts[4],.014,.014,'#dfd0ac');if(item(w)?.relic65){let a=item(w).accent||'#c9b17c';for(let j of [1,3]){let p=pts[j];gem(...rot([p[0],p[1]+bob,p[2]]),.049,.06,.044,a,6)}limb([.716,.89,zz],[.718,1.10,zz],.08,.076,'#614a36');for(let j=0;j<4;j++)limb([.68,.90+j*.045,zz],[.754,.92+j*.045,zz],.012,.013,a)}}
else if(['staff','crystalstaff','halberd','scythe'].includes(d)){limb([.4,.10,zz],[.47,2.09,zz],.072,.072,d==='staff'?co:'#856442');if(d==='crystalstaff'){gem(...rot([.47,2.15+bob,zz]),.13,.19,.12,co,6);if(item(w)?.relic65){let a=item(w).accent||'#d6c6a1';for(let j=0;j<10;j++){let t=j*Math.PI/5,u=(j+1)*Math.PI/5;limb([.47+.16*Math.cos(t),2.15+.21*Math.sin(t),zz],[.47+.16*Math.cos(u),2.15+.21*Math.sin(u),zz],.024,.024,a)}for(let j of [-1,1])limb([.47,1.89,zz],[.47+j*.13,2.12,zz],.027,.023,a)}}else if(d==='halberd'){faceTri([.46,2.02,zz],[.65,1.96,zz],[.67,1.69,zz],co);faceTri([.46,2.08,zz],[.46,2.30,zz],[.53,2.12,zz],co)}else if(d==='scythe'){if(item(w)?.relic65){let a=item(w).accent||'#c7b481',p=[[.45,2.04,zz],[.63,2.13,zz],[.83,2.13,zz],[.98,2.03,zz],[1.04,1.90,zz]],q=[[.47,1.98,zz],[.63,2.03,zz],[.79,2.02,zz],[.93,1.96,zz],[1.04,1.90,zz]];for(let j=0;j<p.length-1;j++){f(p[j],p[j+1],q[j+1],q[j],co);limb(p[j],p[j+1],.017,.018,a)}gem(...rot([.47,2.045+bob,zz]),.067,.062,.047,a,6)}else f([.45,2.04,zz],[.85,2.12,zz],[1.00,1.95,zz],[.58,1.98,zz],co)}}
else if(d==='warhammer'){limb([.39,.58,zz],[.47,1.63,zz],.08,.08,'#805e3b');b(.47,1.55,zz,.35,.19,.17,co);b(.47,1.59,zz,.43,.105,.17,co);if(item(w)?.relic65){let a=item(w).accent||'#c7ac75';for(let s of [-1,1]){b(.47+s*.18,1.54,zz,.055,.20,.205,a);gem(...rot([.47+s*.16,1.65+bob,zz+.095]),.035,.035,.021,a,6)}for(let y of [.68,.86,1.39])bodyMesh([[.425,y,zz,.047,.046],[.427,y+.027,zz,.047,.046]],a,8)}}
else if(d==='whip'){let pts=[[.39,.75,zz],[.61,.52,zz],[.78,.30,zz+.05],[.91,.37,zz+.14],[.96,.54,zz+.12]];for(let i=1;i<pts.length;i++){limb(pts[i-1],pts[i],.043,.043,co);if(item(w)?.relic65){let a=item(w).accent||'#ba955c',p=pts[i];limb([p[0]-.012,p[1],p[2]],[p[0]+.021,p[1]+.045,p[2]],.025,.023,a)}}if(item(w)?.relic65)limb([.37,.68,zz],[.42,.84,zz],.068,.068,'#584235')}
else{let top=d==='dagger'?1.29:1.94;limb([.39,.67,zz],[.43,.93,zz],.08,.08,'#795b33');limb([.27,.91,zz],[.59,.98,zz],.065,.065,'#aa8c50');if(d==='cutlass'){let pts=[[.43,.96,zz],[.54,1.27,zz],[.64,1.60,zz],[.58,1.93,zz]];for(let i=1;i<pts.length;i++)limb(pts[i-1],pts[i],.135,.05,co);faceTri([.51,1.86,zz],[.65,1.93,zz],[.52,2.05,zz],co)}else{
  const half=d==='dagger'?.041:.052,base=.43,tip=.52,edge=top-.10;
  for(const side of [-1,1]){
    const ridge=zz+side*.025;
    f([base-half,.96,zz],[base,.96,ridge],[tip,edge,ridge],[tip-half*.58,edge,zz],co);
    f([base,.96,ridge],[base+half,.96,zz],[tip+half*.58,edge,zz],[tip,edge,ridge],d==='sword'&&w==='Bronze sword'?'#c49466':co);
    faceTri([tip-half*.58,edge,zz],[tip,edge,ridge],[tip+.015,top+.055,zz],co);
    faceTri([tip,edge,ridge],[tip+half*.58,edge,zz],[tip+.015,top+.055,zz],co);
  }
}}
if(item(w)?.relic65&&['sword','dagger','cutlass'].includes(d)){let i=item(w),a=i.accent||'#c7aa72',top=d==='dagger'?1.22:1.75;gem(...rot([.425,.955+bob,zz+.035]),.043,.045,.02,a,6);for(let j=0;j<3;j++)limb([.385,.70+j*.055,zz],[.447,.72+j*.055,zz],.012,.012,a);if(i.enhancement&&d!=='cutlass')for(let side of [-1,1])for(let j=0;j<i.enhancement*2;j++){let y=1.03+j*(top-1.03)/(i.enhancement*2),x=.43+(y-1.03)*.09;limb([x-.018,y,zz+side*.029],[x+.017,y+.026,zz+side*.029],.008,.008,a)}}
}
mesh.endPart?.('weapon');mesh.beginPart?.('shield');
if(shieldDesign==='roundshield'){
  const swing=Math.sin(phase)*amp*.45, zz=.28+swing, rx=.222,ry=.246;
  const point=(x,y,depth=0)=>[-.475+x,.888+y,zz+x*.26+depth];
  const planks=['#99714b','#896441','#a67a50','#946d47','#9f754c'];
  for(let j=0;j<20;j++){
    const t=j*Math.PI/10,u=(j+1)*Math.PI/10,x=rx*Math.cos(t),y=ry*Math.sin(t);
    const xx=rx*Math.cos(u),yy=ry*Math.sin(u);
    f(point(x,y),point(xx,yy),point(xx*.90,yy*.90,.012),point(x*.90,y*.90,.012),'#a48b66');
  }
  for(let j=0;j<20;j++){
    const a=j*Math.PI/20,b=(j+1)*Math.PI/20;
    const x=rx*.915*Math.cos(a),xx=rx*.915*Math.cos(b),y=ry*.915*Math.sin(a),yy=ry*.915*Math.sin(b);
    f(point(x,y,.009),point(xx,yy,.009),point(xx,-yy,.009),point(x,-y,.009),planks[Math.floor(j/4)]);
  }
  roundMesh(...rot([-.475,.888+bob,zz+.022]),.065,.067,.036,'#927e67',12,6,heading);
}else if(S.equip.shield){let s=k('shield','#83623a'),p=Math.sin(phase)*amp*.45,zz=.28+p,pts=shieldDesign==='roundshield'?Array.from({length:10},(_,i)=>[-.50+.245*Math.cos(i*6.283/10),.88+.29*Math.sin(i*6.283/10),zz]):shieldDesign==='towershield'?[[-.73,1.36,zz],[-.27,1.36,zz],[-.26,.66,zz],[-.50,.51,zz],[-.74,.66,zz]]:[[-.71,1.22,zz],[-.31,1.22,zz],[-.26,.78,zz],[-.50,.49,zz],[-.74,.78,zz]];
let v=pts.map(q=>rot([q[0],q[1]+bob,q[2]])),center=rot([-.5,.90+bob,.38+p]);for(let i=0;i<v.length;i++){tri(v[i],v[(i+1)%v.length],center,s,i%2?.84:1.08);beam(v[i],v[(i+1)%v.length],.035,.035,'#b29a6e')}gem(...center,.065,.07,.045,'#b39a63',5);if(shieldDesign==='towershield')limb([-.50,.65,zz+.11],[-.50,1.28,zz+.11],.06,.045,'#bca779');let i=item(S.equip.shield);if(i?.relic65){let a=i.accent||'#d4b989';for(let side of [-1,1]){limb([-.50,.98,zz+.115],[-.50+side*.12,1.10,zz+.08],.018,.019,a);limb([-.50,.82,zz+.115],[-.50+side*.12,.72,zz+.08],.018,.019,a)}gem(...rot([-.50,.90+bob,zz+.146]),.046,.058,.027,a,8)}}
mesh.endPart?.('shield');mesh.beginPart?.('tool');
if(S.equip.tool){let co=k('tool','#a08d61'),a=[-.18,.66,-.19],b1=[.27,1.47,-.24];
 if(['axe','pick','hammer','rod'].includes(toolDesign)){limb(a,b1,.055,.055,'#89643f');if(toolDesign==='axe')f([.17,1.31,-.27],[.27,1.47,-.27],[.45,1.45,-.28],[.43,1.24,-.28],co);else if(toolDesign==='pick')limb([.08,1.52,-.25],[.47,1.35,-.25],.075,.055,co);else if(toolDesign==='hammer')b(.27,1.40,-.25,.23,.13,.12,co);else limb(b1,[.43,1.82,-.24],.035,.035,co)}
 else {let x=.25,y=.87,z=-.13;
 if(toolDesign==='book'){b(x,y-.10,z,.17,.21,.08,co);b(x,y-.087,z-.044,.138,.184,.023,'#dfd0aa');b(x,y-.10,z+.045,.175,.21,.018,'#806446');limb([x-.054,y-.065,z-.060],[x+.054,y-.065,z-.060],.014,.011,'#bda36d')}
 else if(toolDesign==='quill'){limb([x-.07,y-.10,z],[x+.06,y+.10,z],.017,.017,'#9b7955');faceTri([x-.025,y-.035,z-.018],[x+.13,y+.11,z-.018],[x+.033,y+.13,z-.018],co);faceTri([x-.025,y-.035,z-.018],[x+.014,y+.12,z-.018],[x+.033,y+.13,z-.018],co)}
 else if(toolDesign==='spoon'){limb([x-.028,y-.095,z],[x+.024,y+.065,z],.023,.024,'#94744d');roundMesh(...rot([x+.030,y+.077+bob,z]),.048,.065,.019,co,10,5,heading)}
 else if(toolDesign==='dagger'){limb([x,y-.09,z],[x,y-.023,z],.035,.033,'#785837');limb([x-.041,y-.018,z],[x+.041,y-.018,z],.025,.025,'#baa06a');faceTri([x-.027,y-.012,z],[x+.027,y-.012,z],[x,y+.12,z],co);faceTri([x,y+.12,z],[x+.027,y-.012,z],[x,y-.012,z-.014],co)}
 else if(toolDesign==='shears'){for(let side of [-1,1]){limb([x,y-.028,z],[x+side*.046,y+.10,z],.025,.015,co);let cx=x+side*.038,cy=y-.052;for(let i=0;i<10;i++){let a=i*Math.PI/5,b=(i+1)*Math.PI/5;limb([cx+.024*Math.cos(a),cy+.035*Math.sin(a),z],[cx+.024*Math.cos(b),cy+.035*Math.sin(b),z],.015,.014,'#97754f')}}}
 else if(toolDesign==='mortar'){bodyMesh([[x,y-.083,z,.045,.045],[x,y-.065,z,.066,.061],[x,y+.016,z,.076,.070],[x,y+.035,z,.073,.068]],co,12);limb([x-.012,y-.008,z],[x+.062,y+.10,z-.01],.026,.026,'#907752')}
 else if(toolDesign==='lens'||toolDesign==='compass'){let yy=y+.024,rr=.066;for(let i=0;i<16;i++){let a=i*Math.PI/8,b=(i+1)*Math.PI/8;limb([x+rr*Math.cos(a),yy+rr*Math.sin(a),z],[x+rr*Math.cos(b),yy+rr*Math.sin(b),z],.019,.018,co)}gem(...rot([x,yy+bob,z]),.055,.055,.014,toolDesign==='lens'?'#86aeb7':'#d1c399',12);if(toolDesign==='lens')limb([x,yy-.06,z],[x-.03,y-.11,z],.024,.022,'#94744d');else limb([x-.015,yy-.025,z-.018],[x+.015,yy+.034,z-.018],.014,.012,'#ad5148')}
 else if(toolDesign==='lantern'){b(x,y-.085,z,.115,.027,.10,co);b(x,y+.059,z,.12,.028,.105,co);b(x,y-.057,z,.087,.113,.078,'#e1bd73');for(let dx of [-.045,.045])for(let dz of [-.04,.04])limb([x+dx,y-.067,z+dz],[x+dx,y+.07,z+dz],.012,.012,co);limb([x-.025,y+.083,z],[x+.025,y+.083,z],.019,.018,'#9d8764')}
 else b(x,y-.08,z,.12,.16,.09,co);
 }}
mesh.endPart?.('tool');mesh.beginPart?.('ammo');
if(S.equip.ammo){let co=k('ammo','#8e6e45');limb([-.15,.86,-.29],[-.30,1.48,-.29],.17,.18,co);for(let i=0;i<3;i++)limb([-.25+i*.06,1.35,-.28],[-.31+i*.06,1.75,-.29],.022,.022,'#c7b084')}
mesh.endPart?.('ammo');mesh.beginPart?.('ring');
if(S.equip.ring){let p=-Math.sin(phase)*amp*.45;b(.39,.714,.19+p,.055,.025,.02,k('ring','#c2ad68'))}

mesh.endPart?.('ring');
// Contact shadow on the ground, generated each frame.
if(mesh.projectedShadow)return;
let y=ground+.025;for(let i=0;i<16;i++){let a=i*Math.PI/8,b=(i+1)*Math.PI/8;tri([pos.x+.12,y,pos.z-.08],[pos.x+.12+.43*Math.cos(a),y,pos.z-.08+.25*Math.sin(a)],[pos.x+.12+.43*Math.cos(b),y,pos.z-.08+.25*Math.sin(b)],'#42532b',1,false)}
}
