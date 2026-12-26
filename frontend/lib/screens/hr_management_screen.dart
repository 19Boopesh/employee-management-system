import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/api.dart';
import '../core/providers.dart';

class HrManagementScreen extends ConsumerStatefulWidget {
  const HrManagementScreen({super.key});
  @override
  ConsumerState<HrManagementScreen> createState() => _HrManagementScreenState();
}

class _HrManagementScreenState extends ConsumerState<HrManagementScreen> with SingleTickerProviderStateMixin {
  late final TabController tabs = TabController(length: 4, vsync: this);
  @override
  void dispose() { tabs.dispose(); super.dispose(); }
  Future<List<dynamic>> load(String path) async => (await ref.read(apiProvider).dio.get('/hr/$path')).data as List;
  void msg(Object e) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errMsg(e))));
  Future<void> addDesignation([Map? item]) async {
    final title=TextEditingController(text:item?['title']??'');
    final desc=TextEditingController(text:item?['description']??'');
    final grade=TextEditingController(text:item?['salary_grade']??'');
    final min=TextEditingController(text:'${item?['min_salary']??0}');
    final max=TextEditingController(text:'${item?['max_salary']??0}');
    await showDialog(context:context,builder:(ctx)=>AlertDialog(
      title:Text(item==null?'Add designation':'Edit designation'),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        TextField(controller:title,decoration:const InputDecoration(labelText:'Job title')),
        TextField(controller:desc,decoration:const InputDecoration(labelText:'Job description')),
        TextField(controller:grade,decoration:const InputDecoration(labelText:'Salary grade')),
        TextField(controller:min,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Minimum salary')),
        TextField(controller:max,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Maximum salary (0 = no limit)')),
      ])),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),
        FilledButton(onPressed:()async{try{
          final body={'title':title.text.trim(),'description':desc.text.trim(),'salary_grade':grade.text.trim(),
            'min_salary':double.tryParse(min.text)??0,'max_salary':double.tryParse(max.text)??0};
          final dio=ref.read(apiProvider).dio;
          if(item==null){await dio.post('/hr/designations',data:body);}else{await dio.put('/hr/designations/${item['id']}',data:body);}
          if(ctx.mounted)Navigator.pop(ctx);setState((){});
        }catch(e){msg(e);}},child:const Text('Save')),
      ],
    ));
  }
  Future<void> changeRole(Map user) async {
    String role=user['role'];
    await showDialog(context:context,builder:(ctx)=>AlertDialog(
      title:Text('Change role · ${user['email']}'),
      content:DropdownButtonFormField<String>(value:role,items:const[
        DropdownMenuItem(value:'hr_manager',child:Text('HR Manager')),
        DropdownMenuItem(value:'team_leader',child:Text('Team Leader')),
        DropdownMenuItem(value:'employee',child:Text('Employee')),
      ],onChanged:(v){if(v!=null)role=v;}),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),
        FilledButton(onPressed:()async{try{
          await ref.read(apiProvider).dio.patch('/hr/roles/${user['id']}',data:{'role':role});
          if(ctx.mounted)Navigator.pop(ctx);setState((){});
        }catch(e){msg(e);}},child:const Text('Update')),
      ],
    ));
  }
  Future<void> startFlow(List employees,{required bool onboarding}) async {
    int? employeeId; final reason=TextEditingController();
    await showDialog(context:context,builder:(ctx)=>AlertDialog(
      title:Text(onboarding?'Start onboarding':'Initiate resignation'),
      content:Column(mainAxisSize:MainAxisSize.min,children:[
        DropdownButtonFormField<int>(decoration:const InputDecoration(labelText:'Employee'),
          items:[for(final e in employees)DropdownMenuItem(value:e['id'] as int,child:Text('${e['first_name']} ${e['last_name']}'))],
          onChanged:(v)=>employeeId=v),
        if(!onboarding)TextField(controller:reason,decoration:const InputDecoration(labelText:'Resignation reason')),
      ]),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),
        FilledButton(onPressed:()async{if(employeeId==null)return;try{
          if(onboarding){await ref.read(apiProvider).dio.post('/hr/onboarding',data:{'employee_id':employeeId});}
          else{await ref.read(apiProvider).dio.post('/hr/offboarding',data:{'employee_id':employeeId,'reason':reason.text});}
          if(ctx.mounted)Navigator.pop(ctx);setState((){});
        }catch(e){msg(e);}},child:const Text('Create')),
      ],
    ));
  }
  Future<void> editOnboarding(Map r) async {
    bool docs=r['documents_submitted']==true, formal=r['joining_formalities']==true;
    String status=r['status']??'pending'; final notes=TextEditingController(text:r['notes']??'');
    await showDialog(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setS)=>AlertDialog(
      title:Text('Onboarding · ${r['first_name']} ${r['last_name']}'),
      content:Column(mainAxisSize:MainAxisSize.min,children:[
        CheckboxListTile(value:docs,title:const Text('Documents submitted'),onChanged:(v)=>setS(()=>docs=v??false)),
        CheckboxListTile(value:formal,title:const Text('Joining formalities completed'),onChanged:(v)=>setS(()=>formal=v??false)),
        DropdownButtonFormField<String>(value:status,decoration:const InputDecoration(labelText:'Status'),
          items:const[DropdownMenuItem(value:'pending',child:Text('Pending')),DropdownMenuItem(value:'in_progress',child:Text('In progress')),DropdownMenuItem(value:'completed',child:Text('Completed'))],
          onChanged:(v){if(v!=null)setS(()=>status=v);}),
        TextField(controller:notes,decoration:const InputDecoration(labelText:'Notes')),
      ]),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),
        FilledButton(onPressed:()async{try{
          await ref.read(apiProvider).dio.put('/hr/onboarding/${r['id']}',data:{
            'documents_submitted':docs,'joining_formalities':formal,'checklist':r['checklist']??[],
            'notes':notes.text,'status':status});
          if(ctx.mounted)Navigator.pop(ctx);setState((){});
        }catch(e){msg(e);}},child:const Text('Save')),
      ],
    )));
  }
  Future<void> editOffboarding(Map r) async {
    final reason=TextEditingController(text:r['reason']??'');
    final exit=TextEditingController(text:r['exit_interview']??'');
    String clearance=r['clearance_status']??'pending', status=r['status']??'initiated';
    bool certificate=r['experience_certificate']==true;
    await showDialog(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setS)=>AlertDialog(
      title:Text('Offboarding · ${r['first_name']} ${r['last_name']}'),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        TextField(controller:reason,decoration:const InputDecoration(labelText:'Resignation reason')),
        TextField(controller:exit,decoration:const InputDecoration(labelText:'Exit interview notes'),maxLines:3),
        DropdownButtonFormField<String>(value:clearance,decoration:const InputDecoration(labelText:'Clearance'),
          items:const[DropdownMenuItem(value:'pending',child:Text('Pending')),DropdownMenuItem(value:'in_progress',child:Text('In progress')),DropdownMenuItem(value:'completed',child:Text('Completed'))],
          onChanged:(v){if(v!=null)setS(()=>clearance=v);}),
        CheckboxListTile(value:certificate,title:const Text('Experience certificate issued'),onChanged:(v)=>setS(()=>certificate=v??false)),
        DropdownButtonFormField<String>(value:status,decoration:const InputDecoration(labelText:'Offboarding status'),
          items:const[DropdownMenuItem(value:'initiated',child:Text('Initiated')),DropdownMenuItem(value:'in_progress',child:Text('In progress')),DropdownMenuItem(value:'completed',child:Text('Completed'))],
          onChanged:(v){if(v!=null)setS(()=>status=v);}),
      ])),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),
        FilledButton(onPressed:()async{try{
          await ref.read(apiProvider).dio.put('/hr/offboarding/${r['id']}',data:{
            'reason':reason.text,'exit_interview':exit.text,'clearance_status':clearance,
            'experience_certificate':certificate,'status':status,
            'resignation_date':r['resignation_date'],'last_working_date':r['last_working_date']});
          if(ctx.mounted)Navigator.pop(ctx);setState((){});
        }catch(e){msg(e);}},child:const Text('Save')),
      ],
    )));
  }
  Widget listing(String path,Widget Function(List<dynamic>) content)=>FutureBuilder<List<dynamic>>(
    key:ValueKey('$path-${DateTime.now().millisecondsSinceEpoch~/2}'),future:load(path),
    builder:(c,s){if(s.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
      if(s.hasError)return Center(child:Text(errMsg(s.error!)));return content(s.data??[]);});
  @override
  Widget build(BuildContext context)=>Column(children:[
    TabBar(controller:tabs,isScrollable:true,tabs:const[
      Tab(text:'Designations'),Tab(text:'Roles & Permissions'),Tab(text:'Onboarding'),Tab(text:'Offboarding')]),
    Expanded(child:TabBarView(controller:tabs,children:[
      listing('designations',(rows)=>Column(children:[
        Align(alignment:Alignment.centerRight,child:Padding(padding:const EdgeInsets.all(10),child:FilledButton.icon(onPressed:()=>addDesignation(),icon:const Icon(Icons.add),label:const Text('Add designation')))),
        Expanded(child:rows.isEmpty?const Center(child:Text('No designations.')):ListView(children:[for(final r in rows)Card(child:ListTile(
          title:Text(r['title']),subtitle:Text('${r['salary_grade']} · ${r['min_salary']} - ${r['max_salary']}'),
          trailing:PopupMenuButton<String>(onSelected:(v)async{if(v=='edit')await addDesignation(r);if(v=='delete'){try{await ref.read(apiProvider).dio.delete('/hr/designations/${r['id']}');setState((){});}catch(e){msg(e);}}},
            itemBuilder:(_)=>const[PopupMenuItem(value:'edit',child:Text('Edit')),PopupMenuItem(value:'delete',child:Text('Delete'))]),
        ))]))
      ])),
      listing('roles',(rows)=>ListView(children:[for(final r in rows)Card(child:ListTile(
        title:Text('${r['first_name']??''} ${r['last_name']??''}'.trim().isEmpty?r['email']:'${r['first_name']} ${r['last_name']}'),
        subtitle:Text('${r['email']} · ${r['role']}'),
        trailing:r['role']=='admin'?const Chip(label:Text('Admin')):TextButton(onPressed:()=>changeRole(r),child:const Text('Change role')),
      ))])),
      Column(children:[
        Align(alignment:Alignment.centerRight,child:Padding(padding:const EdgeInsets.all(10),child:FilledButton.icon(onPressed:()async{
          final e=(await ref.read(apiProvider).dio.get('/employees')).data as List;await startFlow(e,onboarding:true);
        },icon:const Icon(Icons.add),label:const Text('Start onboarding')))),
        Expanded(child:listing('onboarding',(rows)=>rows.isEmpty?const Center(child:Text('No onboarding records.')):ListView(children:[for(final r in rows)Card(child:ListTile(
          title:Text('${r['first_name']} ${r['last_name']}'),trailing:TextButton(onPressed:()=>editOnboarding(r),child:const Text('Update')),subtitle:Text('Documents: ${r['documents_submitted']?'Submitted':'Pending'} · Joining: ${r['joining_formalities']?'Done':'Pending'} · ${r['status']}'),
        ))])))
      ]),
      Column(children:[
        Align(alignment:Alignment.centerRight,child:Padding(padding:const EdgeInsets.all(10),child:FilledButton.icon(onPressed:()async{
          final e=(await ref.read(apiProvider).dio.get('/employees')).data as List;await startFlow(e,onboarding:false);
        },icon:const Icon(Icons.logout),label:const Text('Initiate offboarding')))),
        Expanded(child:listing('offboarding',(rows)=>rows.isEmpty?const Center(child:Text('No offboarding records.')):ListView(children:[for(final r in rows)Card(child:ListTile(
          title:Text('${r['first_name']} ${r['last_name']}'),trailing:TextButton(onPressed:()=>editOffboarding(r),child:const Text('Update')),subtitle:Text('Clearance: ${r['clearance_status']} · Certificate: ${r['experience_certificate']?'Issued':'Pending'} · ${r['status']}'),
        ))])))
      ]),
    ]))
  ]);
}
