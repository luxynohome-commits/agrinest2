"""Multi-source stage-aware scientific reference formula registry.

Every entry stores the originating research conditions and reporting basis.
Original 'N' is N_TOTAL (not NO3-N); ranges are not collapsed to midpoints.
The catalog is a literature comparison, not a locally validated prescription.
"""
from __future__ import annotations
from copy import deepcopy
from math import isfinite
from .formula_library import formula_catalog, inspect_formula, select_formula_for_research, FormulaSelectionError

REFERENCES={
 'YARA_V5':{'publisher':'Nouryon / Eurofins Agro / SQM / Yara / Van der Lugt et al.',
  'title':'Nutrient Solutions for Greenhouse Crops, Version 5, January 2026',
  'url':'https://www.yara.nl/contentassets/8845374c86734386b7362c263ab25d43/nutrient-solutions-for-greenhouse-crops-v5.pdf',
  'location':'Section 14, Fertigation-solution table columns (not root-zone target columns)',
  'basis':'Elemental mg/L; explicit NO3-N and NH4-N as elemental nitrogen'},
 'IFAS_TOMATO':{'authors':'G.J. Hochmuth & R.C. Hochmuth','publisher':'University of Florida IFAS Extension',
  'title':'Nutrient Solution Formulation for Hydroponic (Perlite, Rockwool, NFT) Tomatoes in Florida',
  'url':'https://edis.ifas.ufl.edu/publication/CV216','location':'Table 1, growth stages 1-5',
  'basis':'Elemental ppm (mg/L) as published; N is total N, nitrate/ammonium split not given'},
 'AL_CUCUMBER':{'publisher':'Alabama Cooperative Extension System',
  'title':'Greenhouse Cucumber Production',
  'url':'https://www.aces.edu/blog/topics/crop-production/greenhouse-cucumber-production/',
  'location':'Table 1, adapted from Gnayem (2006)',
  'basis':'Elemental concentrations ppm (mg/L), ranges; N is total N'},
 'IFAS_CUCUMBER':{'publisher':'University of Florida IFAS Extension',
  'title':'Fertilizer Management for Greenhouse Vegetables, Volume 3',
  'url':'https://ask.ifas.ufl.edu/publication/CV265',
  'location':'Table 4, Formula 2, J.B. Jones (1983)',
  'basis':'Final solution elemental ppm (mg/L); N is total N'},
 'IFAS_LEAFY':{'publisher':'University of Florida IFAS Extension',
  'title':'Fertilizer Management for Greenhouse Vegetables, Volume 3',
  'url':'https://ask.ifas.ufl.edu/publication/CV265',
  'location':'Table 5, Formula 3, leafy vegetables, J.B. Jones (1983)',
  'basis':'Final solution elemental ppm (mg/L); N is total N'},
 'CORNELL_LETTUCE':{'publisher':'Cornell Controlled Environment Agriculture Program',
  'title':'Hydroponic Lettuce Handbook, Brechner & Both et al. (2013)',
  'url':'https://cea.cals.cornell.edu/files/2019/06/Cornell-CEA-Lettuce-Handbook-.pdf',
  'location':'Appendix: Final Fertilizer Solution Concentrations',
  'basis':'Elemental ppm (mg/L); N is total N'},
 'CORNELL_LEAFY':{'publisher':'Cornell Controlled Environment Agriculture Program',
  'title':'Growing Hydroponic Leafy Greens, Neil Mattson (2016)',
  'url':'https://bpb-us-e1.wpmucdn.com/blogs.cornell.edu/dist/8/8824/files/2019/06/GPNOctober2016_LeafyGreens.pdf',
  'location':'Table 1, Sonneveld lettuce solution as used by Cornell CEA',
  'basis':'Elemental ppm (mg/L); N is total N'}
}

def _formula(fid,reference,crop,system,substrates,stage,values=None,ranges=None,notes='',nitrogen_basis='N_TOTAL'):
    return {'id':fid,'reference_id':reference,'crop':crop,'system':system,
      'substrates':list(substrates),'phase':stage,'elements_mg_l':deepcopy(values) if values else None,
      'ranges_mg_l':deepcopy(ranges) if ranges else None,
      'nitrogen_basis':nitrogen_basis,'nitrate_ammonium_split_published':nitrogen_basis=='SPECIATED',
      'field_use_approved':False,'source_transcription_independently_verified':False,
      'source':deepcopy(REFERENCES[reference]),'target_vector_ready':nitrogen_basis=='SPECIATED',
      'scope_and_limitations':[notes,'Research literature reference, not a universal feeding instruction',
        'No direct equivalence between root-zone extracts, foliar mg/kg and feed concentrations'],
      'comparison_only':True}

