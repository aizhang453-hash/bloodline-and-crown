// node tools/atlas_map.cjs ne_50m_land.shp persia
// Natural Earth 1:50m 公开海岸线。仅用作陆地遮罩，郡界按城址和起伏生成，游戏示意。
// 各分区本地从 1 编号，游戏载入时连同群岛统一编号。蓝色 128 标明远方的陆地。
const fs=require("node:fs"),path=require("node:path"),z=require("node:zlib")
const land=fs.readFileSync(process.argv[2])
const root=path.join(__dirname,"../data/atlas")
for(const id of process.argv.slice(3)) build(id)

function build(id){
 const cfg=JSON.parse(fs.readFileSync(path.join(root,id+".json")))
 const [west,south,east,north]=cfg.bounds
 const sx=111.195*Math.cos((south+north)*Math.PI/360)/cfg.km, sy=111.195/cfg.km
 const width=Math.ceil((east-west)*sx),height=Math.ceil((north-south)*sy)
 const project=([x,y])=>[Math.round((x-west)*sx),Math.round((north-y)*sy)]
 const mask=new Uint8Array(width*height),field=new Uint16Array(mask.length)
 function paint(ring,k){
  const rows=[]
  let [a,b]=ring.at(-1)
  for(const [x,y] of ring){
   for(let j=Math.max(0,Math.min(y,b));j<Math.min(height,Math.max(y,b));j++)
    (rows[j]??=[]).push(Math.round(x+(a-x)*(j+0.5-y)/(b-y)))
   a=x;b=y
  }
  rows.forEach((row,y)=>{
   row.sort((a,b)=>a-b)
   for(let i=0;i<row.length-1;i+=2){
    for(let x=Math.max(0,row[i]);x<Math.min(width,row[i+1]);x++){
     if(k===1)mask[y*width+x]^=1
     else mask[y*width+x]|=k
    }
   }
  })
 }
 let pos=100
 while(pos<land.length){
  const len=land.readInt32BE(pos+4)*2,rec=land.subarray(pos+8,pos+8+len)
  pos+=len+8
  if(rec.readInt32LE(0)!==5||rec.readDoubleLE(20)<west||rec.readDoubleLE(4)>east||rec.readDoubleLE(28)<south||rec.readDoubleLE(12)>north)continue
  const n=rec.readInt32LE(36),m=rec.readInt32LE(40),first=44+4*n
  for(let i=0;i<n;i++){
   const last=i+1===n?m:rec.readInt32LE(48+4*i)
   const ring=[]
   for(let j=rec.readInt32LE(44+i*4);j<last;j++)ring.push(project([rec.readDoubleLE(first+j*16),rec.readDoubleLE(first+j*16+8)]))
   paint(ring,1)
  }
 }
 paint(cfg.cut.map(project),2)
 const towns=cfg.towns.map(([name,_,lon,lat],i)=>{
  const seat=project([lon,lat])
  let pos=seat
  for(let d=0;mask[pos[1]*width+pos[0]]!==3;d++){
   if(d>32)throw Error("陆地范围外 "+name+" "+seat)
   outer:for(let x=-d;x<=d;x++) for(let y=-d;y<=d;y++){
    if(mask[(seat[1]+y)*width+seat[0]+x]===3){pos=[seat[0]+x,seat[1]+y];break outer}
   }
  }
  return {id:name,index:i+1,seat:pos,n:0,sx:0,sy:0,minX:width,minY:height,maxX:0,maxY:0,adj:new Set,coastal:false}
 })
 for(let y=0;y<height;y++)for(let x=0;x<width;x++){
  const u=y*width+x
  if(mask[u]!==3)continue
  const px=x+10*Math.sin(y*.059+x*.017)+5*Math.sin(y*.13)+2*Math.cos(y*.39+x*.08)
  const py=y+9*Math.cos(x*.043-y*.02)+4*Math.sin(x*.15)+2*Math.cos(x*.29+y*.11)
  let at=0,score=Infinity
  for(let j=0;j<towns.length;j++){
   const seat=towns[j].seat,v=(px-seat[0])**2+(py-seat[1])**2
   if(v<score){at=j;score=v}
  }
  const c=towns[at]
  field[u]=at+1
  c.n++;c.sx+=x;c.sy+=y;c.minX=Math.min(x,c.minX);c.minY=Math.min(y,c.minY);c.maxX=Math.max(x,c.maxX);c.maxY=Math.max(y,c.maxY)
  for(const other of [u-1,u-width]){
   if(field[other]&&field[other]!==at+1){
    const q=towns[field[other]-1]; q.adj.add(c.id);c.adj.add(q.id)
   }
  }
  if([u-1,u+1,u-width,u+width].some(k=>mask[k]===2))c.coastal=true
 }
 const counties=towns.map(c=>{
  if(!c.n||field[c.seat[1]*width+c.seat[0]]!==c.index)throw Error("城址错误 "+c.id)
  const center=[Math.round(c.sx/c.n),Math.round(c.sy/c.n)]
  return {id:c.id,index:c.index,seat:c.seat,center:field[center[1]*width+center[0]]===c.index?center:c.seat,
   area_km2:Math.round(c.n*cfg.km**2),rect:[c.minX,c.minY,c.maxX-c.minX+1,c.maxY-c.minY+1],neighbors:[...c.adj],coastal:c.coastal}
 })
 const rivers=(cfg.rivers||[]).map(line=>line.map(project))
 fs.writeFileSync(path.join(root,id+"_map.json"),JSON.stringify({width,height,counties,rivers})+"\n")
 const u32=n=>{const b=Buffer.alloc(4);b.writeUInt32BE(n);return b}
 const chunk=(kind,b)=>{const d=Buffer.concat([Buffer.from(kind),b]);return Buffer.concat([u32(b.length),d,u32(z.crc32(d))])}
 const raw=Buffer.alloc((width*3+1)*height)
 for(let i=0;i<field.length;i++){
  const j=3*i+Math.floor(i/width)+1
  raw[j]=field[i]>>8;raw[j+1]=field[i]&255;raw[j+2]=mask[i]===1?128:0
 }
 fs.writeFileSync(path.join(root,id+".png"),Buffer.concat([Buffer.from("89504e470d0a1a0a","hex"),chunk("IHDR",Buffer.concat([u32(width),u32(height),Buffer.from([8,2,0,0,0])])),chunk("IDAT",z.deflateSync(raw,{level:9})),chunk("IEND",Buffer.alloc(0))]))
 console.log(id,width,height,counties.length)
}
