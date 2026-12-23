extends RefCounted
## ID = index, never reorder (save file). The last two columns describe
## the centre and half extents of the pictured feature in world metres.
## Measurements refer to visible landmarks, never to the observer.
const PLACES=[
	["01-east.png","吉林大学东门","从这四个字开始，往里走。",Vector3(-1378.94,1.,-1227.74),Vector3(6.8,.89,1.2),.968],
	["02-tang.png","唐敖庆楼","在玻璃上找一小块晴空。",Vector3(-1146,21,-897),Vector3(43,19.8,18),-.60],
	["03-qing.png","清湖题名石","总有人在这里等灯亮。",Vector3(69.49,1.05,-781.35),Vector3(.56,1.,.43),0.],
	["04-dxavenue.jpg","鼎新楼","抬头，旗帜和窗子都接住了光。",Vector3(0,28,-187),Vector3(44,19,10),0.],
	["05-cnfront.jpg","中心图书馆","数完台阶，刚好翻到下一页。",Vector3(-928,14,-1050),Vector3(33,11,15),-.60],
	["06-third.jpg","第三教学楼","从廊下穿过去，风也跟着去上课。",Vector3(-958,10,-1185),Vector3(24,9.,11),-.60],
	["07-jingxin.jpg","敬信楼","下了课，还想在红墙边多站一会儿。",Vector3(116,7,-824),Vector3(18,6.4,7),0.],
	["08-gymplaza.jpg","中心体育馆","屋檐划出一道长长的弧线。",Vector3(-446,14,-930),Vector3(36,12,15),0.],
	["09-yan18.jpg","晏湖","岸边的玻璃楼，在水里还有一座。",Vector3(-1414,13,-990),Vector3(64,12.5,18),-.60],
	["10-pengcheng.jpg","鹏程餐厅","今天也要和朋友好好吃一顿饭。",Vector3(-459,4.5,-763.1),Vector3(2.9,4.2,13),0.],
	["11-pavilion.jpg","清湖水榭","风把白帆撑在了岸上。",Vector3(95,3.7,-649),Vector3(6,2.9,6),0.],
	["12-northgate.jpg","北门","来去的人都在这里收住过脚步。",Vector3(-821.3,5,-593.4),Vector3(5,4.6,10),0.],
	["13-willow.jpg","鼎新南广场 · 环凳","绕树一圈，给迟到的朋友留个座。",Vector3(70.25,7.13,-415.8),Vector3(2.8,.73,2.8),0.],
	["14-lisiguang.jpg","李四光楼","日光顺着砖缝慢慢挪动。",Vector3(178,16.3,-483),Vector3(7,8.4,18),0.],
	["15-dong18.jpg","东荣大厦","把高高的楼尖留在云里。",Vector3(-1052.8,41,-1216.4),Vector3(25,22.,10),-.60],
	["16-yifu.jpg","逸夫教学楼","院子里，脚步声有一层回音。",Vector3(-889,8,-799),Vector3(9,7.,19),0.],
	["17-lab.jpg","麦克德尔米德实验室","想把这座小尖顶画在书角。",Vector3(-877,11,-714),Vector3(18,10.,16),0.],
	["18-mayaxis.jpg","五月花广场","花坛围成一个圆。",Vector3(-1067.8,.37,-1023.84),Vector3(15,.29,15),0.],
	["19-honghu.jpg","鸿鹄餐厅","门楣下，说好了明天还在这里见。",Vector3(-464.9,5,-688.94),Vector3(10.8,4.5,3),-.164],
	["20-bridgeside.jpg","清湖桥","桥这么短，走到对岸却花了整个下午。",Vector3(61.,1.26,-643.5),Vector3(9,.99,2.),0.]
]
# Only revealed after a successful exposure. Optional, outside the ending.
const EXTRAS=[
	[2,"等雪的人","冬季 · 雪落清湖",3,2,0.,24.],
	[1,"春日来信","春季 · 唐敖庆楼的晴朗清晨",0,0,5.,8.],
	[0,"归来","秋季 · 东门的斜阳",2,0,14.,18.5],
	[3,"听雨","夏季 · 鼎新楼前的雨",1,1,0.,24.]
]
