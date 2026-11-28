import 'package:material_ui/material_ui.dart';
import 'climate_client.dart';
import 'ui_language.dart';

const _numericFields = <String, (String, double, double)>{
  'air_temp_c': ('دمای هوای داخل (°C)', -40, 70),
  'rh_percent': ('رطوبت نسبی داخل (%)', 0, 100),
  'leaf_temp_c': ('دمای برگ (°C)', -40, 70),
  'ppfd_umol_m2_s': ('PPFD داخل (µmol/m²/s)', 0, 10000),
  'illuminance_lux': ('روشنایی (lux)', 0, 300000),
  'co2_ppm': ('CO₂ (ppm)', 0, 10000),
  'outside_temp_c': ('دمای بیرون (°C)', -60, 70),
  'outside_rh_percent': ('رطوبت بیرون (%)', 0, 100),
  'outside_radiation_w_m2': ('تابش بیرون (W/m²)', 0, 2000),
  'wind_m_s': ('سرعت باد (m/s)', 0, 150),
  'rootzone_temp_c': ('دمای محیط ریشه (°C)', -40, 70),
  'rootzone_vwc_percent': ('رطوبت حجمی بستر (%)', 0, 100),
  'leaf_vpd_target_min_kpa': ('حد پایین VPD هدف برگ (kPa)', 0, 10),
  'leaf_vpd_target_max_kpa': ('حد بالای VPD هدف برگ (kPa)', 0, 10),
};
const _equipment = <String, String>{
  'heating_on': 'گرمایش', 'ventilation_on': 'تهویه', 'cooling_on': 'سرمایش',
  'shading_on': 'سایه‌انداز', 'supplemental_light_on': 'نور مکمل',
};

String _normalize(String input) {
  const fa = '۰۱۲۳۴۵۶۷۸۹';
  const ar = '٠١٢٣٤٥٦٧٨٩';
  var out = input.trim().replaceAll('٫', '.').replaceAll('−', '-');
  for (var i=0; i<10; i++) {
    out = out.replaceAll(fa[i], '$i').replaceAll(ar[i], '$i');
  }
  return out;
}

class ClimateJournalScreen extends StatefulWidget {
  const ClimateJournalScreen({super.key, required this.origin, this.language = 'fa'});
  final Uri origin;
  final String language;
  @override
  State<ClimateJournalScreen> createState() => _ClimateJournalScreenState();
}

class _ClimateJournalScreenState extends State<ClimateJournalScreen> {
  String tr(String label) => uiText(widget.language, label);
  bool get english => widget.language == 'en';
  late final ClimateClient api = ClimateClient(widget.origin);
  final zone = TextEditingController();
  final station = TextEditingController();
  final timestamp = TextEditingController(text: DateTime.now().toUtc().toIso8601String());
  final reference = TextEditingController();
  final start = TextEditingController(text: DateTime.now().toUtc().subtract(const Duration(days: 1)).toIso8601String());
  final end = TextEditingController(text: DateTime.now().toUtc().toIso8601String());
  final nums = {for (final k in _numericFields.keys) k: TextEditingController()};
  final equipment = <String,bool?>{for (final k in _equipment.keys) k: null};
  bool busy = false;
  String? error;
  Map<String,dynamic>? result;
  Map<String,dynamic>? history;

  @override
  void dispose() {
    for (final c in [zone,station,timestamp,reference,start,end,...nums.values]) {
      c.dispose();
    }
    super.dispose();
  }

  String checkedTime(String value) {
    final t = _normalize(value);
    if (!RegExp(r'(Z|[+-]\d{2}:\d{2})$').hasMatch(t) ||
        DateTime.tryParse(t) == null) {
      throw const FormatException('تاریخ و ساعت باید همراه منطقه زمانی ISO باشند.');
    }
    return t;
  }

