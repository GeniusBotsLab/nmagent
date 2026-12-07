import sqlite3, sqlite_vec, hashlib, time, numpy as np
c=sqlite3.connect(":memory:"); c.enable_load_extension(True); sqlite_vec.load(c)
c.executescript(open("schema.sql").read())
c.execute("CREATE VIRTUAL TABLE mem_vec USING vec0(item_id integer primary key, ns text partition key, embedding float[384] distance_metric=cosine)")
rng=np.random.default_rng(1)
def add(ns,kind,sub,body,vec):
    h=hashlib.sha256(body.lower().encode()).hexdigest()
    cur=c.execute("INSERT INTO mem_item(ns,kind,subtype,body,body_hash,created_at,embedded) VALUES (?,?,?,?,?,?,1)",(ns,kind,sub,body,h,int(time.time())))
    c.execute("INSERT INTO mem_vec(item_id,ns,embedding) VALUES (?,?,?)",(cur.lastrowid,ns,vec.astype('float32').tobytes())); return cur.lastrowid
base=rng.normal(size=384); 
a=add("aport","procedural","lesson","При ошибке 429 подождать и не повторять запрос сразу",base+0.1*rng.normal(size=384))
b=add("programmer","procedural","lesson","При ошибке 429 использовать экспоненциальную паузу",base+0.1*rng.normal(size=384))
for i in range(2000): add("lin","semantic","fact",f"случайный факт номер {i}",rng.normal(size=384))
try: add("aport","procedural","lesson","При ошибке 429 подождать и не повторять запрос сразу",base)
except sqlite3.IntegrityError as e: print("dedup ok:",e)
print("fts:",c.execute("SELECT rowid FROM mem_fts WHERE mem_fts MATCH '429' ORDER BY bm25(mem_fts)").fetchall())
print("fts ns-filtered:",c.execute("SELECT i.id FROM mem_fts f JOIN mem_item i ON i.id=f.rowid WHERE mem_fts MATCH '429' AND i.ns IN ('aport','shared')").fetchall())
q=base.astype('float32').tobytes()
print("vec aport only:",c.execute("SELECT item_id,distance FROM mem_vec WHERE embedding MATCH ? AND k=3 AND ns='aport'",(q,)).fetchall())
print("vec programmer only:",[r[0] for r in c.execute("SELECT item_id,distance FROM mem_vec WHERE embedding MATCH ? AND k=3 AND ns='programmer'",(q,))])
t=time.time(); 
for _ in range(20): c.execute("SELECT item_id FROM mem_vec WHERE embedding MATCH ? AND k=8 AND ns='lin'",(q,)).fetchall()
print("knn 2000 vec ms",round((time.time()-t)/20*1000,2))
c.execute("UPDATE mem_item SET body='При ошибке 429 ждать' WHERE id=?",(a,)); print("fts after update:",c.execute("SELECT rowid FROM mem_fts WHERE mem_fts MATCH 'ждать'").fetchall())
print("sqlite",sqlite3.sqlite_version,"vec",c.execute("select vec_version()").fetchone())
