"""Build from one immutable Git snapshot. Only publish a verified GitHub draft."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import plistlib
import re
import shutil
import subprocess as sp
import sys
from tempfile import TemporaryDirectory
import time
from zipfile import BadZipFile, ZipFile, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[1]
REPO = 'ZhangKX5522/JLU-Summer-Game'
URL = 'https://github.com/' + REPO
VERSION = '3.6.0'
TAG = 'v' + VERSION
TITLE = f'JLU Campus {TAG} ｜ 装备工坊'
NOTES = Path(f'references/release-{VERSION.rsplit(".", 1)[0]}.md')
WIN, MAC = 'JLU-Windows-x64.zip', 'JLU-macOS.zip'
SUMS = 'SHA256SUMS.txt'
ASSETS = (WIN, MAC, SUMS)
GODOT = os.getenv('G') or os.getenv('GODOT') or '/Applications/Godot.app/Contents/MacOS/Godot'


def require(ok, message):
    if not ok:
        raise SystemExit(message)


def read(*cmd, retries=0):
    """Retry reads only. Never replay a write after an ambiguous network error."""
    for attempt in range(retries + 1):
        result = sp.run(cmd, text=True, capture_output=True)
        if result.returncode == 0:
            return result.stdout.strip()
        if attempt < retries:
            time.sleep(1 + attempt)
    raise SystemExit(result.stderr.strip() or f'{cmd[0]} 返回 {result.returncode}')


def git(*args):
    return read('git', *args)


def check_checkout(sha):
    require(git('rev-parse', 'HEAD') == sha and not git('status', '--porcelain'),
            '请确认仓库位于目标提交，且工作区和暂存区干净。')
    require(f'config/version="{VERSION}"' in Path('game/project.godot').read_text().splitlines(),
            '项目版本与发布脚本不符。')


def digest(path):
    h = hashlib.sha256()
    with path.open('rb') as f:
        for block in iter(lambda: f.read(1024 * 1024), b''):
            h.update(block)
    return h.hexdigest()


def source_text(sha, tree):
    return f"""JLU Campus {TAG}
© 2026 张凯玄 (ZhangKX5522)

对应提交 {sha}
源码树 {tree}

本版游戏完整源码、资源、导出配置与构建说明
{URL}/tree/{TAG}
{URL}/archive/refs/tags/{TAG}.zip
{URL}/blob/{TAG}/DEVELOPMENT.md

Blender 场景及配乐来源
https://github.com/ZhangKX5522/JLU-Campus-Blender
https://github.com/ZhangKX5522/JLU-Campus-Blender/blob/master/docs/Score.md

原创代码仅适用 GNU GPL 第 3 版（GPL-3.0-only），完整条款见 LICENSE。
原创模型和美术采用 CC BY 4.0。第三方素材遵循原许可。详见 LICENSING.md 和 LICENSES/。
本程序按现状提供，不提供任何担保。非官方校园重建项目。
""".encode()


def player_guide(mac):
    launch = ('打开 JLU.app。适用于 Apple Silicon 和 Intel Mac。应用只做了本地临时签名，未经 Apple 公证。'
              if mac else '双击 JLU.exe，保留同目录中的 JLU.pck。也可双击 JLU-720p.cmd 以 720p 启动。程序未签名。')
    return f"""{TITLE}
请解压整个文件夹。{launch}

这是一款以吉林大学中心校区为原型的单人离线校园游戏。

装备工坊
从「下课以后」选择「校园圈 · 鼎新楼」，或继续原有存档。室外步行时按住 Q 选择装备，松开确认。
按住 Q 时点左键可以检视模型，移动鼠标旋转，滚轮缩放，右键返回。未解锁的装备也能检视。
1 彩弹手枪，2 AK-47 步枪，3 狙击步枪，4 钝刃训练刀，0 收起。左键使用，右键瞄准，R 装填。
狙击步枪开镜时用滚轮切换 2、4、8 倍。两款步枪在市集购买，按 Tab → C → 随身 → 武器 → 找店标路。
在摊位旁按 F 切到「装备工坊」，按 E 进入。接下检修委托，用彩弹标记三架巡检机，出现红线时横移。
装备均为非致命道具。惊扰行人可能引起警戒，请按提示停步道歉、登记。

