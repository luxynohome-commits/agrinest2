"""User-entered research formulation with explicit element basis and isolated SQLite repository.

Never modifies the immutable published scientific formula bank.
"""
from __future__ import annotations
from datetime import datetime,timezone
from hashlib import sha256
from math import isfinite
from pathlib import Path
from copy import deepcopy
import json,re,sqlite3
from .cultivation_systems import SYSTEMS,SUBSTRATES

ELEMENTS={'NO3-N','NH4-N','N_TOTAL','P','K','Ca','Mg','S','Fe','Mn','Zn','Cu','B','Mo','Na','Cl','Si'}

def blank_formula_template():
    return {'id':'user-my-formula-001','revision':1,'crop':'pepper','cultivar':'',
      'system':'soil','substrate':'soil','growth_stage':'','target_matrix':'delivered_feed',
      'source_title':'user supplied formula','source_reference':'',
      'elements_mg_l':{'NO3-N':None,'NH4-N':None,'P':None,'K':None,'Ca':None,'Mg':None,'S':None},
      'nitrogen_basis':'SPECIATED','notes':'Research only, requires manual review'}

def validate_user_formula(obj):
    if not isinstance(obj,dict):raise ValueError('formula must be object')
    allowed={'id','revision','crop','cultivar','system','substrate','growth_stage','target_matrix',
             'source_title','source_reference','elements_mg_l','nitrogen_basis','notes'}
    if set(obj)-allowed:raise ValueError('unsupported formula keys')
    if not isinstance(obj.get('id'),str) or not re.fullmatch(r'user-[A-Za-z0-9-]{1,60}',obj['id']):
        raise ValueError('custom IDs must start user-')
    rev=obj.get('revision')
    if type(rev) is not int or rev<1:raise ValueError('positive revision required')
    for field in ('crop','system','substrate','growth_stage','target_matrix','source_title','nitrogen_basis'):
        if not isinstance(obj.get(field),str) or not obj[field].strip():raise ValueError(f'{field} required')
    if obj['system'] not in SYSTEMS or obj['substrate'] not in SUBSTRATES:
        raise ValueError('unsupported cultivation system/substrate')
    if obj['system'] not in SUBSTRATES[obj['substrate']]['compatible']:
        raise ValueError('cultivation system and substrate incompatible')
    if obj['target_matrix'] not in {'delivered_feed','root_zone','soil_extract','foliar_tissue'}:
        raise ValueError('unknown target matrix')
    if obj['nitrogen_basis'] not in {'SPECIATED','TOTAL_N'}:
        raise ValueError('nitrogen basis must be explicit')
    vals=obj.get('elements_mg_l')
    if not isinstance(vals,dict) or not vals:raise ValueError('element concentrations required')
    if set(vals)-ELEMENTS:raise ValueError('unknown element or chemistry basis')
    for name,value in vals.items():
        if isinstance(value,bool) or not isinstance(value,(int,float)) or not isfinite(value) or value<0 or value>100000:
            raise ValueError(f'invalid concentration: {name}')
    if obj['nitrogen_basis']=='TOTAL_N' and ('NO3-N' in vals or 'NH4-N' in vals or 'N_TOTAL' not in vals):
        raise ValueError('TOTAL_N must use only N_TOTAL, not nitrate/ammonium')
    if obj['nitrogen_basis']=='SPECIATED' and 'N_TOTAL' in vals:
        raise ValueError('speciated formula cannot use N_TOTAL')
    item=deepcopy(obj)
    item['elements_mg_l']={k:float(v) for k,v in vals.items()}
    item['field_use_approved']=False
    item['automatic_solver_ready']=False
    item['entry_status']='USER_RECORDED_NOT_INDEPENDENTLY_VERIFIED'
    item['content_sha256']=sha256(json.dumps(obj,ensure_ascii=False,sort_keys=True).encode()).hexdigest()
    return item

class UserFormulaStore:
    def __init__(self,path):
        self.path=Path(path)
        if str(self.path)==':memory:':pass
        elif not self.path.parent.is_dir():raise ValueError('repository directory missing')
        self.db=sqlite3.connect(str(path))
        self.db.execute("""CREATE TABLE IF NOT EXISTS user_formulas (
          id TEXT NOT NULL, revision INTEGER NOT NULL, data TEXT NOT NULL,
          created_utc TEXT NOT NULL, PRIMARY KEY(id,revision))""")
    def close(self):self.db.close()
    def save(self,formula):
        entry=validate_user_formula(formula)
        with self.db:
            self.db.execute('INSERT INTO user_formulas VALUES (?,?,?,?)',(
                entry['id'],entry['revision'],json.dumps(entry,ensure_ascii=False,sort_keys=True),
                datetime.now(timezone.utc).isoformat()))
        return entry
    def list(self):
        rows=self.db.execute('SELECT data FROM user_formulas ORDER BY id,revision').fetchall()
        return [json.loads(x[0]) for x in rows]
    def get(self,id,revision):
        row=self.db.execute('SELECT data FROM user_formulas WHERE id=? AND revision=?',(id,revision)).fetchone()
        return json.loads(row[0]) if row else None
