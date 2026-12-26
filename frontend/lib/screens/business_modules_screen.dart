import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/api.dart';
import '../core/providers.dart';

const Map<String, List<String>> moduleFields = {
  'attendance':['employee_id','attendance_date','check_in','check_out','status','notes'],
  'leaves':['employee_id','leave_type','from_date','to_date','reason','status','approved_by','remarks'],
  'shifts':['shift_name','start_time','end_time','employee_id','effective_date','notes'],
  'holidays':['holiday_name','holiday_date','holiday_type','description'],
  'overtime':['employee_id','work_date','hours','rate_per_hour','amount','status','approved_by','remarks'],
  'payroll':['employee_id','pay_month','basic_salary','allowances','deductions','net_salary','status','processed_date'],
  'payslips':['employee_id','pay_month','basic_salary','allowances','deductions','net_salary','payslip_number','notes'],
  'loans':['employee_id','request_type','amount','emi_amount','installments','start_month','status','remarks'],
  'expenses':['employee_id','expense_type','expense_date','amount','description','receipt_reference','status','approved_by'],
  'performance':['employee_id','review_period','reviewer','rating','strengths','improvements','comments'],
  'tasks':['task_title','assigned_to','assigned_by','due_date','priority','status','description'],
  'projects':['project_name','project_code','start_date','end_date','manager','team_members','progress','status','description'],
  'training':['program_name','employee_id','trainer','start_date','completion_date','skills','status','notes'],
  'announcements':['title','message','audience','publish_date','expiry_date','status'],
  'documents':['employee_id','document_type','file_name','file_url','expiry_date','notes'],
  'recruitment':['job_title','department','vacancies','candidate_name','candidate_email','candidate_phone','interview_date','status','notes'],
  'grievances':['employee_id','subject','description','priority','assigned_to','status','resolution'],
  'assets':['employee_id','asset_type','asset_name','asset_code','allocated_date','return_date','condition','status'],
  'feedback':['employee_id','feedback_type','subject','message','rating','status','response'],
  'notifications':['employee_id','title','message','notification_type','scheduled_at','status'],
  'reports':[],
  'audit':[],
};

const Map<String, String> moduleTitles = {
  'attendance':'Attendance Management','leaves':'Leave Management','shifts':'Shift Management',
  'holidays':'Holiday Management','overtime':'Overtime Management','payroll':'Payroll Management',
  'payslips':'Payslip Management','loans':'Loan & Advance Management','expenses':'Expense Management',
  'performance':'Performance Management','tasks':'Task Management','projects':'Project Management',
  'training':'Training & Development','announcements':'Announcement Management',
  'documents':'Employee Document Management','recruitment':'Recruitment Management',
  'grievances':'Employee Grievance Management','assets':'Asset Management',
  'feedback':'Employee Feedback','notifications':'Notification Management',
  'reports':'Reports & Analytics','audit':'Audit Log Management',
};

const Map<String, List<String>> groups = {
  'B. Attendance & Leave Management':['attendance','leaves','shifts','holidays','overtime'],
  'C. Payroll & Finance Management':['payroll','payslips','loans','expenses'],
  'D. Performance & Work Management':['performance','tasks','projects','training','announcements'],
  'E. Reports & Additional Modules':['documents','recruitment','grievances','assets','feedback','notifications','reports','audit'],
};

String labelOf(String s) => s.split('_').map((x)=>x.isEmpty?x:'${x[0].toUpperCase()}${x.substring(1)}').join(' ');

