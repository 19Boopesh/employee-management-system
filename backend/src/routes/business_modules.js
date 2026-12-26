const express = require('express');
const { z } = require('zod');
const db = require('../db');
const { auth, adminOrHr } = require('../middleware/auth');
const router = express.Router();
router.use(auth);

const MODULES = {
  attendance: { title:'Attendance Management', fields:['employee_id','attendance_date','check_in','check_out','status','notes'] },
  leaves: { title:'Leave Management', fields:['employee_id','leave_type','from_date','to_date','reason','status','approved_by','remarks'] },
  shifts: { title:'Shift Management', fields:['shift_name','start_time','end_time','employee_id','effective_date','notes'] },
  holidays: { title:'Holiday Management', fields:['holiday_name','holiday_date','holiday_type','description'] },
  overtime: { title:'Overtime Management', fields:['employee_id','work_date','hours','rate_per_hour','amount','status','approved_by','remarks'] },
  payroll: { title:'Payroll Management', fields:['employee_id','pay_month','basic_salary','allowances','deductions','net_salary','status','processed_date'] },
  payslips: { title:'Payslip Management', fields:['employee_id','pay_month','basic_salary','allowances','deductions','net_salary','payslip_number','notes'] },
  loans: { title:'Loan & Advance Management', fields:['employee_id','request_type','amount','emi_amount','installments','start_month','status','remarks'] },
  expenses: { title:'Expense Management', fields:['employee_id','expense_type','expense_date','amount','description','receipt_reference','status','approved_by'] },
  performance: { title:'Performance Management', fields:['employee_id','review_period','reviewer','rating','strengths','improvements','comments'] },
  tasks: { title:'Task Management', fields:['task_title','assigned_to','assigned_by','due_date','priority','status','description'] },
  projects: { title:'Project Management', fields:['project_name','project_code','start_date','end_date','manager','team_members','progress','status','description'] },
  training: { title:'Training & Development', fields:['program_name','employee_id','trainer','start_date','completion_date','skills','status','notes'] },
  announcements: { title:'Announcement Management', fields:['title','message','audience','publish_date','expiry_date','status'] },
  documents: { title:'Employee Document Management', fields:['employee_id','document_type','file_name','file_url','expiry_date','notes'] },
  recruitment: { title:'Recruitment Management', fields:['job_title','department','vacancies','candidate_name','candidate_email','candidate_phone','interview_date','status','notes'] },
  grievances: { title:'Employee Grievance Management', fields:['employee_id','subject','description','priority','assigned_to','status','resolution'] },
  assets: { title:'Asset Management', fields:['employee_id','asset_type','asset_name','asset_code','allocated_date','return_date','condition','status'] },
  feedback: { title:'Employee Feedback', fields:['employee_id','feedback_type','subject','message','rating','status','response'] },
  notifications: { title:'Notification Management', fields:['employee_id','title','message','notification_type','scheduled_at','status'] },
  reports: { title:'Reports & Analytics', fields:['report_name','report_type','period_start','period_end','description'] },
  audit: { title:'Audit Log Management', fields:[] }
};
const privileged = (req,res,next) =>
  ['admin','hr_manager','team_leader'].includes(req.user.role) ? next() : res.status(403).json({error:'Manager access required'});