_REGISTRY={}
def add(item):
    if item['id'] in _REGISTRY:raise RuntimeError('duplicate formula id')
    _REGISTRY[item['id']]=item

_TOMATO_STAGE={
 'transplant_to_first_cluster':(70,120,40,50),
 'first_to_second_cluster':(80,120,40,50),
 'second_to_third_cluster':(100,150,40,50),
 'third_to_fifth_cluster':(120,150,50,60),
 'fifth_cluster_to_termination':(150,200,50,60),
}
for stage,(n,k,mg,s) in _TOMATO_STAGE.items():
    vals={'N_TOTAL':n,'P':50,'K':k,'Ca':150,'Mg':mg,'S':s,
          'Fe':2.8,'Cu':.2,'Mn':.8,'Zn':.3,'B':.7,'Mo':.05}
    add(_formula('uf-ifas-cv216-tomato-'+stage,'IFAS_TOMATO','tomato','soilless',
       ('perlite','rockwool','nft'),stage,vals,
       notes='Florida greenhouse tomato; fertilizer water values depend on initial water Ca/Mg and acid inputs'))

_AL_CUCUMBER={
 'zero_to_14_days':{'N_TOTAL':[60,80],'P':[23,35],'K':[50,70],'Ca':[60,80],'Mg':[35,40]},
 'flowering_to_harvest':{'N_TOTAL':[100,120],'P':[25,30],'K':[140,160],'Ca':[80,100],'Mg':[35,40]},
 'after_first_harvest':{'N_TOTAL':[120,140],'P':[30,40],'K':[160,180],'Ca':[80,100],'Mg':[35,40]},
}
for stage,ranges in _AL_CUCUMBER.items():
    add(_formula('alabama-ces-cucumber-'+stage,'AL_CUCUMBER','cucumber','soilless',
         ('greenhouse_substrate_unspecified',),stage,ranges=ranges,
         notes='Published stage-dependent ranges; missing other macro/micro values; not a complete formulation'))

for stage,n,ca in [('seeding_to_first_fruit',133,130),('first_fruit_to_termination',240,260)]:
    add(_formula('uf-ifas-cv265-cucumber-'+stage,'IFAS_CUCUMBER','cucumber','soilless',
         ('hydroponic_unspecified',),stage,{'N_TOTAL':n,'P':62,'K':150,'Ca':ca,
         'Mg':50,'S':70,'Fe':2.5,'B':.44,'Cu':.05,'Mn':.62,'Zn':.09,'Mo':.03},
         notes='IFAS Table 4 values for two phases; parenthetical second-stage N and Ca'))

add(_formula('cornell-2013-lettuce-dwc','CORNELL_LETTUCE','lettuce','soilless',
    ('dwc',),'pond_growth',{'N_TOTAL':125,'P':31,'K':215,'Ca':84,'Mg':24,'S':35,
                             'Fe':.94,'Mn':.14,'Zn':.13,'B':.16,'Cu':.03,'Mo':.03},
    notes='Cornell floating pond lettuce production reference; nitrogen speciation not supplied'))
add(_formula('cornell-2016-lettuce-sonneveld','CORNELL_LEAFY','lettuce','soilless',
    ('hydroponic_unspecified',),'base_solution',
    {'N_TOTAL':150,'P':31,'K':210,'Ca':90,'Mg':24,'S':32,'Fe':1.0,'Mn':.25,
     'Zn':.13,'B':.16,'Cu':.023,'Mo':.024},
    notes='Modified Sonneveld reference, not a universal DWC/NFT recipe'))
add(_formula('uf-ifas-cv265-leafy-reference','IFAS_LEAFY','lettuce','soilless',
    ('hydroponic_unspecified',),'base_solution',
    {'N_TOTAL':200,'P':62,'K':150,'Ca':210,'Mg':50,'S':70,
     'Fe':2.5,'B':.44,'Cu':.05,'Mn':.62,'Zn':.09,'Mo':.03},
    notes='Leafy vegetables general reference, not cultivar-specific lettuce research'))


