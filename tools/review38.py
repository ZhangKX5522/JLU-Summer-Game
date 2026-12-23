"""Render the 20 local outdoor inspections in order using the real Godot viewport.
Keep original frames and timings per round. Pass --start / --stop to rerun a range.
"""
import argparse
import csv
import os
from pathlib import Path
import re
import subprocess
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
ROUNDS = (
    'westfront westnear sign',
    'lotwide car westlot',
    'south west evening',
    'northfront northnear entry',
    'east hongair north',
    'drain dingxin kerb',
    'jingxin steps bank',
    'mynorth mysouth myturn',
    'beiyuan middle junction',
    'stadium ring oldgap',
    'brick court dusk',
    'window rooms night',
    'trees treedawn lane',
    'sunrise hall gate',
    'lake lane evening',
    'wet wetbank wetlot',
    'lotrain nightrain night',
    'winter snow northfront',
    'westfront lotwide northfront east car window court brick trees lake gate night wet nightrain snow',
    'westfront lotwide northfront east car window court brick trees lake gate night wet nightrain snow '
    'sign south bank myturn gatepath evening rooms garden',
)
METRIC = re.compile(r'^FRAME (\w+) ms ([\d.]+) draws (\d+) triangles (\d+) cpu ([\d.]+) gpu ([\d.]+)$', re.M)


def inspect(directory, labels):
    log = (directory/'frames.log').read_text()
    results = METRIC.findall(log)
    if re.search(r'ERROR|WARNING', log) or [r[0] for r in results] != labels:
        raise RuntimeError(f'Inspect {directory}/frames.log')
    with (directory/'metrics.csv').open('w', newline='') as sheet:
        out = csv.writer(sheet)
        out.writerow(['view', 'frame_ms','draws','triangles','cpu_ms','gpu_ms','luma','white_pct','black_pct'])
        for row in results:
            with Image.open(directory/(row[0]+'.jpg')) as frame:
                luma = np.asarray(frame.convert('L'))
            if np.ptp(luma) < 25 or float(row[1]) <= 0:
                raise ValueError(f'Empty frame or missing timing: {row}')
            white = 100*np.mean(luma >= 252)
            black = 100*np.mean(luma <= 3)
            out.writerow([*row, round(luma.mean(), 2), round(white, 3), round(black, 3)])
            print(f' {row[0]} {row[1]}ms Y{luma.mean():.0f} W{white:.2f}% B{black:.2f}%', flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--start', type=int, default=1)
    parser.add_argument('--stop', type=int, default=len(ROUNDS))
    parser.add_argument('--output', type=Path, default=ROOT/'qa/v38')
    parser.add_argument('--godot', default=os.getenv('GODOT','godot'))
    parser.add_argument('--read', action='store_true', help='Analyse existing frames')
    args = parser.parse_args()
    if not 1 <= args.start <= args.stop <= len(ROUNDS):
        parser.error('Expected a range within rounds 1–20')
    for number in range(args.start, args.stop+1):
        directory = args.output.resolve()/f'r{number:02}'
        labels = ROUNDS[number-1].split()
        print('ROUND', number, flush=True)
        if not args.read:
            directory.mkdir(exist_ok=True, parents=True)
            resolution = '1280x720' if number >= 19 else '960x540'
            frames = 32 if number >= 19 else 10
            command = [args.godot, '--path', 'game', '--resolution', resolution,
                       '--audio-driver', 'Dummy', '--disable-vsync', '--fixed-fps','60',
                       '--quit-after','7500','--script', str(ROOT/'tools/views38.gd'),
                       '--','--check',str(directory),f'--frames={frames}',*labels]
            with (directory/'frames.log').open('w') as log:
                subprocess.run(command,cwd=ROOT,stdout=log,stderr=subprocess.STDOUT,
                               check=True,timeout=150)
        inspect(directory,labels)


if __name__ == '__main__':
    main()