  Map<String,dynamic> payload() {
    if (zone.text.trim().isEmpty) {
      throw const FormatException('نام یا شناسه ناحیه گلخانه را وارد کنید.');
    }
    final data = <String,dynamic>{
      'zone_id':zone.text.trim(), 'timestamp': checkedTime(timestamp.text),
      if (station.text.trim().isNotEmpty) 'station_id':station.text.trim(),
    };
    for (final e in _numericFields.entries) {
      final raw = _normalize(nums[e.key]!.text);
      if (raw.isEmpty) {
        if (e.key == 'air_temp_c' || e.key == 'rh_percent') {
          throw FormatException(english ? '${tr(e.value.$1)} is required.' : 'ورود ${e.value.$1} الزامی است.');
        }
        continue;
      }
      final n = double.tryParse(raw);
      if (n == null || !n.isFinite || n < e.value.$2 || n > e.value.$3) {
        throw FormatException(english ? '${tr(e.value.$1)} is outside its valid range.' : 'مقدار ${e.value.$1} خارج از محدوده است.');
      }
      data[e.key] = n;
    }
    for (final e in equipment.entries) {
      if (e.value != null) data[e.key] = e.value;
    }
    if (reference.text.trim().isNotEmpty) {
      data['leaf_vpd_target_reference'] = reference.text.trim();
    }
    return data;
  }

  Future<void> run(bool save) async {
    if (busy) return;
    setState(() {busy=true; error=null; result=null;});
    try {
      final response=await api.analyze(payload(),save:save);
      if (mounted) setState(() => result=response);
    } catch (e) {
      if (mounted) setState(() => error=message(e));
    } finally {
      if (mounted) setState(() => busy=false);
    }
  }

  String message(Object e) {
    if (e is ClimateApiException) return e.message;
    if (e is FormatException) {
      return e.message.startsWith('Unexpected') || e.message.startsWith('Independent') ||
          e.message.startsWith('Response') ? 'پاسخ معتبر سرویس مستقل اقلیم دریافت نشد.' : e.message;
    }
    return 'ارتباط امن با سرویس اقلیم برقرار نشد یا زمان پاسخ پایان یافت.';
  }

  Future<void> load() async {
    if (busy) return;
    setState(() {busy=true;error=null;history=null;});
    try {
      if (zone.text.trim().isEmpty) throw const FormatException('ناحیه گلخانه را وارد کنید.');
      final lo=checkedTime(start.text), hi=checkedTime(end.text);
      if (!DateTime.parse(hi).isAfter(DateTime.parse(lo))) {
        throw const FormatException('پایان بازه باید پس از شروع باشد.');
      }
      final response=await api.history(zone:zone.text.trim(),
        station:station.text.trim().isEmpty?null:station.text.trim(),start:lo,end:hi);
      if (mounted) setState(() => history=response);
    } catch(e) {
      if (mounted) setState(() => error=message(e));
    } finally {
      if (mounted) setState(() => busy=false);
    }
  }

  void populate(Map reading) {
    setState(() {
      result=null; error=null;
      zone.text=reading['zone_id']?.toString()??'';
      station.text=reading['station_id']?.toString()??'';
      timestamp.text=reading['timestamp']?.toString()??'';
      reference.text=reading['leaf_vpd_target_reference']?.toString()??'';
      for(final k in nums.keys) { nums[k]!.text=reading[k]?.toString()??''; }
      for(final k in equipment.keys) {
        equipment[k]=reading[k] is bool ? reading[k] as bool : null;
      }
    });
  }

  Widget field(TextEditingController c,String label,{bool number=false,int? maxLength}) =>
    Padding(padding:const EdgeInsets.only(bottom:8),child:TextField(
      enabled:!busy,controller:c,maxLength:maxLength,
      keyboardType:number?const TextInputType.numberWithOptions(decimal:true,signed:true):TextInputType.text,
      decoration:InputDecoration(labelText:label,border:const OutlineInputBorder()),
      onChanged:(_){if(result!=null) setState(()=>result=null);},
    ));

  String fmt(dynamic v)=>v is num?v.toStringAsFixed(2):'—';

