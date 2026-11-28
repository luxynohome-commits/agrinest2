"""Versioned, context-gated nutrient *reference* library.

No soil assay or drain result becomes an automatic fertigation recipe.
N_TOTAL must NEVER silently become NO3-N. The source list is deliberately small:
only references actually inspected for this release are represented numerically.
A record's existence is not local agronomic approval.
"""
from __future__ import annotations
from copy import deepcopy
from math import isfinite
from .research_profiles_v5 import PROFILES as YARA_PROFILES, choose_profile, ProfileSelectionError

IFAS_SOURCE = {
    'title':'Growing Bell Peppers in Soilless Culture under Open Shade Structures',
    'publisher':'University of Florida IFAS Extension',
    'publication':'HS-1113 / HS368',
    'url':'https://ask.ifas.ufl.edu/publication/HS368',
    'table':'Table 1; composted pine bark; Live Oak, Florida',
    'system':'soilless','substrate':'pine_bark','substrates':['pine_bark'],'crop':'pepper',
    'source_basis':'elemental mg/L except nitrogen is TOTAL N; NO3/NH4 split not published in this table',
    'local_field_validated':False,
}
IFAS_VALUES = {
    'transplant_to_first_flower':{'N_TOTAL':80.,'P':50.,'K':120.,'Ca':150.,'Mg':40.,'S':50.,
                                 'Fe':2.8,'Cu':.2,'Mn':.8,'Zn':.3,'B':.7,'Mo':.05},
    'after_first_flower':{'N_TOTAL':130.,'P':50.,'K':200.,'Ca':150.,'Mg':50.,'S':60.,
                          'Fe':2.8,'Cu':.2,'Mn':.8,'Zn':.3,'B':.7,'Mo':.05},
}

class FormulaSelectionError(ValueError):pass

def formula_catalog(*, crop=None, system=None, substrate=None):
    """Return source cards, not assumed recommendations or solver-ready formulas."""
    records=[]
    for name,p in YARA_PROFILES.items():
        records.append({'id':name,'publisher':'Yara/SQM/Nouryon/Eurofins guide (research transcript)',
                        'crop':p['crop'],'system':p['system'],'substrates':list(p['substrates']),
                        'source':p['reference'],'source_page':p['source_pages'],
                        'source_url':'https://www.yara.nl/gewasvoeding/toolbox/handboek-nutrient-solutions-for-greenhouse-crops/',
                        'phases':['base_not_stage_calibrated'],
                        'source_transcription_independently_verified':False,
                        'nutrient_basis':'NO3-N/NH4-N explicit elemental N, other elements elemental mg/L',
                        'solvable_only_with_review':True,'field_use_approved':False})
    for phase in IFAS_VALUES:
        records.append({'id':'uf-ifas-hs368-pepper-'+phase,
                        'publisher':IFAS_SOURCE['publisher'],'crop':'pepper','system':'soilless',
                        'substrates':['pine_bark'],'source':IFAS_SOURCE['title'],
                        'source_url':IFAS_SOURCE['url'],'source_page':'Table 1',
                        'phases':[phase], 'nutrient_basis':IFAS_SOURCE['source_basis'],
                        'total_n_requires_explicit_speciation':True,
                        'source_transcription_independently_verified':True,
                        'solvable_only_with_review':True,'field_use_approved':False})
    if crop is not None:
        v=str(crop).strip().lower()
        records=[r for r in records if r['crop']==v or (r['crop']=='pepper' and ('فلفل' in v or v in {'sweet_pepper','bell_pepper'}))]
    if system is not None: records=[r for r in records if r['system']==system]
    if substrate is not None: records=[r for r in records if substrate in r['substrates']]
    return records

def inspect_formula(formula_id: str) -> dict:
    if formula_id in YARA_PROFILES:
        p=deepcopy(YARA_PROFILES[formula_id]);return {
            'id':formula_id,'source':p['reference'],'source_pages':p['source_pages'],
            'crop':p['crop'],'system':p['system'],'substrates':list(p['substrates']),
            'phase':'base_not_stage_calibrated','elements_mg_l':p['targets'],
            'target_vector_ready':True,'source_transcription_independently_verified':False,
            'field_use_approved':False,
            'notes':['Yara targets transcribed in the previous version; original source numbers require second-person verification']}
    prefix='uf-ifas-hs368-pepper-'
    if isinstance(formula_id,str) and formula_id.startswith(prefix):
        stage=formula_id[len(prefix):]
        if stage in IFAS_VALUES:
            return {'id':formula_id,**deepcopy(IFAS_SOURCE),'phase':stage,
                    'elements_mg_l':deepcopy(IFAS_VALUES[stage]),
                    'target_vector_ready':False,
                    'notes':['TOTAL N cannot be fed to the solver as NO3-N',
                             'Published for one open-shade experiment in composted pine bark; no automatic transfer to coco, perlite or soil']}
    raise FormulaSelectionError('Unknown reference formula ID')

