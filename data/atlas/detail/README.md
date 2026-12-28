# v1.35 四区地图

在 867 年新局按 Ctrl+F，输入地名、辖区、国名或领主姓名。按上下键选中结果，回车前往，Esc 关闭。开局选人和游戏中都能使用。

| 地区 | 上一版 | 新开局 | 增加 |
|---|---:|---:|---:|
| 群岛与北大西洋 | 131 | 231 | 100 |
| 波斯与两河 | 29 | 121 | 92 |
| 草原 | 26 | 107 | 81 |
| 东亚与东南亚 | 48 | 281 | 233 |
| 合计 | 234 | 740 | 506 |

东亚与东南亚包括唐境 150 地、日本 68 地、新罗 19 地、南诏和真腊各 16 地、渤海 12 地。游戏保留 43 个开局政权。同一页所涵盖的政治关系、地方分权和族群分布都经过简化。冰岛和格陵兰的定居点依本局规则另行加入，两处都出现后共有 742 地。

## 怎样读图

- 每个地点是一块可管理的领地。地点可能是州治、港口、修院、山谷或季节性牧场。有些地方用后世通行的地名标示位置，不能据此推定 867 年已有同名城市或同级官署。
- 群岛按旧郡范围细分。其余三页按代表地点出发，沿陆地向外分配像素。山影的起伏和穿越河道都会增加划界时的距离代价。没有驻地的小岛整体归入较近的一地。实际游戏中的行军仍按郡界、地形、道路和航线结算。
- 海岸、河道与湖面使用现代自然地理数据，局部按地图分辨率吸附到陆地。对咸海、河口、冲积平原和小岛尤其要考虑与中世纪的差异。山影仅表现明暗起伏。图外的暗色陆地暂时不能选，跨区仍通过长途路线往来。
- 划界、人口规模、路程天数、当地领主和精确控制范围包含游戏推定。未逐条复原 867 年的行政边界。新增地名不会自动生成对应的历史年表、文化传统或发明。

## 地名参考和原始地理资料

群岛地名可查 [Electronic Sawyer 的文书索引](https://esawyer.lib.cam.ac.uk/browse/index.html) 和 [苏格兰历史环境局的阿伯莱姆诺石刻介绍](https://www.historicenvironment.scot/visit/all/aberlemno-sculptured-stones/history-and-stories/)。波斯和七河地名参考 [伊朗百科的尼沙普尔历史地理条目](https://www.iranicaonline.org/articles/nishapur-i/) 和 [联合国教科文组织的长安至天山廊道资料](https://whc.unesco.org/en/list/1442)。

东亚可对照 [中国历史地理信息系统 CHGIS](https://gis.harvard.edu/china-historical-gis)、[日本旧国与旧郡资料](https://geoshape.ex.nii.ac.jp/kg/) 和 [韩国国史编纂委员会的统一新罗资料](https://contents.history.go.kr/front/ta/view.do?levelId=ta_e42_0020_0020_0030)。真腊部分地区参考 [三波坡雷古遗址资料](https://whc.unesco.org/document/155671)。这些链接提供历史地名与地域背景，精确坐标、逐地归属及郡界未经逐项考证。

自然地理图层来自 [Natural Earth 公版矢量与栅格资料](https://www.naturalearthdata.com/about/terms-of-use/)。复用群岛旧图时保留其原始海岸和冰盖。生成器无需联网。运行游戏只需要已生成的地图文件。

## 重新生成

使用 Node.js 26 和 Windows PowerShell。把下列压缩包解压到同一个临时目录，保留 SHP、DBF 和 TIF 文件。以下命令在仓库根目录执行。

- [10m 陆地](https://naturalearth.s3.amazonaws.com/10m_physical/ne_10m_land.zip)
- [10m 河道](https://naturalearth.s3.amazonaws.com/10m_physical/ne_10m_rivers_lake_centerlines.zip)
- [50m 湖泊](https://naturalearth.s3.amazonaws.com/50m_physical/ne_50m_lakes.zip)
- [50m 山影](https://naturalearth.s3.amazonaws.com/50m_raster/SR_50M.zip)

```powershell
.\tools\relief.ps1 -Source C:\maps\naturalearth
node tools/detail_map.cjs C:\maps\naturalearth
godot --headless --import
godot --headless -s tests/tools/run_part.gd -- detail_map:0/1
```

四个分区的同名 JSON 保存增量数据。每个地点依次记录编号、名称、经纬度、辖区、初始势力序号、地形和聚落规模。群岛第 5 项留空，由原郡像素决定所属辖区及势力。其余分区先读上一级原图的城址，再追加本目录的地点。`districts` 调整既有城址的辖区，`routes` 逐条记录两端、天数和是否乘船。

程序写入各区的 PNG 与 `*_map.json`，不会覆盖原版地图。红绿通道编码本地领地编号，蓝通道在可玩区域存山影，在空白区域区分水面、图外陆地与冰盖。读档时缺少 `atlas_version` 表示旧图。新图的版本值为 1。已经发布的地图编号不可随意重排。
