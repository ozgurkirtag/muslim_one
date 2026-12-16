const {aggregate_,apps,metrics,shift_,week_}=require('./Report.js');
const assert=require('node:assert/strict');
const start='20260201', end='20260228';
function line(day, values) {
 const d={DATE:day,APP:Object.keys(apps)[0],AD_UNIT:'test',FORMAT:'BANNER'};
 return {row:{dimensionValues:Object.fromEntries(Object.entries(d).map(([k,value])=>[k,{value}])),
 metricValues:Object.fromEntries(metrics.map((k,i)=>[k,{[i==3?'microsValue':'integerValue']:String(values[i])}]))}};
}
const report=[{header:{}},line(start,[100,80,60,300000]),line(end,[50,10,0,0]),{footer:{matchingRowCount:'2'}}];
const rows=aggregate_(report,start,end);
assert.equal(rows.filter(r=>r[0]==='Gün').length,84);
assert.deepEqual(rows.find(r=>r[0]==='Ay'&&r[4]).slice(4,11),[150,90,60,.6,60/90,5,.3]);
assert.equal(week_('20260101'),'20251229');
assert.equal(shift_('20240301',-1),'20240229');
assert.throws(()=>aggregate_(report.slice(0,-1),start,end));
assert.throws(()=>aggregate_([...report.slice(0,-1),{footer:{matchingRowCount:3}}],start,end));
assert.equal(rows.find(r=>r[0]==='Gün'&&r[4]===50)[11],'Gösterim yok');
