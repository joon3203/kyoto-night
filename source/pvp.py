import sys;sys.argv=['x','-p'];sys.path.insert(0,'/home/claude/w')
exec(open('/home/claude/w/bld.py').read().split("if __name__=='__main__':")[0]);bpy.ops.wm.read_factory_settings(use_empty=True);props3()
os_=[o for o in bpy.data.objects if o.type=='MESH' and o.name not in('tower',)]
x=y=0
for i,o in enumerate(os_):
    w=5 if o.name in('boat','lines','laundry','scaffold','bamboos','cart','hay','yatai','stall','drying') else 2.2
    if x+w>31:x=0;y+=5.5
    o.location=(x+w/2,y,0);x+=w
render('/tmp/b.jpg',(15,-17,12),(15,8,0),(1600,900),24,28)
