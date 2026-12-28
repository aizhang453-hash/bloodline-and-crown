// node tools/detail_map.cjs 源数据目录 [west persia steppe orient]
// 输出到 detail 目录。旧存档仍用原来的图。在自然地形上模拟郡界，不代表真实政区界线。
const fs = require("node:fs"), path = require("node:path"), z = require("node:zlib")
const base = path.join(__dirname, "../data"), dest = path.join(base, "atlas/detail")
const src = file => fs.readFileSync(path.join(process.argv[2], file))
const read = file => JSON.parse(fs.readFileSync(path.join(base, file+".json")))
const shade = src("SR_50M.gray")
if (shade.length !== 10800*5400) throw Error("缺少 50M 地形栅格")
const sheets = process.argv.slice(3)
for (const key of sheets.length ? sheets : ["west","persia","steppe","orient"]) build(key)

function build(key) {
 const extra=read("atlas/detail/"+key), western=key==="west"
 const g=western ? read("generated/map") : read("atlas/"+key)
 const cfg=western ? null : {...g,...extra}, km=western ? g.km_per_px : cfg.km
 const [west,south,east,north] = western ? [-12,49,3,61] : cfg.bounds
 const sx=111.195*Math.cos((south+north)*Math.PI/360)/km, sy=111.195/km
 const width=western ? g.width : Math.ceil((east-west)*sx), height=western ? g.height : Math.ceil((north-south)*sy)
 const N=width*height, rad=Math.PI/180
 const project=([lon,lat])=>{
  if(!western) return [Math.round((lon-west)*sx),Math.round((north-lat)*sy)]
  const dl=(lon+4)*rad, p=lat*rad, b=Math.cos(p)*Math.sin(dl)
  return [Math.floor((3185.5*Math.log((1+b)/(1-b))-g.projection.x0_km)/km)+g.mainland_offset[0],
   Math.floor((-6371*(Math.atan2(Math.tan(p),Math.cos(dl))-55*rad)-g.projection.y0_km)/km)+g.mainland_offset[1]]
 }
 const mask=new Uint8Array(N), field=new Uint16Array(N), blue=new Uint8Array(N), friction=new Uint8Array(N)
 const seed=[], rivers=[], shore=new Uint8Array(N)
 const locked=western ? new Uint16Array(N) : null
 const oldCount=western ? g.counties.length-3 : g.towns.length
 const inside=(x,y)=>x>=0 && y>=0 && x<width && y<height
 // Natural Earth SHP 坐标系为 WGS84。按图框筛选、逐环投影，分段保留河流。
 function shapes(layer,callback) {
  const shp=src(layer+".shp"), db=layer.includes("rivers")?src(layer+".dbf"):null
  let pos=100, index=-1
  while(pos<shp.length){
   const len=shp.readUInt32BE(pos+4)*2,r=shp.subarray(pos+8,pos+8+len)
   index++;pos+=len+8
   if(![3,5].includes(r.readInt32LE(0))||r.readDoubleLE(20)<west||r.readDoubleLE(4)>east||r.readDoubleLE(28)<south||r.readDoubleLE(12)>north)continue
   let rank=0
   if(db){
    const k=db.readUInt16LE(8)+index*db.readUInt16LE(10)+27
    rank=Number(db.toString("ascii",k,k+2))
    if(rank>9)continue
   }
   const n=r.readInt32LE(36),m=r.readInt32LE(40),first=44+4*n
   for(let i=0;i<n;i++){
    const last=i+1===n?m:r.readInt32LE(48+4*i), ring=[]
    for(let j=r.readInt32LE(44+i*4);j<last;j++)ring.push(project([r.readDoubleLE(first+j*16),r.readDoubleLE(first+j*16+8)]))
    callback(ring,rank)
   }
  }
 }
 function paint(ring,flag){
  const rows=[]
  let [a,b]=ring.at(-1)
  for(const [x,y] of ring){
   for(let j=Math.max(0,Math.min(y,b));j<Math.min(height,Math.max(y,b));j++)
    (rows[j]??=[]).push(Math.round(x+(a-x)*(j+0.5-y)/(b-y)))
   a=x;b=y
  }
  rows.forEach((row,y)=>{
   row.sort((a,b)=>a-b)
   for(let i=0;i<row.length-1;i+=2)
    for(let x=Math.max(0,row[i]);x<Math.min(width,row[i+1]);x++)mask[y*width+x]^=flag
  })
 }
 if(western){
  // 西区复用旧海岸、冰盖和每块原郡的边缘，新增城址只能分割所在原郡。
  const png=fs.readFileSync(path.join(base,"generated/provinces.png"))
  const raw=z.inflateSync(png.subarray(41,41+png.readUInt32BE(33)))
  if(raw.length!==N*3+height)throw Error("请使用 make_map.py 原图")
  for(let y=0;y<height;y++){
   if(raw[y*(width*3+1)]!==0)throw Error("原图过滤方式不符")
   for(let x=0;x<width;x++){
    const u=y*width+x, j=3*u+y+1, id=raw.readUInt16BE(j)
    mask[u]=id?3:2; blue[u]=raw[j+2]
    if(id>oldCount)field[u]=id+extra.towns.length
    else locked[u]=id
   }
  }
  for(const c of g.counties.slice(0,oldCount))seed.push([c.id,c.seat.map(Math.floor)])
 }else{
  shapes("ne_10m_land",r=>paint(r,1))
  paint(cfg.cut.map(project),2)
  shapes("ne_50m_lakes",r=>paint(r,4))
  for(let u=0;u<N;u++){
   if(mask[u]&4)mask[u]=6 // 内陆湖不是海港
   if(mask[u]===1)blue[u]=128
  }
  for(const row of g.towns)seed.push([row[0],project(row.slice(2))])
 }
 for(const row of extra.towns)seed.push([row[0],project(row.slice(2))])
 if(western)for(const c of g.counties.slice(oldCount))seed.push([c.id,c.seat.map(Math.floor)])
 const taken=new Set()
 const towns=seed.map(([id,[x,y]],i)=>{
  let best=Infinity, seat=null
  for(let d=0;d*d<=best && d<=38;d++){
   for(let dx=-d;dx<=d;dx++)for(let dy=-d;dy<=d;dy++){
    if(Math.max(Math.abs(dx),Math.abs(dy))!==d||!inside(x+dx,y+dy))continue
    const u=(y+dy)*width+x+dx,l=dx*dx+dy*dy
    if(mask[u]===3 && l<best && !taken.has(u)){best=l;seat=[x+dx,y+dy]}
   }
  }
  if(!seat)throw Error("陆地范围外 "+key+" "+id+" "+x+","+y)
  if(best>9)console.log(id,"移至岸边",Math.round(Math.sqrt(best)*km),"km")
  const u=seat[1]*width+seat[0]
  taken.add(u)
  const parent=western && i>=oldCount && i<oldCount+extra.towns.length ? g.counties[locked[u]-1].id : ""
  return {id,index:i+1,seat,n:0,sx:0,sy:0,minX:width,minY:height,maxX:0,maxY:0,adj:new Set(),coastal:false,parent}
 })
 // 逐点采样山影。保留蓝通道的海洋、冰盖和图外标记。
 for(let y=0;y<height;y++)for(let x=0;x<width;x++){
  const u=y*width+x
  if((mask[u]!==3 && mask[u]!==1) || (western && !locked[u]))continue
  let lon,lat
  if(western){
   const a=((x-g.mainland_offset[0])*km+g.projection.x0_km)/6371
   const b=55*rad-((y-g.mainland_offset[1])*km+g.projection.y0_km)/6371
   lon=Math.atan2(Math.sinh(a),Math.cos(b))/rad-4
   lat=Math.asin(Math.sin(b)/Math.cosh(a))/rad
  }else{lon=x/sx+west;lat=north-y/sy}
  const xx=(lon+180)*30-0.5,yy=(90-lat)*30-0.5,l=Math.floor(xx),m=Math.floor(yy)
  const dx=xx-l,dy=yy-m,h=l+m*10800
  const tone=(1-dy)*((1-dx)*shade[h]+dx*shade[h+1])+dy*((1-dx)*shade[h+10800]+dx*shade[h+10801])
  if(mask[u]===1){blue[u]=Math.min(196,Math.max(70,Math.round(128+tone-206)));continue}
  blue[u]=Math.min(245,Math.max(1,Math.round(128+1.7*(tone-206))))
  friction[u]=Math.min(26,Math.round(Math.abs(tone-206)*.33))+
   Math.round(3+Math.sin(x*.07+y*.04)+Math.cos(x*.037-y*.081)+Math.sin(x*.29+y*.22))
 }
 shapes("ne_10m_rivers_lake_centerlines",(line,rank)=>{
  let pts=[], length=0
  function finish(){
   if(length>=(western?12:8))rivers.push([rank,pts])
   pts=[];length=0
  }
  for(let j=1;j<line.length;j++){
   let [a,b]=line[j-1], [x,y]=line[j],count=Math.max(Math.abs(x-a),Math.abs(y-b))
   for(let s=1;s<=count;s++){
    const tx=Math.round(a+(x-a)*s/count),ty=Math.round(b+(y-b)*s/count),u=ty*width+tx
    if(!inside(tx,ty)||mask[u]!==3){finish();continue}
    if(shore[u]===0 && rank<=8){friction[u]+=Math.max(5,28-rank*3);shore[u]=1}
    if(s===count||!pts.length||s%5===0){
     if(pts.length)length+=Math.hypot(pts.at(-1)[0]-tx,pts.at(-1)[1]-ty)
     pts.push([tx,ty])
    }
   }
  }
  finish()
 })
 // 多源最短路，按山地与河道增加代价。禁止穿过海峡或从对角穿过水面。
 const cost=new Int32Array(N).fill(0x7fffffff), buckets=[[]]
 for(const c of towns){
  let u=c.seat[1]*width+c.seat[0]
  cost[u]=0;field[u]=c.index
  buckets[0].push(u)
 }
 const shifts=[-1,1,-width,width,-width-1,-width+1,width-1,width+1]
 for(let d=0;d<buckets.length;d++){
  const queue=buckets[d]
  if(!queue)continue
  for(let u of queue){
   if(cost[u]!==d)continue
   for(let k=0;k<8;k++){
    const v=u+shifts[k]
    if(mask[v]!==3||cost[v]<=d+9||(western&&locked[u]!==locked[v]))continue
    if(k>=4){
     const p=u+(k%2?1:-1),q=u+(k<6?-width:width)
     if(mask[p]!==3||mask[q]!==3||(western&&(locked[u]!==locked[p]||locked[u]!==locked[q])))continue
    }
    const next=d+(k>=4?14:10)+friction[v]
    if(next<cost[v]){
     cost[v]=next;field[v]=field[u]
     ;(buckets[next]??=[]).push(v)
    }
   }
  }
  buckets[d]=null
 }
 // 无城海岛整个归最近的驻地。旧区飞地留在原郡。
 for(let u=0;u<N;u++)if(mask[u]===3&&!field[u]){
  if(western){field[u]=locked[u];continue}
  let nearest=Infinity, owner=0
  for(const c of towns){
   const d=(c.seat[0]-u%width)**2+(c.seat[1]-Math.floor(u/width))**2
   if(d<nearest){nearest=d;owner=c.index}
  }
  const queue=[u]
  field[u]=owner
  for(let i=0;i<queue.length;i++)for(let k=0;k<4;k++){
   const v=queue[i]+shifts[k]
   if(mask[v]===3&&!field[v]){field[v]=owner;queue.push(v)}
  }
 }
 for(let y=0;y<height;y++)for(let x=0;x<width;x++){
  const u=y*width+x, id=field[u]
  if(!id)continue
  const c=towns[id-1]
  c.n++;c.sx+=x;c.sy+=y;c.minX=Math.min(x,c.minX);c.minY=Math.min(y,c.minY);c.maxX=Math.max(x,c.maxX);c.maxY=Math.max(y,c.maxY)
  for(let k=0;k<4;k++){
   const v=u+shifts[k]
   if(mask[v]===2)c.coastal=true
   if(field[v]&&field[v]!==id)c.adj.add(towns[field[v]-1].id)
  }
 }
 const counties=towns.map(c=>{
  if(!c.n||field[c.seat[1]*width+c.seat[0]]!==c.index)throw Error("城址冲突 "+c.id)
  const center=[Math.round(c.sx/c.n),Math.round(c.sy/c.n)]
  const retained=western && c.index>oldCount+extra.towns.length
  const original=retained?g.counties[c.index-extra.towns.length-1]:null
  return {id:c.id,index:c.index,seat:c.seat,center:field[center[1]*width+center[0]]===c.index?center:c.seat,
   area_km2:original?.area_km2??Math.round(c.n*km**2), rect:[c.minX,c.minY,c.maxX-c.minX+1,c.maxY-c.minY+1],
   neighbors:[...c.adj],coastal:original?.coastal??c.coastal,...(c.parent?{parent:c.parent}:{})}
 })
 fs.writeFileSync(path.join(dest,key+"_map.json"),JSON.stringify({width,height,counties,rivers})+"\n")
 const u32=n=>{const b=Buffer.alloc(4);b.writeUInt32BE(n);return b}
 const chunk=(kind,b)=>{const d=Buffer.concat([Buffer.from(kind),b]);return Buffer.concat([u32(b.length),d,u32(z.crc32(d))])}
 const raw=Buffer.alloc((width*3+1)*height)
 for(let i=0;i<field.length;i++){
  const j=3*i+Math.floor(i/width)+1
  raw[j]=field[i]>>8;raw[j+1]=field[i]&255;raw[j+2]=blue[i]
 }
 fs.writeFileSync(path.join(dest,key+".png"),Buffer.concat([Buffer.from("89504e470d0a1a0a","hex"),chunk("IHDR",Buffer.concat([u32(width),u32(height),Buffer.from([8,2,0,0,0])])),chunk("IDAT",z.deflateSync(raw,{level:9})),chunk("IEND",Buffer.alloc(0))]))
 console.log(key,width,height,counties.length,"河段",rivers.length,"最小面积",Math.min(...counties.map(c=>c.area_km2)))
}
