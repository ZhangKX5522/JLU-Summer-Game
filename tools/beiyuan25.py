"""Northern dorm road connections, west-positive X, south-positive Y.

Inputs use the stable slots from streets24.correct(). Leave other districts
untouched, including the two parking aisles and the east service spur.
"""


def amend(roads):
    result = list(roads)

    def extend(index, before=(), after=()):
        name, width, points = roads[index]
        result[index] = (name, width, [*before, *points, *after])

    # Link the two cross streets across the narrow strip west of the car
    # park. Retain the north aisle's position at the existing parking bays.
    extend(17, after=[(-157., 177.), (-141.4, 171.)])
    result.append(('北苑停车场南横路', 6.1,
                   [(-261.6, 286.), (-179., 286.), (-140.5, 286.)]))

    # From the junction in the screenshot (-292,445), go along the south
    # face of dorm 3, cross the service road, then join the offset junction
    # at the south-east corner of Dingxin's great lawn.
    extend(53, before=[(-138.35, 432.8), (-158., 433.), (-183., 445.)])
    return result