class BusinessModulesScreen extends ConsumerStatefulWidget {
  const BusinessModulesScreen({super.key});
  @override
  ConsumerState<BusinessModulesScreen> createState()=>_BusinessModulesScreenState();
}
class _BusinessModulesScreenState extends ConsumerState<BusinessModulesScreen> {
  String? selected;
  void message(String text)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(text)));

  Future<List<dynamic>> load(String key) async {
    final r=await ref.read(apiProvider).dio.get('/modules/$key');
    if(r.data is List) return r.data as List;
    return [];
  }

  Future<void> editRecord(String key, [Map<String,dynamic>? record]) async {
    final fields=moduleFields[key]??[];
    final controllers=<String,TextEditingController>{};
    for(final f in fields) {
      final existing=record?['data'];
      final val=existing is Map ? existing[f] : null;
      controllers[f]=TextEditingController(text: val?.toString()??'');
    }
    await showDialog(context:context,builder:(ctx)=>AlertDialog(
      title:Text(record==null?'Add ${moduleTitles[key]}':'Update ${moduleTitles[key]}'),
      content:SizedBox(width:480,child:SingleChildScrollView(child:Column(
        mainAxisSize:MainAxisSize.min,
        children:[for(final f in fields) Padding(
          padding:const EdgeInsets.only(bottom:12),
          child:TextField(controller:controllers[f],
            keyboardType: ['employee_id','hours','rate_per_hour','amount','basic_salary','allowances','deductions','net_salary','emi_amount','installments','rating','progress','vacancies'].contains(f)?TextInputType.number:TextInputType.text,
            maxLines:['description','message','reason','notes','remarks','comments','strengths','improvements','resolution','exit_interview'].contains(f)?3:1,
            decoration:InputDecoration(labelText:labelOf(f),hintText:f.endsWith('_date')?'YYYY-MM-DD':null)),
        )],
      ))),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),
        FilledButton(onPressed:()async{
          try {
            final data=<String,dynamic>{};
            for(final entry in controllers.entries) {
              final v=entry.value.text.trim();
              if(v.isNotEmpty) data[entry.key]=v;
            }
            final dio=ref.read(apiProvider).dio;
            if(record==null) await dio.post('/modules/$key',data:data);
            else await dio.put('/modules/$key/${record['id']}',data:data);
            if(ctx.mounted) Navigator.pop(ctx);
            setState((){});
          } catch(e) { message(errMsg(e)); }
          finally { for(final c in controllers.values) { c.dispose(); } }
        },child:const Text('Save')),
      ],
    ));
  }

  Future<void> deleteRecord(String key, dynamic id) async {
    final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Delete record?'),content:const Text('This action cannot be undone.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Delete'))]));
    if(yes!=true)return;
    try { await ref.read(apiProvider).dio.delete('/modules/$key/$id'); setState((){}); }
    catch(e){message(errMsg(e));}
  }

  Widget modulePage(String key) {
    if(key=='reports') return FutureBuilder(
      future:ref.read(apiProvider).dio.get('/modules/reports'),
      builder:(context,s){
        if(s.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
        if(s.hasError)return Center(child:Text(errMsg(s.error!)));
        final data=Map<String,dynamic>.from(s.data!.data);
        final emp=Map<String,dynamic>.from(data['employees']??{});
        final rows=(data['modules'] as List? ?? []);
        return ListView(padding:const EdgeInsets.all(16),children:[
          Text('Employee summary',style:Theme.of(context).textTheme.titleLarge),
          Card(child:ListTile(title:const Text('Total employees'),trailing:Text('${emp['total']??0}'))),
          Card(child:ListTile(title:const Text('Active employees'),trailing:Text('${emp['active']??0}'))),
          const SizedBox(height:12),Text('Module records',style:Theme.of(context).textTheme.titleLarge),
          for(final r in rows) Card(child:ListTile(title:Text(labelOf(r['module_key'])),trailing:Text('${r['total']} records · ${r['pending']} pending'))),
        ]);
      });
    return FutureBuilder<List<dynamic>>(
      key:ValueKey('$key-${DateTime.now().millisecondsSinceEpoch~/1000}'),
      future:key=='audit'
        ? ref.read(apiProvider).dio.get('/modules/audit').then((r)=>r.data as List)
        : load(key),
      builder:(context,s){
        if(s.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
        if(s.hasError)return Center(child:Text(errMsg(s.error!)));
        final rows=s.data??[];
        return Column(children:[
          if(key!='audit') Align(alignment:Alignment.centerRight,child:Padding(
            padding:const EdgeInsets.all(12),child:FilledButton.icon(
              onPressed:()=>editRecord(key),icon:const Icon(Icons.add),label:const Text('Add record')))),
          Expanded(child:rows.isEmpty?Center(child:Text('No ${moduleTitles[key]} records yet.'))
            :ListView.builder(itemCount:rows.length,itemBuilder:(context,i){
              final r=Map<String,dynamic>.from(rows[i]);
              final d=r['data'] is Map ? Map<String,dynamic>.from(r['data']) : r;
              final title=d['title']??d['task_title']??d['project_name']??d['candidate_name']??d['holiday_name']??d['program_name']??d['subject']??'Record #${r['id']}';
              final subtitle=d.entries.where((e)=>e.key!='message' && e.value!=null && e.value.toString().isNotEmpty)
                .take(4).map((e)=>'${labelOf(e.key)}: ${e.value}').join(' · ');
              return Card(child:ListTile(
                title:Text(title.toString()),
                subtitle:Text(subtitle.isEmpty?'Created ${r['created_at']??''}':subtitle,maxLines:3,overflow:TextOverflow.ellipsis),
                trailing:key=='audit'?null:PopupMenuButton<String>(
                  onSelected:(v){if(v=='edit')editRecord(key,r);if(v=='delete')deleteRecord(key,r['id']);},
                  itemBuilder:(_)=>const[PopupMenuItem(value:'edit',child:Text('Edit')),PopupMenuItem(value:'delete',child:Text('Delete'))]),
              ));
            })),
        ]);
      });
  }

  IconData iconFor(String key) => const {
    'attendance':Icons.fact_check_rounded,'leaves':Icons.event_available_rounded,'shifts':Icons.schedule_rounded,
    'holidays':Icons.beach_access_rounded,'overtime':Icons.more_time_rounded,'payroll':Icons.account_balance_wallet_rounded,
    'payslips':Icons.receipt_long_rounded,'loans':Icons.currency_rupee_rounded,'expenses':Icons.payments_rounded,
    'performance':Icons.trending_up_rounded,'tasks':Icons.task_alt_rounded,'projects':Icons.workspaces_rounded,
    'training':Icons.school_rounded,'announcements':Icons.campaign_rounded,'documents':Icons.folder_copy_rounded,
    'recruitment':Icons.person_search_rounded,'grievances':Icons.support_agent_rounded,'assets':Icons.inventory_2_rounded,
    'feedback':Icons.forum_rounded,'notifications':Icons.notifications_active_rounded,'reports':Icons.analytics_rounded,
    'audit':Icons.manage_search_rounded,
  }[key] ?? Icons.grid_view_rounded;

  Widget moduleTile(String key) {
    const accents = [Color(0xFF087BEF), Color(0xFF19BBD8), Color(0xFF24C99A), Color(0xFF5488ED)];
    final color = accents[key.hashCode.abs() % accents.length];
    return Card(
      margin: EdgeInsets.zero,
      elevation: 3,
      shadowColor: color.withValues(alpha: .10),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => setState(() => selected = key),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Container(width: 46, height: 46, decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [color, Color.lerp(color, const Color(0xFF35D69A), .55)!]),
                boxShadow: [BoxShadow(color: color.withValues(alpha: .18), blurRadius: 12, offset: const Offset(0, 5))],
              ), child: Icon(iconFor(key), color: Colors.white, size: 23)),
              Icon(Icons.arrow_outward_rounded, color: color.withValues(alpha: .75), size: 19),
            ]),
            const SizedBox(height: 12),
            Text(moduleTitles[key] ?? key, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, height: 1.25, fontWeight: FontWeight.w800, color: Color(0xFF18324B))),
            const SizedBox(height: 3),
            Text('Open module', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color)),
          ]),
        ),
      ),
    );
  }

  @override Widget build(BuildContext context) {
    if(selected!=null) return Column(children:[
      Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
        decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: Color(0xFFE5EFF7)))),
        child: Row(children:[
          IconButton(onPressed:()=>setState(()=>selected=null),icon:const Icon(Icons.arrow_back_rounded),color:const Color(0xFF087BEF)),
          const SizedBox(width: 5),
          Expanded(child:Text(moduleTitles[selected]??'',style:const TextStyle(fontSize:17,fontWeight:FontWeight.w800,color:Color(0xFF18324B)))),
        ]),
      ),
      Expanded(child:modulePage(selected!)),
    ]);
    final role=ref.watch(authProvider).value?.role ?? 'employee';
    final employeeOnly=role=='employee';
    final visibleGroups=groups.entries.map((g)=>MapEntry(g.key,g.value.where((k)=>
      !employeeOnly || ['attendance','leaves','grievances','feedback'].contains(k)).toList()))
      .where((g)=>g.value.isNotEmpty);
    return LayoutBuilder(builder: (context, constraints) => ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children:[
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFF087BEF), Color(0xFF19BBD8), Color(0xFF35D69A)]),
            boxShadow: [BoxShadow(color: const Color(0xFF087BEF).withValues(alpha: .18), blurRadius: 20, offset: const Offset(0, 9))],
          ),
          child: Row(children:[
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(employeeOnly?'Your workspace':'Business operations',style:const TextStyle(color:Colors.white,fontSize:20,fontWeight:FontWeight.w800)),
              const SizedBox(height:6),
              Text(employeeOnly?'Attendance, leave and employee requests':'All your HR tools, organized in one place',style:TextStyle(color:Colors.white.withValues(alpha:.9),fontSize:12)),
            ])),
            Container(width:54,height:54,decoration:BoxDecoration(color:Colors.white.withValues(alpha:.2),borderRadius:BorderRadius.circular(18)),
              child:const Icon(Icons.grid_view_rounded,color:Colors.white,size:29)),
          ]),
        ),
        const SizedBox(height: 18),
        for(final group in visibleGroups) ...[
          Padding(padding:const EdgeInsets.fromLTRB(2, 7, 2, 12),child:Row(children:[
            Container(width:4,height:19,decoration:BoxDecoration(color:const Color(0xFF087BEF),borderRadius:BorderRadius.circular(4))),
            const SizedBox(width:9),
            Expanded(child:Text(group.key.replaceFirst(RegExp(r'^[A-Z]\. '),''),style:const TextStyle(fontSize:15,fontWeight:FontWeight.w800,color:Color(0xFF18324B)))),
            Text('${group.value.length} modules',style:const TextStyle(fontSize:10,color:Color(0xFF8297AA),fontWeight:FontWeight.w600)),
          ])),
          GridView.builder(
            shrinkWrap:true,
            physics:const NeverScrollableScrollPhysics(),
            itemCount:group.value.length,
            gridDelegate:const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent:250, mainAxisExtent:145,
              crossAxisSpacing:12, mainAxisSpacing:12,
            ),
            itemBuilder:(context,index)=>moduleTile(group.value[index]),
          ),
          const SizedBox(height: 14),
        ],
      ],
    ));
  }
}