def select_formula_for_research(selection:dict, context:dict)->dict:
    """Build a solver vector ONLY after context/source and nitrogen basis checks."""
    if not isinstance(selection,dict) or not isinstance(context,dict):
        raise FormulaSelectionError('Formula selection and crop context must be objects')
    fid=selection.get('id')
    item=inspect_formula(fid)
    crop=str(context.get('crop','')).lower()
    if crop not in ('pepper','bell_pepper','sweet_pepper') and 'فلفل' not in crop:
        raise FormulaSelectionError('Selected formula source is not applicable to crop')
    if item['system']!=context.get('system') or context.get('substrate') not in item['substrates']:
        raise FormulaSelectionError('Reference cultivation system/substrate mismatch')
    if not context.get('growth_stage'):raise FormulaSelectionError('Actual crop growth stage missing')
    if selection.get('confirmed_source_context') is not True or selection.get('apply_as_research_target') is not True:
        raise FormulaSelectionError('Explicit source-context approval and research-only opt-in required')
    if fid in YARA_PROFILES:
        try:
            chosen=choose_profile(selection, context)
        except ProfileSelectionError as e:raise FormulaSelectionError(str(e)) from e
        return {'id':fid,'targets':chosen['targets'],'status':'research_only',
            'source_provenance':inspect_formula(fid),'field_use_approved':False,
            'nitrogen_assumption':None}
    stage=item['phase']
    if selection.get('source_phase')!=stage or selection.get('confirm_growth_phase_fit') is not True:
        raise FormulaSelectionError('Explicit published phase and applicability confirmation required')
    f=selection.get('nitrate_n_fraction')
    if isinstance(f,bool) or not isinstance(f,(int,float)) or not isfinite(f) or not 0<=f<=1:
        raise FormulaSelectionError('IFAS reports total N; nitrate-N fraction 0..1 is required explicitly')
    justification=selection.get('nitrogen_split_justification')
    if not isinstance(justification,str) or len(justification.strip())<12:
        raise FormulaSelectionError('Independent scientifically justified NO3/NH4 split is required')
    if selection.get('acknowledge_nitrogen_split_not_in_source') is not True:
        raise FormulaSelectionError('The chosen split does not originate from IFAS Table 1; acknowledgement required')
    vec=dict(item['elements_mg_l']);ntotal=vec.pop('N_TOTAL')
    vec['NO3-N']=round(ntotal*float(f),9)
    vec['NH4-N']=round(ntotal*(1-float(f)),9)
    return {'id':fid,'targets':vec,'status':'research_only',
        'source_provenance':item,'field_use_approved':False,
        'nitrogen_assumption':{'source_reports_total_n_mg_l':ntotal,
            'nitrate_n_fraction_user_supplied':float(f),'justification':justification,
            'published_by_IFAS':False}}

def compare_reference_formulas(ids:list[str],context:dict)->dict:
    """Compare context-compatible reference vectors without guessing missing basis."""
    if not isinstance(ids,list) or not 1<=len(ids)<=20 or len(set(ids))!=len(ids):
        raise FormulaSelectionError('1..20 unique formula IDs required')
    if not isinstance(context,dict):raise FormulaSelectionError('Context object required')
    items=[inspect_formula(fid) for fid in ids]
    eligible=[x for x in items if x['system']==context.get('system') and context.get('substrate') in x['substrates']]
    return {'requested_count':len(items),'compatible_count':len(eligible),
       'compatible':eligible, 'excluded':[{'id':x['id'],'reason':'cultivation context mismatch'} for x in items if x not in eligible],
       'status':'comparison_only_not_an_application_plan',
       'notes':['Total nitrogen cannot be compared to nitrate-N without nitrogen speciation',
                'Root-zone extraction, delivered feed concentration and soil lab inventory are not interchangeable',
                'Records drawn from different locations/conditions require local review']}