const num = (v) => v === '' || v == null ? null : Number(v);
const clean = (key, input) => {
  const allowed = MODULES[key].fields;
  const out = {};
  for (const field of allowed) if (input[field] !== undefined) out[field] = input[field];
  if (key === 'attendance' && out.check_in && out.check_out) {
    const a = new Date(`1970-01-01T${out.check_in}:00Z`), b = new Date(`1970-01-01T${out.check_out}:00Z`);
    if (!Number.isNaN(+a) && !Number.isNaN(+b)) out.working_hours = Math.max(0, (+b - +a) / 3600000).toFixed(2);
  }
  if (key === 'overtime' && out.hours !== undefined && out.rate_per_hour !== undefined)
    out.amount = (Number(out.hours || 0) * Number(out.rate_per_hour || 0)).toFixed(2);
  if (['payroll','payslips'].includes(key) && (out.basic_salary !== undefined || out.allowances !== undefined || out.deductions !== undefined))
    out.net_salary = (Number(out.basic_salary || 0) + Number(out.allowances || 0) - Number(out.deductions || 0)).toFixed(2);
  if (key === 'projects' && out.progress !== undefined) out.progress = Math.min(100, Math.max(0, Number(out.progress || 0)));
  return out;
};
async function audit(req, action, key, id, details={}) {
  await db.query(`INSERT INTO audit_logs(user_id,action,module_key,record_id,details,ip_address)
    VALUES($1,$2,$3,$4,$5,$6)`,
    [req.user.id, action, key, id || null, JSON.stringify(details), req.ip || null]);
}
router.get('/catalog', (req,res) => res.json(Object.entries(MODULES).filter(([k])=>k!=='audit').map(([key,v])=>({key,title:v.title,fields:v.fields}))));
router.get('/reports', privileged, async (req,res) => {
  const { rows } = await db.query(`SELECT module_key, count(*)::int AS total,
    count(*) FILTER (WHERE data->>'status'='pending')::int AS pending
    FROM module_records GROUP BY module_key ORDER BY module_key`);
  const { rows: employees } = await db.query(`SELECT count(*)::int AS total,
    count(*) FILTER (WHERE employment_status='active')::int AS active FROM employees`);
  res.json({modules:rows,employees:employees[0]});
});
router.get('/audit', privileged, async (req,res) => {
  const { rows } = await db.query(`SELECT a.*,u.email FROM audit_logs a LEFT JOIN users u ON u.id=a.user_id ORDER BY a.created_at DESC LIMIT 500`);
  res.json(rows);
});
router.get('/:key', async (req,res) => {
  const {key}=req.params;
  if (!MODULES[key]) return res.status(404).json({error:'Unknown module'});
  if (key==='audit') {
    if (!['admin','hr_manager'].includes(req.user.role)) return res.status(403).json({error:'HR access required'});
    const {rows}=await db.query(`SELECT a.*,u.email FROM audit_logs a LEFT JOIN users u ON u.id=a.user_id ORDER BY a.created_at DESC LIMIT 500`);
    return res.json(rows);
  }
  let sql=`SELECT r.*,e.first_name,e.last_name,e.employee_code FROM module_records r LEFT JOIN employees e ON e.id=r.employee_id WHERE module_key=$1`;
  const args=[key];
  if (!['admin','hr_manager','team_leader'].includes(req.user.role)) {
    const {rows:own}=await db.query('SELECT id FROM employees WHERE user_id=$1',[req.user.id]);
    if (!own[0]) return res.json([]);
    args.push(own[0].id); sql += ` AND r.employee_id=$2`;
  }
  sql += ' ORDER BY r.created_at DESC';
  const {rows}=await db.query(sql,args); res.json(rows);
});
router.post('/:key', async (req,res) => {
  const {key}=req.params;
  if (!MODULES[key] || key==='audit') return res.status(404).json({error:'Unknown module'});
  const selfService = ['attendance','leaves','grievances','feedback'].includes(key);
  if (!['admin','hr_manager','team_leader'].includes(req.user.role) && !selfService)
    return res.status(403).json({error:'You cannot create records in this module'});
  const data=clean(key,req.body||{});
  let employeeId=num(data.employee_id);
  if (!['admin','hr_manager','team_leader'].includes(req.user.role)) {
    const {rows:own}=await db.query('SELECT id FROM employees WHERE user_id=$1',[req.user.id]);
    if (!own[0]) return res.status(400).json({error:'Employee profile not linked to this account'});
    employeeId=own[0].id;
    data.employee_id=employeeId;
  }
  const {rows}=await db.query(`INSERT INTO module_records(module_key,employee_id,data,created_by,updated_by)
    VALUES($1,$2,$3,$4,$4) RETURNING *`,[key,employeeId,JSON.stringify(data),req.user.id]);
  await audit(req,'create',key,rows[0].id,{fields:Object.keys(data)});
  if (['leaves','expenses','overtime','grievances'].includes(key) && data.status==='pending') {
    const {rows:hr}=await db.query("SELECT id FROM users WHERE role IN ('admin','hr_manager')");
    for (const u of hr) await db.query('INSERT INTO notifications(user_id,title,message) VALUES($1,$2,$3)',
      [u.id,`New ${MODULES[key].title} request`,`${MODULES[key].title} record #${rows[0].id} needs review.`]);
  }
  res.status(201).json(rows[0]);
});
router.put('/:key/:id', async (req,res) => {
  const {key,id}=req.params;
  if (!MODULES[key] || key==='audit') return res.status(404).json({error:'Unknown module'});
  const manager=['admin','hr_manager','team_leader'].includes(req.user.role);
  if (!manager && key!=='attendance') return res.status(403).json({error:'Manager access required'});
  const data=clean(key,req.body||{});
  let employeeId=num(data.employee_id);
  let ownershipSql='';
  const args=[employeeId,JSON.stringify(data),req.user.id,id,key];
  if (!manager) {
    const {rows:own}=await db.query('SELECT id FROM employees WHERE user_id=$1',[req.user.id]);
    if (!own[0]) return res.status(400).json({error:'Employee profile not linked to this account'});
    ownershipSql=' AND employee_id=$6';
    args.push(own[0].id);
  }
  const {rows}=await db.query(`UPDATE module_records SET employee_id=COALESCE($1,employee_id),
    data=data || $2::jsonb,updated_by=$3,updated_at=now()
    WHERE id=$4 AND module_key=$5${ownershipSql} RETURNING *`, args);
  if (!rows[0]) return res.status(404).json({error:'Record not found'});
  await audit(req,'update',key,id,{fields:Object.keys(data)});
  res.json(rows[0]);
});
router.delete('/:key/:id', privileged, async (req,res) => {
  const {key,id}=req.params;
  if (!MODULES[key] || key==='audit') return res.status(404).json({error:'Unknown module'});
  const {rowCount}=await db.query('DELETE FROM module_records WHERE id=$1 AND module_key=$2',[id,key]);
  if (!rowCount) return res.status(404).json({error:'Record not found'});
  await audit(req,'delete',key,id);
  res.json({success:true});
});
router.get('/notifications/mine', async (req,res) => {
  const {rows}=await db.query('SELECT * FROM notifications WHERE user_id=$1 ORDER BY created_at DESC LIMIT 100',[req.user.id]);
  res.json(rows);
});
router.patch('/notifications/:id/read', async (req,res) => {
  const {rows}=await db.query('UPDATE notifications SET is_read=true WHERE id=$1 AND user_id=$2 RETURNING *',[req.params.id,req.user.id]);
  if(!rows[0]) return res.status(404).json({error:'Notification not found'});
  res.json(rows[0]);
});
module.exports=router;
