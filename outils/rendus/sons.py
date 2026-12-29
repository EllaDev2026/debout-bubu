# Sonneries fabriquées par calcul : aucune licence à demander.
import wave,struct,math,sys
F=22050
def note(b,t,f,d,v,forme):
    i0=int(t*F)
    for i in range(int(d*F)):
        if i0+i>=len(b): break
        x=i/F; e=min(1,x/.008)*math.exp(-x*3.2/d); w=2*math.pi*f*x
        if forme=='cloche': s=math.sin(w)+.45*math.sin(2.76*w)*math.exp(-x*6)+.2*math.sin(5.4*w)*math.exp(-x*12)
        elif forme=='carre': s=.5*(1 if math.sin(w)>0 else -1)+.2*math.sin(w)
        elif forme=='glisse': s=math.sin(w*(1+.25*x/d))+.4*math.sin(2*w*(1+.25*x/d))+.2*math.sin(3*w)
        else: s=math.sin(w)+.25*math.sin(2*w)
        b[i0+i]+=s*e*v
def ecrit(nom,duree,notes,forme):
    b=[0.0]*int(duree*F)
    for t,f,d in notes: note(b,t,f,d,.5,forme)
    m=max(map(abs,b)) or 1
    with wave.open(f'{sys.argv[1]}/{nom}.wav','wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(F); w.writeframes(b''.join(struct.pack('<h',int(x/m*26000)) for x in b))
ecrit('carillon',4,[(i*.42+k*2,f,1.6) for k in(0,1) for i,f in enumerate((523,659,784,1047))],'cloche')
ecrit('boite',3.6,[(i*.22,f,.9) for i,f in enumerate((988,784,988,1175,988,784,880,1047,880,1319,1175,988,784,988,1175))],'doux')
ecrit('coq',3,[(t+a,f,d) for t in(0,1.5) for a,f,d in((0,523,.2),(.2,784,.2),(.4,1046,.6),(.9,784,.4))],'glisse')
ecrit('arcade',2.4,[(i*.15,f,.14) for i,f in enumerate((330,330,660,494,660,784,660,494)*2)],'carre')
ecrit('bien',.4,[(0,784,.18),(.1,1175,.3)],'doux'); ecrit('rate',.45,[(0,330,.2),(.14,247,.3)],'doux')
ecrit('bravo',1.8,[(0,523,.4),(.15,659,.4),(.3,784,.4),(.45,1047,1.2),(.45,1319,1.2)],'cloche')
