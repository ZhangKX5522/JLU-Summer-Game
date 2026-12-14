"""JLU map control points, in west-positive, south-positive layout metres.
Keep legacy indices for grade offsets and downstream QA. See references/geo24.md.
"""

# Common junctions shared by the asphalt, the pedestrian edges and the survey.
WEST = (-199.,826.)
EAST = (-379.2,863.)
BANK = (-460.5,878.)
LAW = (-574.,898.)
MAIN = (-677.,916.)
GYM = (-354.,1005.)
SOUTH = (-357.,973.)
NORTH = (-418.,624.5)
WEN = (-504.,641.8)
LIB = (-625.,664.)
CROSS = (-602.,758.)
RING = (-554.,1047.)


def correct(roads):
    result=list(roads)
    def set_line(i,*points,name=None):
        n,w,_=roads[i]
        result[i]=(name or n,w,list(points))

    # Parallel streets around Dingxin and the north residence court.
    set_line(0,(338.,-31.),(323.,145.),(299.,346.3),(270.,543.1),
             (242.,772.2),*roads[0][2][5:])
    set_line(2,(-147.,9.8),(-142.,104.),(-140.2,321.),(-137.,515.))
    set_line(3,(302.,321.),(170.9,322.9),(2.3,322.6),(-140.2,320.2))
    set_line(4,(164.2,434.2),(-138.,432.8))
    set_line(5,(272.,519.7),(160.,517.),(15.,515.),(-137.,512.),(-256.,518.))
    set_line(9,*roads[9][2][:-2],WEST,(-335.,853.5),EAST)
    set_line(12,*roads[12][2][:3],WEST,(-224.,730.),(-242.,661.),(-248.,600.),(-247.,582.),(-256.,518.))
    set_line(13,EAST,(-397.7,744.),NORTH)
    set_line(14,(-265.4,594.3),NORTH,WEN,(-534.,647.7))
    set_line(15,*roads[15][2][:-1],SOUTH)
    set_line(16,(-179.,9.9),(-177.,184.),(-177.,234.),(-182.,364.),(-183.,440.),(-183.,511.7),(-183.,559.8))
    set_line(17,(-288.,-41.),(-288.,170.),(-288.,184.),(-177.,184.))
    # North gate has a separate graded approach, two vehicle lanes and
    # three physical bollards. Join it 70 m inside the gate, once only.
    set_line(20,(-630.,641.),(-727.,657.),(-747.,660.),(-767.5,638.8))
    set_line(21,(-534.,647.7),LIB,CROSS,LAW,RING,(-498.,1267.))
    set_line(22,EAST,BANK,LAW,MAIN)
    set_line(23,LIB,(-630.,641.))
    set_line(24,CROSS,(-705.,773.))
    set_line(25,(-727.,657.),(-716.,679.),(-711.,708.),(-705.,773.),(-695.,825.),MAIN,
             (-649.,1051.),RING,(-500.,1035.),GYM)
    set_line(26,(-695.,825.),(-802.,841.),(-935.,861.8),(-951.,861.))
    set_line(29,(-649.,1051.),(-774.,1083.),(-811.,1049.),(-877.,963.))
    set_line(30,(-774.,1083.),(-762.,1258.))
    set_line(33,(-799.,1060.),(-845.,1098.),(-843.,1143.))
    set_line(36,(-936.,873.),(-951.,861.),(-980.,816.),(-1019.,744.))
    # The former service lane cut through the planted strip east of the gym.
    set_line(37,WEN,(-488.,726.),(-475.,787.),BANK,name='文苑路')
    set_line(41,(-19.,995.),(-77.,1008.),(-115.,1015.))
    set_line(42,(-154.,946.),(-116.,1011.),(-89.,1112.))
    set_line(43,(-125.,1030.),(-231.,1046.),(-346.,1061.))
    set_line(44,(-112.,1129.2),(-207.,1144.),(-330.,1162.))
    set_line(45,SOUTH,GYM,(-346.,1061.),(-330.,1162.),(-314.,1257.))
    set_line(47,(-72.,1255.),(-151.,1257.),(-314.,1257.))
    set_line(48,(-292.,445.),(-289.,307.),(-289.,286.),(-261.6,286.),(-261.6,184.))
    set_line(49,(-289.,286.),*roads[49][2][1:])
    set_line(50,(-263.,206.),(-177.,206.))
    set_line(51,(-263.,234.),(-177.,234.))
    set_line(53,(-292.,445.),(-385.,445.),(-385.,439.))
    set_line(54,(-292.,445.),(-292.,466.),(-291.,495.),(-281.,516.),(-256.,518.))
    set_line(59,*roads[59][2][:-1],(-179.,9.9))
    set_line(55,EAST,(-364.,945.),SOUTH,name='日新东路')
    return result