下课以后
从「校园圈」出发，在鼎新楼和迟夏交谈，接下拍摄委托。按 P 进入相机，保存一张能认出鼎新楼的照片。
按 Tab 打开手机，C 进入校园圈。可投稿、找车、联系朋友或查看委托。M 打开地图后按 C 切换图层。
走到摊位前按 F 切换操作，按 E 确认。可以送书、修东西、帮人寻物或做采访。路上也可以向同学问路。
按住 Shift 跑步，空手时按空格短跳。走慢或停步可以恢复体力。停车归还后，车辆会在车位上充电。
从「轮上校园」出发，走到日新楼接力站按 E 领物。靠近器材车装车，按 F 切换操作，按 E 登记和驾驶。
去莘子园取水，停稳下车，卸下物资，步行送到中心运动场的同一个角门。车道上注意来车与行人。
如果有人目击未登记用车或碰撞，留意警戒提示。停下说明情况后，还要补办或归还借用的物品。
Tab 打开手机，按 Q 在「赛前补给」与「清湖七点见」之间切换。上下选择，Enter 确认，左右查看消息。
从湖畔餐厅出发还可以筹备首映、参加单车计时或拍摄。M 在该模式下只标记目的地。
此模式独立自动保存。已有进度请选择继续游戏，另选起点会在确认后覆盖进度。

校园漫游
WASD 移动，按住 Shift 跑步。鼠标环视，滚轮缩放。
靠近单车或座椅按 E 或 F 交互，再按一次下车或起身。
骑行时 W 加速，A / D 转向，S 减速或后退，空格刹车。
M 打开地图，Tab 切换分类。点击地图或选取地标，按 Enter 确认传送。
B 开关配乐，环境声仍会播放。H 显示或隐藏界面，F11 切换全屏。
Esc 打开暂停菜单。以上为默认操作，可在「游戏设置」中按 Tab 切换到「键位调整」。

室内漫游
按 M 打开地图，在「室内」分类选择建筑，按 Enter 到门口。步行时按 E 或 F 进门。
室内使用第一人称，WASD 移动，鼠标环视，滚轮变焦。到门前按 E 或 F 出门，或随时按 M 返回校园。
本次开放三馆、两座餐厅和五间教室的局部空间。室外摄影、手册与无人机在返回校园后可用。

无人机
按 V 起飞，再按 V 回到角色身边。WASD 平飞，E / Q 或 PgUp / PgDn 上升和下降。
按住 Shift 加速，Ctrl 慢飞。按鼠标中键切换定速巡航，按空格刹停。
鼠标或方向键控制云台，滚轮变焦，F 回正。按 H 可以收起界面。
把地标放到画面中央，单击右键锁定，再按 A 或 D 环绕。再点一次右键解除锁定。
飞行时按 M 通过地图移动无人机，角色留在原处。按 P 从空中机位进入摄影工作室。
离校园过远时，向外的速度会逐渐减小。顺着引导转向校内即可继续游览。

吉大漫游手册
按 J 拆开《那年清湖的雪》。把旧照夹进取景框，循照片找回当年的位置、视角和光线。
用 P 进入摄影模式，在环境页按 Enter 拍照。纸本目录会在相片中出现可辨认的地标时显影。
按 J 或 Esc 合上手册，Tab 切换书签，方向键翻页。四封回信与二十页地标收齐后，可在终章导出纪念页。
步行到北清湖，面向附近的天鹅按 E 或 F 打招呼。冬季封冻后天鹅会离开。

摄影工作室
按 P 进入，按住右键环视，WASD 移动，E / Q 或 PgUp / PgDn 升降。
Shift 加速，Ctrl 微调。滚轮变焦，左键单击景物对焦。Home 重置镜头。
按 Tab 在「环境」「镜头」「胶片」「延时」之间切换。点「人物」让同学们入镜。
「环境」可以调整季节、时刻、天气和漫游时速。雪天仅限冬季。
点「同机位拍全四季」可按同一时刻和构图保存四张 PNG。
「镜头」可以调整光圈、快门、曝光和倾斜。「胶片」可以调色、设置白平衡和照片画质。
在前三页按 Enter 拍摄 PNG。在任意一页按 Shift + Enter 拍摄 4K 照片，最高 3840 × 2160。
「延时」可以拍昼夜或四季。想移动镜头，先在起点按「加入机位」，再移到终点重复一次。
可依次加入 2 至 6 个机位。选好时长和画质后点「预览影片」，在「延时」页按 Enter 导出。
影片为无声 AVI（MJPEG，24 帧/秒）。初次建议选 3 秒、720p。渲染中按 Esc 取消。
空闲时按 P 或 Esc 退出摄影工作室。本次漫游沿用摄影时选定的季节、天气和时刻。

