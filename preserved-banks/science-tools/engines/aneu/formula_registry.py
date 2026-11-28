"""AGRINEST 0.8.1 scientific formula bank (read-only, standard library only).

This module is a source-identity + context lookup, NOT an autonomous fertilizer prescription.
A product can have multiple reference records; a missing cultivar-specific reference is
never filled with fabricated concentrations. The consumer decides with an agronomist.
"""
from __future__ import annotations
import json
import math
import sqlite3
from pathlib import Path
from typing import Any

SOLUTION_BASIS='aqueous_fertigation'
FIELD_BASIS='field_soil_conditional_rate'
LEAF_BASIS='orchard_leaf_tissue_reference'
CONCENTRATION_UNITS={'mg/L','ppm'}
FACTOR_LB_ACRE_TO_KG_HA=1.12085116

def _default_db()->Path:
    local=Path(__file__).resolve().parent/'data'/'formula_bank'/'agrinest_formula_bank.sqlite'
    if local.exists():return local
    return Path(__file__).resolve().parent.parent/'bank'/'agrinest_formula_bank.sqlite'

class FormulaBank:
    def __init__(self,db_path:str|Path|None=None):
        self.db_path=Path(db_path) if db_path else _default_db()
        if not self.db_path.is_file():raise FileNotFoundError(self.db_path)

    def _fetch(self,q:str,params=()):
        with sqlite3.connect(f'file:{self.db_path}?mode=ro',uri=True) as cn:
            return cn.execute(q,params).fetchall()

    def get_crop(self,crop_id:str)->dict:
        found=self._fetch('SELECT meta_json FROM products WHERE id=?',(crop_id,))
        if not found:raise KeyError(crop_id)
        return json.loads(found[0][0])

    def crops(self,search:str='')->list[dict]:
        needle=search.casefold().strip()
        result=[json.loads(x[0]) for x in self._fetch('SELECT meta_json FROM products ORDER BY id')]
        if needle:
            result=[c for c in result if needle in ' '.join((c['name_fa'],c['crop_id'],c.get('scientific_name') or '',*(c.get('aliases') or []))).casefold()]
        return result

    def _family(self,crop_id:str)->list[str]:
        path=[]
        while crop_id:
            if crop_id in path:raise ValueError('cycle in product hierarchy')
            path.append(crop_id)
            crop_id=self.get_crop(crop_id).get('parent_id')
        return path

    def formulas_for(self,crop_id:str,*,system:str|None=None,substrate:str|None=None,
                     include_parent_species:bool=True)->list[dict]:
        ancestors=self._family(crop_id) if include_parent_species else [crop_id]
        marks=','.join('?' for _ in ancestors)
        records=[json.loads(x[0]) for x in self._fetch(f'SELECT metadata_json FROM formulas WHERE crop_id IN ({marks}) ORDER BY id',ancestors)]
        if system:
            if system=='greenhouse':records=[f for f in records if f['system'] not in ('field','orchard','unresolved')]
            else:records=[f for f in records if f['system']==system]
        if substrate:records=[f for f in records if f['substrate']==substrate]
        result=[]
        for f in records:
            if f['system']=='unresolved':continue
            f['is_species_reference_for_selected_type']=f['crop_id']!=crop_id
            result.append(f)
        return result

    def get_formula(self,formula_id:str)->dict:
        found=self._fetch('SELECT metadata_json FROM formulas WHERE id=?',(formula_id,))
        if not found:raise KeyError(formula_id)
        return json.loads(found[0][0])

    def source(self,source_id:str)->dict:
        found=self._fetch('SELECT metadata_json FROM sources WHERE id=?',(source_id,))
        if not found:raise KeyError(source_id)
        return json.loads(found[0][0])

    @staticmethod
    def aqueous_view(formula:dict,*,unit:str='mg/L',density_kg_per_l:float|None=None)->dict[str,float]:
        if formula['basis']!=SOLUTION_BASIS:
            raise ValueError('Incompatible basis: field application and leaf diagnostics cannot be converted to aqueous mg/L')
        if unit not in CONCENTRATION_UNITS:raise ValueError('unit must be ppm or mg/L')
        if unit=='ppm' and density_kg_per_l is None:
            raise ValueError('Measured solution density kg/L is required to convert mg/L to mass ppm')
        if density_kg_per_l is not None and (not isinstance(density_kg_per_l,(float,int)) or isinstance(density_kg_per_l,bool) or not math.isfinite(density_kg_per_l) or not 0.8<=density_kg_per_l<=1.5):
            raise ValueError('Measured density in 0.8 .. 1.5 kg/L is required')
        answer={}
        for k,v in formula['values'].items():
            if not isinstance(v,(int,float)) or isinstance(v,bool) or not math.isfinite(v) or v<0:
                raise ValueError(f'Invalid concentration {k}: {v}')
            # mass-fraction ppm (mg/kg solution) = mg/L divided by kg/L density.
            converted=float(v) if unit=='mg/L' else float(v)/density_kg_per_l
            if not math.isfinite(converted):
                raise ValueError(f'Converted concentration is nonfinite for {k}')
            answer[k]=converted
        return answer

    @staticmethod
    def field_view(formula:dict,*,soil_p_class:str,soil_k_class:str|None=None,unit:str='kg/ha')->dict[str,float|None]:
        if formula['basis']!=FIELD_BASIS:raise ValueError('Only field nutrient schedules, not solutions, can be converted to kg/ha')
        if soil_p_class not in ('low','medium','high') or (soil_k_class is not None and soil_k_class not in ('low','medium','high')):
            raise ValueError('Mehlich-3 P/K class required: low, medium or high')
        if unit not in ('kg/ha','lb/acre'):raise ValueError('Invalid field fertilizer rate unit')
        mul=FACTOR_LB_ACRE_TO_KG_HA if unit=='kg/ha' else 1.0
        v=formula['values']
        def rate(value, label):
            # Reject impossible reference nutrient rates; do not coerce strings/bools.
            if value is None:
                return None
            if isinstance(value, bool) or not isinstance(value, (int,float)) or not math.isfinite(value) or value < 0:
                raise ValueError(f'Invalid field fertilizer rate for {label}')
            result=value*mul
            if not math.isfinite(result):
                raise ValueError(f'Field fertilizer rate overflows for {label}')
            return float(result)
        def get(key, category):
            if category is None:
                return None
            panel=v.get(key)
            if panel is None:
                return None
            if not isinstance(panel,dict):
                raise ValueError(f'Invalid field rate panel for {key}')
            return rate(panel.get(category),f'{key}.{category}')
        return {'N':rate(v.get('N_lbac'),'N_lbac'),
                'P2O5':get('P2O5_lbac_by_mehlich3_soil_test',soil_p_class),
                'K2O':get('K2O_lbac_by_mehlich3_soil_test',soil_k_class) if soil_k_class is not None else None}

    @staticmethod
    def export_to_fertigation_engine(formula:dict,*,qualified_lab_water:bool,expert_signature:bool)->dict:
        # This project milestone is REFERENCE BANK only. Never interpret a click as farm-use approval.
        raise PermissionError('AGRINEST formula bank 0.8.1: independent water, chemistry, crop-context and signed expert qualification required before solver handoff')

if __name__=='__main__':
    import argparse
    p=argparse.ArgumentParser(description='Read-only FormulaBank CLI')
    p.add_argument('--db',default=None);p.add_argument('--crop',required=True)
    p.add_argument('--system');p.add_argument('--substrate')
    a=p.parse_args()
    print(json.dumps(FormulaBank(a.db).formulas_for(a.crop,system=a.system,substrate=a.substrate),ensure_ascii=False,indent=2))
