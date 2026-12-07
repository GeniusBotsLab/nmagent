import time, resource, numpy as np, onnxruntime as ort
from tokenizers import Tokenizer
so=ort.SessionOptions(); so.intra_op_num_threads=1; so.inter_op_num_threads=1; so.enable_cpu_mem_arena=False; so.enable_mem_pattern=False
t0=time.time(); s=ort.InferenceSession("e5/onnx/model_int8.onnx",so,providers=["CPUExecutionProvider"])
tk=Tokenizer.from_file("e5/tokenizer.json"); tk.enable_truncation(256); tk.enable_padding()
print("load s",round(time.time()-t0,2),"inputs",[i.name for i in s.get_inputs()])
def emb(texts,prefix):
    enc=tk.encode_batch([prefix+t for t in texts])
    ids=np.array([e.ids for e in enc],dtype=np.int64); am=np.array([e.attention_mask for e in enc],dtype=np.int64)
    feeds={"input_ids":ids,"attention_mask":am}
    if "token_type_ids" in [i.name for i in s.get_inputs()]: feeds["token_type_ids"]=np.zeros_like(ids)
    h=s.run(None,feeds)[0]; m=am[...,None]; v=(h*m).sum(1)/m.sum(1); return v/np.linalg.norm(v,axis=1,keepdims=True)
docs=["Всегда делай бэкап базы состояния перед обновлением Hermes.","Утренний дайджест уходит в 09:00 по Кишинёву.","При ошибке 429 от провайдера подождать и не повторять запрос сразу.","Swap на ВМ включается только после явного да Князя.","Kanban — единственный источник обязательств."]
q=["что делать перед обновлением","когда приходит дайджест","как реагировать на лимит запросов 429","разрешено ли включать swap"]
D=emb(docs,"passage: "); Q=emb(q,"query: ")
print("dim",D.shape[1]); print("top1:",[int(i) for i in (Q@D.T).argmax(1)],"expected [0,1,2,3]")
t=time.time(); 
for _ in range(20): emb([docs[0]],"passage: ")
print("single-text latency ms",round((time.time()-t)/20*1000))
t=time.time(); emb(docs*6,"passage: "); print("batch30 s",round(time.time()-t,2))
print("peak RSS MB",resource.getrusage(resource.RUSAGE_SELF).ru_maxrss//1024)
import os
print("current RSS MB", int(open('/proc/self/status').read().split('VmRSS:')[1].split()[0])//1024)
