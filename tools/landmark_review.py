"""Package original Godot screenshots and an offline A/B viewer. Never fetch photos."""
from pathlib import Path
import json
import re
import shutil
import struct

ROOT = Path(__file__).resolve().parents[1]
SHOTS = ROOT / "qa/landmarks"
OUT = ROOT / "build/Landmark-Review"

# Link to the same sources as the written notes. No copies of reference images.
def source(doc, title):
    text = (ROOT / "references" / (doc + ".md")).read_text(encoding="utf-8")
    return re.search(r"\[" + re.escape(title) + r"\]\((https?://[^)]+)\)", text)[1]


def build():
    board = source("landmarks", "吉林大学后勤处的木栈道工程记录和施工照片")
    south = source("landmarks", "夏日湖岸照片")
    bank = source("landmarks", "校方秋景照片")
    gate = source("north", "董辰兴拍摄的北门全景")
    cafe = source("landmarks", "后勤服务集团 2026 年 10 月照片")
    jx = source("teaching", "吉林大学新闻网的秋景照片")
    li = source("lisiguang", "2024 年 Dawnw 拍摄的李四光楼")
    views = [
        ("northlake","北清湖 · 柳下","木板横铺，水侧的低栏顺着岸线转弯。",board),
        ("trail","北清湖 · 步道","按湖岸曲率分段，留出朝向白亭的接驳口。",board),
        ("lakewest","北清湖 · 栏杆","补入立柱、木帽、包边和栈板之间的接缝。",board),
        ("northover","北清湖 · 鸟瞰","环形木栈道沿北湖闭合，靠陆地一侧设七处出入口。",board),
        ("southlake","南清湖 · 石岸","保留芦苇和岸石，将原来的木平台改为石铺休憩区。",south),
        ("stone","南清湖 · 长椅","长椅与单车仍在原位，步道接入铺装区。",south),
        ("southbank","南清湖 · 弯道","红色步道沿水岸后退，给碎石和水生植物留出空间。",south),
        ("bridge","南清湖 · 望向白亭","从对岸看六角白亭和横跨水道的木桥。",bank),
        ("pavilion","两湖之间 · 白亭","以张拉膜面、斜撑与拉索替换旧亭。",bank),
        ("cove","两湖之间 · 清湖桥","木桥连通两岸，北湖经桥后跌水流向南湖。",bank),
        ("landing","两湖之间 · 岸上","步道衔接桥面，两端留出通行口。",bank),
        ("northroad","北门 · 修正路","校门移至外语楼附近，重建两侧门房和转入校园的车道。",gate),
        ("northgate","北门 · 题字","红褐色石塔采用斜顶，竖排金字沿用原有校名轮廓。",gate),
        ("foreign","外语楼 · 三穹顶","两翼在入口处折转，银色穹顶分出主次。",source("north","外语楼全景")),
        ("arches","外语楼 · 门廊","补入山花年份、方柱、成对拱窗与中庭玻璃。",source("north","冬季门厅正面")),
        ("jingxinwide","敬信楼 · 广场","露出原来被直墙挡住的红砖弧面，校正右侧折墙。",jx),
        ("jingxin","敬信楼 · 门厅","重排石材分缝、入口砖饰与二层转角窗。",jx),
        ("yifu","逸夫教学楼 · 西庭","修正庭院一侧的入口、窗洞分组与红陶铺地。",source("teaching","西侧庭院入口实拍")),
        ("yifusteps","逸夫教学楼 · 台阶","调整高窗、雨篷、嵌条及门扇的位置。",source("teaching","吉林大学后勤处的修缮前后对照")),
        ("chenyuan","晨园 · 月洞门","白墙开圆门和四扇漏窗，补上瓦脊、墙裙与匾额。",source("legacy","校园实拍月洞门")),
        ("cuiwen","萃文楼 · 广场","红砖翼楼向内折转，转角增设弧形楼梯间。",source("legacy","曲广娣、许永安拍摄的 2019 年外景")),
        ("lecture","萃文楼 · 阶梯教室","依院落布置重建扇形体量与退进的下层。",source("legacy","阶梯教室和行政楼俯瞰图")),
        ("hupandoor","湖畔餐厅 · 入口","依据改造后照片重建双塔、白色竖片、弧形玻璃和转门。",cafe),
        ("hupanwide","湖畔餐厅 · 全景","两侧翼楼围合餐厅，门前留出宽阔的集散区。",cafe),
        ("terrace","中心体育馆 · 台阶","补入环形高窗、双侧圆形楼梯间、挑檐和入口台阶。",source("landmarks","吉林大学新闻中心的正面照片")),
        ("gymwide","中心体育馆 · 鸟瞰","圆形主馆两侧连接较低的附馆。",source("landmarks","俯瞰照片")),
        ("lisientry","李四光楼 · 门厅","参照校图调整红褐色墙面和浅色檐线，保留内凹门厅。",li),
        ("lisititle","李四光楼 · 题字","转角补入竖排铜字与窄窗。",li),
        ("court","第三教学楼 · 通廊","中央门厅改为架空连桥，下方空间通向内院。",source("east-check","教学楼正面照片")),
        ("labwide","麦克德尔米德实验室","还原玻璃锥厅、独立锥帽及折角连廊的轮廓。",source("east-check","入口全景")),
    ]
    for phase in ("before","after"):
        (OUT/phase).mkdir(exist_ok=True, parents=True)
        for label, *_ in views:
            src = SHOTS/phase/(label+".png")
            with src.open("rb") as fp:
                header=fp.read(24)
            if header[:8]!=b"\x89PNG\r\n\x1a\n" or struct.unpack(">II",header[16:])!=(1920,1080):
                raise ValueError(f"Expected a 1080p PNG at {src}")
            shutil.copyfile(src,OUT/phase/src.name)
    template = (ROOT/"tools/landmark_review.html").read_text(encoding="utf-8")
    (OUT/"index.html").write_text(template.replace("/*VIEWS*/[]",json.dumps(views,ensure_ascii=False)),encoding="utf-8")
    print(len(views), "pairs in",OUT)


if __name__ == "__main__":
    build()
