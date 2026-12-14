"""Qiushi Road from Lü Zhenyu Hall to the western Mayflower crossing.
Coordinates in west-positive, south-positive layout metres. See garden25.md.
"""
from streets24 import MAIN

CROSSING = (-870., 953.)


def amend(roads):
    # The former north-south through lane (#28) had bisected a pedestrian
    # plaza. Use that slot for the actual branch, retaining grade offsets.
    result = list(roads)
    assert tuple(roads[22][2][-1]) == MAIN and MAIN in map(tuple, roads[25][2])
    assert roads[28][0] == '中区11' and roads[60][0] == '五月花南路'
    result[28] = ('求实路东段', 8.1, [MAIN, (-772., 934.2), CROSSING])
    name, width, path = roads[29]
    result[29] = (name, width, [*path[:-1], CROSSING])
    name, width, path = roads[60]
    # Keep the loop east of the first block and its gate-adjacent lanes fixed.
    result[60] = (name, width, [CROSSING, (-943., 1005.8), *path[1:]])
    return result