  @override
  Widget build(BuildContext context) {
    final ph=result?['physics'];
    final decision=result?['decision_support'];
    final advice=decision is Map && decision['advice'] is List ? decision['advice'] as List : const [];
    final records=history?['readings'] is List ? history!['readings'] as List : const [];
    return Scaffold(appBar:AppBar(title:Text(tr('دفتر اقلیم گلخانه'))),
      body:SafeArea(child:ListView(padding:const EdgeInsets.all(16),children:[
        Text(tr('ورود کاملاً دستی. مقدار نامعلوم را خالی بگذارید. تحلیل بدون ذخیره و ثبت دائمی دو عمل جداگانه‌اند.')),
        const SizedBox(height:12),
        field(zone,tr('ناحیه گلخانه'),maxLength:80),
        field(station,tr('شناسه محل قرائت (اختیاری)'),maxLength:80),
        field(timestamp,tr('زمان قرائت ISO (UTC یا دارای اختلاف ساعت)')),
        TextButton(onPressed:busy?null:()=>setState((){timestamp.text=DateTime.now().toUtc().toIso8601String();result=null;}),child:Text(tr('زمان فعلی'))),
        for(final k in _numericFields.keys) field(nums[k]!,tr(_numericFields[k]!.$1),number:true),
        field(reference,tr('مرجع هدف VPD برای محصول و مرحله'),maxLength:500),
        for(final e in _equipment.entries)
          ListTile(title:Text(tr(e.value)),trailing:DropdownButton<String>(
            value:equipment[e.key]==null?'unknown':equipment[e.key]!.toString(),
            items:[DropdownMenuItem(value:'unknown',child:Text(tr('نامشخص'))),DropdownMenuItem(value:'true',child:Text(tr('فعال'))),DropdownMenuItem(value:'false',child:Text(tr('غیرفعال')))],
            onChanged:busy?null:(v)=>setState((){equipment[e.key]=v=='unknown'?null:v=='true';result=null;}),
          )),
        if(busy) const LinearProgressIndicator(),
        FilledButton(onPressed:busy?null:()=>run(false),child:Text(tr('تحلیل بدون ذخیره'))),
        OutlinedButton(onPressed:busy?null:()=>run(true),child:Text(tr('ثبت و تحلیل قرائت'))),
        if(error!=null) Text(tr(error!),style:TextStyle(color:Theme.of(context).colorScheme.error)),
        if(result!=null && ph is Map) ...[
          Text(tr(result!['stored']==true?'ثبت در پایگاه داده تأیید شد.':'تحلیل انجام شد؛ ذخیره نشده است.')),
          Text('${english ? 'Air VPD' : 'VPD هوا'}: ${fmt(ph['air_vpd_kpa'])} kPa'),
          Text('${english ? 'Leaf VPD' : 'VPD برگ'}: ${fmt(ph['leaf_vpd_kpa'])} kPa'),
          Text('${english ? 'Dew point' : 'نقطه شبنم'}: ${fmt(ph['dewpoint_c'])} °C'),
          if(decision is Map) Text('${english ? 'Indoor–outdoor vapor pressure difference' : 'اختلاف فشار بخار داخل و بیرون'}: ${fmt(decision['inside_minus_outside_kpa'])} kPa'),
          for(final a in advice) if(a is Map && a['message_fa'] is String) Text('• ${english ? (a['message_en'] ?? '[Persian source] ${a['message_fa']}') : a['message_fa']}'),
          Text(tr('توصیه‌ها نیازمند بررسی انسانی‌اند؛ هیچ فرمان خودکاری به تجهیزات ارسال نمی‌شود.')),
        ],
        const Divider(),
        Text(tr('بازیابی قرائت‌های ذخیره‌شده')),
        Text(tr('بازه زمانی را مشخص کنید. ناحیه و محل قرائت از فیلدهای بالا گرفته می‌شوند.')),
        field(start,tr('شروع بازه ISO')),
        field(end,tr('پایان بازه ISO (غیرشامل)')),
        OutlinedButton(onPressed:busy?null:load,child:Text(tr('بازیابی تاریخچه'))),
        if(history!=null) Text(english ? '${records.length} readings received.${history!['truncated']==true?' Narrow the range to retrieve more.':''}' : '${records.length} قرائت دریافت شد.${history!['truncated']==true?' برای مشاهده بیشتر بازه را کوچک‌تر کنید.':''}'),
        for(final reading in records) if(reading is Map) ListTile(
          title:Text(reading['timestamp']?.toString()??''),
          subtitle:Text('${english ? 'Temperature' : 'دما'}: ${fmt(reading['air_temp_c'])} °C; ${english ? 'Humidity' : 'رطوبت'}: ${fmt(reading['rh_percent'])}%'),
          onTap:busy?null:()=>populate(reading),
        ),
      ])));
  }
}
