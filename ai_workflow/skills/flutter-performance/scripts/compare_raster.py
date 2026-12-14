# So sánh timeline (vm_timeline.dart analyze → timeline.json) trung bình MỖI FRAME raster: saveLayer, render pass,
# SurfaceFrame::Encode vs Submit; tách riêng frame chậm (> 16,7 ms).  Dùng: python3 -I compare_raster.py before.json after.json
import json
import sys
def load(p):
    ev=json.load(open(p))['traceEvents'];sp=[];o={}
    for e in ev:
        ph=e.get('ph');k=(e.get('tid'),e.get('name'))
        if ph=='X': sp.append((e['ts'],e['ts']+e['dur'],e['tid'],e['name']))
        elif ph=='B': o.setdefault(k,[]).append(e)
        elif ph=='E' and o.get(k):
            b=o[k].pop(); sp.append((b['ts'],e['ts'],e['tid'],e['name']))
    return sp
for p in sys.argv[1:]:
    sp=load(p); fr=[s for s in sp if s[3]=='GPURasterizer::Draw']
    tid=fr[0][2]; inner=[s for s in sp if s[2]==tid]
    def per(group,name,inner=inner):
        n=0
        for f in group:
            n+=sum(1 for s in inner if s[3]==name and s[0]>=f[0] and s[1]<=f[1])
        return n/max(len(group),1)
    slow=[f for f in fr if f[1]-f[0]>16700]
    enc=lambda g,inner=inner:sum(sum((s[1]-s[0]) for s in inner if s[3]=='SurfaceFrame::Encode' and s[0]>=f[0] and s[1]<=f[1]) for f in g)/max(len(g),1)/1000
    sub=lambda g,inner=inner:sum(sum((s[1]-s[0]) for s in inner if s[3]=='SurfaceFrame::Submit' and s[0]>=f[0] and s[1]<=f[1]) for f in g)/max(len(g),1)/1000
    print(f"{p}: frames={len(fr)} slow={len(slow)} ({100*len(slow)/len(fr):.0f}%)")
    for lab,g in (('all',fr),('slow',slow)):
        print(f"   {lab:4} saveLayer/frame={per(g,'Canvas::saveLayer'):5.1f} renderPass/frame={per(g,'RenderPassGLES::EncodeCommandsInReactor'):5.1f} encode={enc(g):5.1f}ms submit={sub(g):5.1f}ms (submit-encode={sub(g)-enc(g):4.1f}ms)")
