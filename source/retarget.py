import bpy,sys,pickle,numpy as np
from mathutils import Matrix,Vector,Quaternion
sys.path.insert(0,'/home/claude/w');from base import *
# 1) 원본 동작을 월드 회전으로 추출
CL={'UAL1_Standard':'Crouch_Fwd_Loop Crouch_Idle_Loop Death01 Hit_Chest Hit_Head Idle_Loop Idle_Talking_Loop Interact Jog_Fwd_Loop PickUp_Table Roll Sprint_Loop Sword_Attack Sword_Idle Walk_Loop Walk_Formal_Loop Sitting_Idle_Loop Sitting_Talking_Loop Fixing_Kneeling Dance_Loop Punch_Cross Push_Loop'.split(),
'UAL2_Standard':'ClimbUp_1m Hit_Knockback Idle_FoldArms_Loop Idle_Lantern_Loop Idle_No_Loop Yes Idle_Rail_Loop NinjaJump_Idle_Loop NinjaJump_Land NinjaJump_Start OverhandThrow Slide_Exit Slide_Loop Slide_Start Sword_Block Sword_Dash Sword_Heavy_Combo Sword_Regular_A Sword_Regular_B Sword_Regular_C Sword_Regular_Combo Walk_Carry_Loop LayToIdle Consume Melee_Hook'.split()}
out={'clips':{}}
for f,names in CL.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=f'/home/claude/dl/humanoid-clips/com.humanoid.clips/Models/{f}.fbx')
    a=[o for o in bpy.data.objects if o.type=='ARMATURE'][0];W=a.matrix_world.copy();S=W.to_scale()[0]
    out['rest']={b.name:(np.array((W@b.matrix_local).to_quaternion()),np.array(W@b.head_local),np.array(W@b.tail_local)) for b in a.data.bones}
    print(f,S,out['rest']['pelvis'][1],out['rest']['foot_l'][1],out['rest']['ball_l'][1],bpy.context.scene.render.fps)
    acts={x.name.split('|')[-1]:x for x in bpy.data.actions}
    for n in names:
        x=acts[n];a.animation_data.action=x
        if hasattr(a.animation_data,'action_slot') and x.slots: a.animation_data.action_slot=x.slots[0]
        fr=[]
        for t in range(int(x.frame_range[0]),int(x.frame_range[1])+1):
            bpy.context.scene.frame_set(t);fr.append({b.name:(np.array((W@b.matrix).to_quaternion()),np.array(W@b.head)) for b in a.pose.bones})
        out['clips'][n]=fr
pickle.dump(out,open('/home/claude/w/clips.pkl','wb'));print({k:len(v) for k,v in out['clips'].items()})