# Source-crosschecked delivered-fertigation vectors from Yara/partner guide v5.
# Do NOT use the root-zone extraction column, substrate values or seasonal
# adjustments as an automatic fertigation recipe. Crosscheck against source
# textual tables done; independent second-person verification remains pending.
_YARA_FERTIGATION={
 'cucumber':{
    'inert':(224,18,313,160,33,44,39,2.2),
    'organic':(235,14,313,180,36,48,39,2.2),
    'soil':(111,13,137,80,24,32,16,1.0)},
 'eggplant':{
    'inert':(217,21,264,130,61,48,39,2.1),
    'organic':(217,10,235,150,67,48,39,2.1),
    'soil':(111,13,137,80,24,32,16,1.0)},
 'tomato':{
    'inert':(210,17,371,216,58,141,47,2.6),
    'organic':(207,14,364,220,58,141,47,2.6),
    'soil':(132,13,196,80,36,48,16,1.3)},
 'melon':{
    'inert':(224,18,313,160,34,45,39,2.2)}
}
for _crop,_systems in _YARA_FERTIGATION.items():
    for _bed,_vals in _systems.items():
        _no3,_nh4,_k,_ca,_mg,_s,_p,_ec=_vals
        _system='soil' if _bed=='soil' else 'soilless'
        _sub={'inert':('perlite','rockwool'),'organic':('coco','peat'),'soil':('soil',)}[_bed]
        _record=_formula('yara-v5-'+_crop+'-'+_bed,'YARA_V5',_crop,_system,_sub,
            'base_not_stage_calibrated',
            {'NO3-N':_no3,'NH4-N':_nh4,'K':_k,'Ca':_ca,'Mg':_mg,'S':_s,'P':_p},
            notes='Reference EC approx %.2f dS/m; this is a reference fertigation column, not extracted root-zone concentration' % _ec,
            nitrogen_basis='SPECIATED')
        _record['reference_ec_ds_m']=_ec
        _record['source_text_web_crosschecked']=True
        _record['requires_independent_second_person_verification']=True
        add(_record)

def full_formula_catalog(*,crop=None,system=None,substrate=None,stage=None):
    """Source cards, old Yara/IFAS pepper + newly added peer-reviewed sources."""
    result=formula_catalog()
    for item in _REGISTRY.values():
        result.append({'id':item['id'],'publisher':item['source']['publisher'],
           'crop':item['crop'],'system':item['system'],'substrates':list(item['substrates']),
           'source':item['source']['title'],'source_url':item['source']['url'],
           'source_page':item['source']['location'],'phases':[item['phase']],
           'nitrogen_basis':item['nitrogen_basis'],'has_ranges':item['ranges_mg_l'] is not None,
           'solvable_only_with_review':item['ranges_mg_l'] is None,
           'field_use_approved':False})
    if crop:
        aliases={'فلفل':'pepper','گوجه':'tomato','خیار':'cucumber','کاهو':'lettuce','بادمجان':'eggplant','خربزه':'melon','طالبی':'melon'}
        value=str(crop).casefold();value=next((en for fa,en in aliases.items() if fa in value),value)
        if value in {'bell_pepper','sweet_pepper'}:value='pepper'
        result=[r for r in result if r['crop']==value]
    if system:result=[r for r in result if r['system']==system]
    if substrate:result=[r for r in result if substrate in r['substrates']]
    if stage:result=[r for r in result if stage in r['phases'] or 'base_not_stage_calibrated' in r['phases']]
    return deepcopy(result)

def detail_formula(formula_id):
    if formula_id in _REGISTRY:return deepcopy(_REGISTRY[formula_id])
    return inspect_formula(formula_id)

def _same_context(item,context):
    crop=str(context.get('crop','')).casefold()
    equivalents={'pepper':('pepper','bell_pepper','sweet_pepper','فلفل'),
                 'tomato':('tomato','گوجه','گوجه فرنگی'),
                 'cucumber':('cucumber','خیار'),'lettuce':('lettuce','کاهو'),
                 'eggplant':('eggplant','بادمجان'),'melon':('melon','خربزه','طالبی')}
    crop_ok=any(x in crop for x in equivalents.get(item['crop'],(item['crop'],)))
    return crop_ok and item['system']==context.get('system') and context.get('substrate') in item['substrates']

