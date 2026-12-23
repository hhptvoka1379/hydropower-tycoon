"""Joan, about 46, a widow who runs the mill alone. Flour to the elbows, tired, on the edge of a smile."""
sex='woman'; height=1.60; age=46
face=dict(long=0.98,jaw=0.98,mouth=dict(wide=0.95,up=0.95,low=0.95,corners=(1.1,0.6),smile=0.35),brow_up=(1.2,0.6),eyes=dict(size=1.05,iris='green'),folds=0.55)
skin=dict(tone='fair',red=0.75,sun=0.1,freckles=0.8,lines=0.85,veins=0.3,lips=1.0,smudge=('flour',1.0))
hair=dict(style='tucked',colour='brown',grey=0.45,wisps=[       # width; then (degrees, height, off the skull) from root to tip
 (0.0085,[(-46,55,4),(-58,30,5),(-63,2,7),(-66,-28,9),(-60,-52,8),(-56,-72,11)]),(0.0050,[(-52,46,4),(-66,16,7),(-72,-18,10),(-70,-45,9),(-74,-60,10)]),
 (0.0065,[(47,54,4),(61,30,5),(68,8,8),(70,-14,10),(65,-36,9)]),(0.0036,[(60,34,4),(74,0,8),(77,-35,11),(71,-62,10),(76,-86,12)]),
 (0.0075,[(-8,70,2.0),(-24,66,5),(-40,52,6),(-55,28,5),(-68,10,4)]),(0.0065,[(12,71,2.0),(28,64,5),(44,49,6),(58,25,5),(70,6,4)])])
body=dict(muscle=0.6)
stance=dict(weight='L',sway=0.02,hip_tilt=9,shoulder_tilt=6.3,head=(-9,1,2.5),foot_L=(0.062,0.025,8),foot_R=(-0.130,-0.070,24),
 arm_L=dict(hand=(0.228,0.012,0.945),elbow=(0.80,0.60,0),fingers=(-0.22,-0.80,-0.56),back=(1.0,-0.10,0.12),curl=0.35),     # on her hip
 arm_R=dict(hand=(-0.128,-0.164,0.955),elbow=(-1,0.35,0),fingers=(0.55,-0.10,-0.83),back=(-0.15,-1,0.03),curl=0.30))        # resting on the apron
wear=dict(shift=dict(),stockings=dict(),shoes=dict(),bodice=dict(dye='russet'),petticoat=dict(dye='madder'),
 skirt=dict(dye='woad',tuck=dict(at=-78,lift=0.36)),apron=dict(dye='tow',flour=1.0),kerchief=dict(),coif=dict())
moves=dict(arms_out=0.42,elbows=0.18,swing=0.8,talk=dict(hand='R',to=(-0.21,-0.26,1.02),palm=(0.55,-0.3,0.8),fingers=(0.25,-1,0.05)))