相册与记忆地图
照片与影片默认保存到系统图片目录下的 JLU Campus 文件夹，点「相册」再点「打开目录」查看。
想保留一处风景，点「拍摄并收藏」，写下文字后点「保存文字」。
打开「记忆地图」选择标记，点「返回这个机位」回到原来的视角。机位和文字只保存在本机。

游戏说明和问题反馈
{URL}

项目由个人制作。源码、许可与署名详见 SOURCE.txt、LICENSE、LICENSING.md 和 LICENSES/。
"""


def package(src, dist, name, source, licenses):
    label = Path(name).stem
    mac = name == MAC
    readme = player_guide(mac)
    base = src / 'build'
    folder = base / ('JLU.app' if mac else 'Windows')
    with ZipFile(dist / name, 'w', compression=ZIP_DEFLATED) as z:
        for f in sorted(folder.rglob('*')):
            require(not f.is_symlink(), f'导出结果内含符号链接，请检查 {f}')
            if f.is_file() and not f.name.startswith('.'):
                z.write(f, label + '/' + str(f.relative_to(base if mac else folder)))
        if not mac:
            z.writestr(label + '/JLU-720p.cmd',
                       '@echo off\r\ncd /d "%~dp0"\r\nstart "" "%~dp0JLU.exe" --resolution 1280x720\r\n')
        for f in sorted((licenses / 'LICENSES').rglob('*')):
            if f.is_file() and not f.name.startswith('.'):
                z.write(f, label + '/' + str(f.relative_to(licenses)))
        z.write(licenses / 'LICENSE', label + '/LICENSE')
        terms = (licenses / 'LICENSING.md').read_text().replace(
            '(references/References.md)', f'({URL}/blob/{TAG}/references/References.md)')
        z.writestr(label + '/LICENSING.md', terms)
        z.writestr(label + '/README.txt', readme.replace('\n', '\r\n').encode('utf-8-sig'))
        z.writestr(label + '/SOURCE.txt', source)


def checksums(dist):
    return ''.join(f'{digest(dist / f)}  {f}\n' for f in (WIN, MAC))


def boot(log, *cmd):
    with log.open('w') as output:
        result = sp.run([*cmd, '--quit-after', '600', '--', '--check'],
                        stdout=output, stderr=sp.STDOUT, timeout=150)
    content = log.read_text(errors='replace')
    require(result.returncode == 0 and 'Play ready' in content and 'ERROR:' not in content,
            f'启动检查未通过，请检查 {log}')


def inspect_build(dist, scratch, logs):
    for name in (WIN, MAC):
        sp.run(['ditto', '-x', '-k', dist / name, scratch], check=True)
    mac = scratch / Path(MAC).stem / 'JLU.app'
    sp.run(['codesign', '--verify', '--deep', '--strict', mac], check=True)
    info = plistlib.loads((mac / 'Contents/Info.plist').read_bytes())
    require(info['CFBundleVersion'] == VERSION, 'macOS 应用版本不符。')
    executable = mac / 'Contents/MacOS' / info['CFBundleExecutable']
    # Apple's lipo and LLVM lipo both accept one architecture at a time.
    for arch in ('x86_64', 'arm64'):
        sp.run(['lipo', executable, '-verify_arch', arch], check=True)
    win = scratch / Path(WIN).stem
    require('x86-64' in read('file', '-b', win / 'JLU.exe'), 'Windows 目标架构不符。')
    print('检查解压后的 macOS 应用及 Windows PCK…')
    boot(logs / 'mac.log', executable, '--headless')
    boot(logs / 'windows.log', GODOT, '--headless', '--main-pack', win / 'JLU.pck')


def build(dist, sha, source, build_only):
    logs = ROOT / 'qa' / 'release' / sha[:12]
    logs.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=logs) as tmp:
        src = Path(tmp) / 'src'
        src.mkdir()
        # A private index avoids copying ignored content or touching the user's index.
        env = dict(os.environ, GIT_INDEX_FILE=str(Path(tmp) / 'index'), G=GODOT)
        sp.run(['git', 'read-tree', sha], env=env, check=True)
        sp.run(['git', 'checkout-index', '--all', '--prefix', str(src) + '/'], env=env, check=True)
        licenses = src
        if build_only and not (src / 'LICENSE').exists() and os.getenv('JLU_LICENSES_DIR'):
            licenses = Path(os.environ['JLU_LICENSES_DIR']).resolve()
        for doc in ('LICENSE', 'LICENSING.md', 'LICENSES/CC-BY-4.0.txt', 'LICENSES/credits.txt'):
            require((licenses / doc).is_file(), f'缺少 {doc}。仅本地构建可用 JLU_LICENSES_DIR 指定许可目录。')
        templates = Path(os.environ.get('JLU_TEMPLATES', ROOT / 'tools')).resolve()
        for name in ('macos.zip', 'windows_release_x86_64.exe'):
            if (templates / name).is_file():
                (src / 'tools' / name).symlink_to(templates / name)
        print('从 Git 快照构建双平台应用，日志目录', logs)
        try:
            sp.run(['bash', 'tools/release.sh'], cwd=src, env=env, check=True)
        finally:
            for f in (src / 'qa').glob('*.log'):
                shutil.copyfile(f, logs / f.name)
        for name in ('export_import', 'export_mac', 'export_win'):
            log = logs / (name + '.log')
            require('ERROR:' not in log.read_text(errors='replace'), f'导出错误，请检查 {log}')
        stage = Path(tmp) / 'packages'
        stage.mkdir()
        for name in (WIN, MAC):
            print('压缩', name)
            package(src, stage, name, source, licenses)
        inspect_build(stage, Path(tmp) / 'verify', logs)
        (stage / SUMS).write_text(checksums(stage))
        dist.parent.mkdir(parents=True, exist_ok=True)
        stage.rename(dist)


def artifacts(sha, build_only):
    tree = git('rev-parse', sha + '^{tree}')
    source = source_text(sha, tree)
    dist = ROOT / 'build' / ('GitHub-' + TAG) / sha[:12]
    if dist.exists():
        print('检查已有构建', dist)
    else:
        build(dist, sha, source, build_only)
    # SOURCE.txt binds both archives to the exact public revision and tree.
    try:
        for name in (WIN, MAC):
            prefix = Path(name).stem + '/'
            with ZipFile(dist / name) as z:
                required = ['SOURCE.txt', 'README.txt', 'LICENSE', 'LICENSING.md', 'LICENSES/CC-BY-4.0.txt']
                required += ['JLU.app/Contents/Info.plist'] if name == MAC else ['JLU.exe', 'JLU.pck']
                for item in required:
                    require(z.getinfo(prefix + item).file_size > 0, f'{name} 中的 {item} 为空。')
                require(z.read(prefix + 'SOURCE.txt') == source and z.testzip() is None,
                        f'{name} 损坏或与本次提交不符，请移走 {dist} 再重建。')
        require((dist / SUMS).read_text() == checksums(dist), f'校验失败，请移走 {dist} 再重建。')
    except (BadZipFile, KeyError, FileNotFoundError) as exc:
        raise SystemExit(f'构建缓存不完整，请检查 {dist} 并移走后重建。{exc}')
    print('已核验', dist)
    return dist


def api(endpoint, *options):
    return json.loads(read('gh', 'api', f'repos/{REPO}/{endpoint}', *options, retries=3))


def remote_tag(sha):
    check_checkout(sha)
    require(git('branch', '--show-current') == 'master', '发布需切换到公开仓库的 master 分支。')
    allowed = {URL, f'git@github.com:{REPO}', f'ssh://git@github.com/{REPO}'}
    for mode in ([], ['--push']):
        remote = git('remote', 'get-url', *mode, '--all', 'origin')
        require(remote.removesuffix('.git') in allowed, f'origin 必须唯一指向 {URL}。')
    refs = read('git', 'ls-remote', 'origin', 'refs/heads/master', f'refs/tags/{TAG}',
                f'refs/tags/{TAG}^{{}}', retries=3)
    mapping = {name: oid for oid, name in (line.split() for line in refs.splitlines())}
    require(mapping.get('refs/heads/master') == sha, '本机 HEAD 和 GitHub master 不同，停止发布。')
    ref = f'refs/tags/{TAG}'
    target = mapping.get(ref + '^{}', mapping.get(ref))
    require(target in (None, sha), f'远端 {TAG} 已指向另一提交，未移动标签。')
    if git('tag', '--list', TAG):
        require(git('rev-parse', ref + '^{}') == sha, f'本地 {TAG} 指向另一提交，停止发布。')
    return target


def find_release():
    pages = api('releases?per_page=100', '--paginate', '--slurp')
    found = [r for page in pages for r in page if r['tag_name'] == TAG]
    require(len(found) <= 1, '存在同名发行版或草稿，请先逐一核对。')
    return found[0] if found else None


def verify_release(release, sha, digests, complete=False):
    require(release['tag_name'] == TAG and release['target_commitish'] in (sha, 'master')
            and not release['prerelease'] and release['name'] == TITLE
            and release['body'].strip() == NOTES.read_text().strip(),
            '同名发行版的目标、标题或说明与本次不符，未覆盖。')
    seen = set()
    for asset in release['assets']:
        name = asset['name']
        require(name in ASSETS and name not in seen, '存在多余或重名的发行附件，停止发布。')
        require(asset['state'] == 'uploaded' and (asset['size'], asset['digest']) == digests[name],
                f'远端 {name} 未完成或校验失败，未覆盖。请核对草稿与本地缓存。')
        seen.add(name)
    if complete or not release['draft']:
        require(seen == set(ASSETS), '附件不全，停止发布。')
    return [f for f in ASSETS if f not in seen]


def publish(sha):
    os.environ['GH_HOST'] = 'github.com'
    require(NOTES.is_file() and NOTES.read_text().strip(), f'请填写 {NOTES}。')
    tagged = remote_tag(sha)
    release = find_release()
    require(not release or tagged, f'已有 {TAG} 发行记录但未找到标签，请先核对。')
    dist = artifacts(sha, False)
    digests = {n: ((dist / n).stat().st_size, 'sha256:' + digest(dist / n)) for n in ASSETS}
    if release:
        verify_release(release, sha, digests)
        if not release['draft']:
            print('此版本已发布，附件校验一致。', release['html_url'])
            return
    if not remote_tag(sha):
        if not git('tag', '--list', TAG):
            sp.run(['git', 'tag', '-a', TAG, sha, '-m', TITLE], check=True)
        sp.run(['git', 'push', '--no-follow-tags', 'origin', 'refs/tags/' + TAG], check=True)
    require(remote_tag(sha) == sha, '未能确认远端标签。')
    if not release:
        sp.run(['gh', 'release', 'create', TAG, '-R', REPO, '--draft', '--verify-tag',
                '--target', sha, '--title', TITLE, '--notes-file', NOTES], check=True)
        for _ in range(5):
            release = find_release()
            if release:
                break
            time.sleep(2)
    require(release and release['draft'], '未能确认草稿，请稍后重试。')
    endpoint = 'releases/' + str(release['id'])
    missing = verify_release(release, sha, digests)
    if missing:
        print('上传缺少的附件，保留已校验文件。若网络中断，请在同一提交重新执行命令。')
        sp.run(['gh', 'release', 'upload', TAG, '-R', REPO, *(dist / n for n in missing)], check=True)
    release = api(endpoint)
    verify_release(release, sha, digests, complete=True)
    require(release['draft'] and remote_tag(sha) == sha and api('commits/' + TAG)['sha'] == sha,
            '发布前的草稿或源码核验失败，未公开。')
    # Publish this exact draft ID. Do not replace other releases or retarget tags.
    result = json.loads(read('gh', 'api', '--method', 'PATCH', f'repos/{REPO}/{endpoint}',
                             '-F', 'draft=false', '-f', 'make_latest=true'))
    verify_release(result, sha, digests, complete=True)
    require(not result['draft'], 'GitHub 未确认草稿已公开。')
    for _ in range(5):
        if api('releases/latest')['id'] == result['id']:
            print('已核验最新发行版', result['html_url'])
            return
        time.sleep(2)
    raise SystemExit('已发布，但 GitHub 的 latest 指向尚未确认，请查看发行页。')


def main():
    parser = argparse.ArgumentParser(description=f'构建、核验并发布 {REPO} 的 {TAG}。')
    parser.add_argument('--build-only', action='store_true', help='只打包核验，不联网、不创建标签')
    args = parser.parse_args()
    os.chdir(ROOT)
    sha = git('rev-parse', 'HEAD')
    check_checkout(sha)
    print(TAG, sha)
    if args.build_only:
        artifacts(sha, True)
    else:
        publish(sha)


if __name__ == '__main__':
    try:
        main()
    except (OSError, sp.SubprocessError, ValueError, KeyError) as exc:
        sys.exit(f'操作未完成，请核对输出与 GitHub 状态后重试。{exc}')