def compare_formulas(ids:list,context:dict):
    if not isinstance(ids,list) or not 1<=len(ids)<=50 or any(not isinstance(x,str) for x in ids) or len(ids)!=len(set(ids)):
        raise FormulaSelectionError('1..50 unique formula ids required')
    if not isinstance(context,dict):raise FormulaSelectionError('Context required')
    items=[detail_formula(fid) for fid in ids]
    included=[];excluded=[]
    for item in items:
        if not _same_context(item,context):
            excluded.append({'id':item['id'],'reason':'CROP_SYSTEM_SUBSTRATE_MISMATCH'});continue
        record=deepcopy(item)
        if item.get('ranges_mg_l'):
            record['comparison_status']='RANGE_NOT_POINT'
        elif 'N_TOTAL' in (item.get('elements_mg_l') or {}):
            record['comparison_status']='N_TOTAL_NOT_NO3_N'
        else:record['comparison_status']='SPECIATED_NOT_LOCAL_VALIDATION'
        included.append(record)
    return {'compatible':included,'excluded':excluded,'status':'research_comparison_only',
            'numerically_comparable_without_manual_adjustment':False,
            'notes':['Different nitrogen bases are not directly comparable',
                     'Ranges remain ranges; no arbitrary midpoint',
                     'The named source substrate does not imply all hydroponic media']}

def select_research_formula(selection:dict,context:dict):
    if not isinstance(selection,dict) or not isinstance(context,dict):
        raise FormulaSelectionError('Selection and crop context required')
    fid=selection.get('id')
    if fid not in _REGISTRY:return select_formula_for_research(selection,context)
    item=_REGISTRY[fid]
    if not _same_context(item,context):raise FormulaSelectionError('Crop or substrate mismatch')
    if item['phase']=='base_not_stage_calibrated':
        if not context.get('growth_stage'):
            raise FormulaSelectionError('Observed crop growth stage required')
    elif context.get('growth_stage')!=item['phase']:
        raise FormulaSelectionError('Exact source stage acknowledgement required')
    if selection.get('confirmed_source_context') is not True or selection.get('apply_as_research_target') is not True:
        raise FormulaSelectionError('Explicit research-only opt-in required')
    if item['ranges_mg_l'] is not None:
        raise FormulaSelectionError('Published ranges incomplete: no solver vector can be constructed')
    if item['nitrogen_basis']=='SPECIATED':
        if selection.get('acknowledge_not_stage_calibrated') is not True:
            raise FormulaSelectionError('Yara base reference has no automatic growth-stage calibration')
        return {'id':fid,'targets':deepcopy(item['elements_mg_l']),'status':'research_only',
                'source_provenance':deepcopy(item['source']),
                'field_use_approved':False,'source_second_person_verified':False,
                'nitrogen_assumption':None}
    n_fraction=selection.get('nitrate_n_fraction')
    if isinstance(n_fraction,bool) or not isinstance(n_fraction,(float,int)) or not isfinite(n_fraction) or not 0<=n_fraction<=1:
        raise FormulaSelectionError('N_TOTAL needs externally justified NO3-N fraction 0..1')
    rationale=selection.get('nitrogen_split_justification')
    if not isinstance(rationale,str) or len(rationale.strip())<15 or selection.get('acknowledge_nitrogen_split_not_in_source') is not True:
        raise FormulaSelectionError('Scientific split rationale and acknowledgement required')
    targets=deepcopy(item['elements_mg_l']);n_total=targets.pop('N_TOTAL')
    targets['NO3-N']=round(n_total*n_fraction,9)
    targets['NH4-N']=round(n_total*(1-n_fraction),9)
    return {'id':fid,'targets':targets,'status':'research_only',
            'source_provenance':deepcopy(item['source']),
            'field_use_approved':False,
            'nitrogen_assumption':{'n_total_mg_l':n_total,'nitrate_fraction':float(n_fraction),
                                   'scientific_rationale':rationale,'published_by_source':False}}
