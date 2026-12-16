// Bound only to the owner's private, dedicated spreadsheet. No stored secrets.
const publisher = 'pub-7094485651472008';
const apps = Object.fromEntries(Object.entries({
  '4134649682': 'Muslim One', '6664355549': '10 Sec Rush', '1952328186': 'Maaş Asistanı'
}).map(([id, name]) => ['ca-app-' + publisher + '~' + id, name]));
const metrics = ['AD_REQUESTS', 'MATCHED_REQUESTS', 'IMPRESSIONS', 'ESTIMATED_EARNINGS'];

function api_(suffix, body) {
  const url = 'https://admob.googleapis.com/v1/accounts/' + publisher + suffix;
  const opts = {headers:{Authorization:'Bearer ' + ScriptApp.getOAuthToken()},
    followRedirects:false, muteHttpExceptions:true};
  if (body) Object.assign(opts,{method:'post', contentType:'application/json', payload:JSON.stringify(body)});
  for (let i=0;i<3;i++) {
    const res=UrlFetchApp.fetch(url,opts), code=res.getResponseCode();
    if (code===200) return JSON.parse(res.getContentText());
    if (code!==429 && code<500) throw Error('AdMob HTTP ' + code);
    Utilities.sleep(1000 * (2 ** i));
  }
  throw Error('AdMob temporarily unavailable');
}

function date_(s) {
  return {year:+s.slice(0,4),month:+s.slice(4,6),day:+s.slice(6,8)};
}
function shift_(s,offset) {
  const d=date_(s);
  return new Date(Date.UTC(d.year,d.month-1,d.day+offset)).toISOString().slice(0,10).replace(/-/g,'');
}
function week_(s) {
  const d=date_(s);
  return shift_(s,-((new Date(Date.UTC(d.year,d.month-1,d.day)).getUTCDay()+6)%7));
}
function aggregate_(stream, start, end) {
  const footer=stream[stream.length-1].footer;
  if (!stream[0].header || !footer || (footer.warnings||[]).some(w=>w.type!=='DATA_DELAYED') ||
      Number(footer.matchingRowCount||0)>stream.length-2) throw Error('Incomplete report');
  const groups = new Map();
  function add(period, date, app, unit, values) {
    const fields=[period,date,app,unit], key=JSON.stringify(fields);
    if(!groups.has(key)) groups.set(key,[...fields,0,0,0,0]);
    const row=groups.get(key);
    values.forEach((v,i)=>row[i+4]+=v);
  }
  for(let day=start;day<=end;day=shift_(day,1)) {
    for(const app of Object.values(apps)) {
      add('Gün',day,app,'',[]);
      add('Hafta',week_(day),app,'',[]);
      add('Ay',day.slice(0,6),app,'',[]);
    }
  }
  for (const {row} of stream.slice(1,-1)) {
    const d=row.dimensionValues, day=d.DATE.value, app=apps[d.APP.value];
    if(!app || day<start || day>end) throw Error('Unexpected report scope');
    const values=metrics.map((m,i)=>Number(row.metricValues[m][i===3?'microsValue':'integerValue']||0));
    if(!values.every(Number.isSafeInteger)) throw Error('Invalid metric');
    add('Gün',day,app,'',values);
    add('Hafta',week_(day),app,'',values);
    add('Ay',day.slice(0,6),app,'',values);
    add('Birim',day.slice(0,6),app,d.FORMAT.value+' · '+d.AD_UNIT.value,values);
  }
  return Array.from(groups.values(),([p,d,a,u,r,m,i,e])=>[
    p,d,a,u,r,m,i,r?m/r:'',m?i/m:'',i?e/1000/i:'',e/1e6,
    !r?'İstek yok':!m?'Eşleşme yok':!i?'Gösterim yok':
    r<30?'Az veri':r-m>m-i?'Önce eşleşmeyi incele':'Önce yüklenen reklamları incele'
  ]).sort((a,b)=>b[1].localeCompare(a[1])||a[2].localeCompare(b[2]));
}

function refreshAdMob() {
  const lock=LockService.getScriptLock();
  if(!lock.tryLock(5000)) return;
  try {
    const account=api_('');
    if(account.publisherId!==publisher) throw Error('Publisher mismatch');
    const today=Utilities.formatDate(new Date(),account.reportingTimeZone,'yyyyMMdd');
    const end=shift_(today,-1), start=shift_(today,-90).slice(0,6)+'01';
    const spec={dateRange:{startDate:date_(start),endDate:date_(end)},
      dimensions:['DATE','APP','FORMAT','AD_UNIT'],metrics,
      dimensionFilters:[{dimension:'APP',matchesAny:{values:Object.keys(apps)}}],
      localizationSettings:{currencyCode:account.currencyCode}};
    const report=api_('/networkReport:generate',{reportSpec:spec});
    const data=aggregate_(report,start,end);
    const book=SpreadsheetApp.getActiveSpreadsheet();
    for(const period of ['Gün','Hafta','Ay','Birim']) {
      const name='AdMob · '+period;
      const sheet=book.getSheetByName(name)||book.insertSheet(name);
      const rows=data.filter(row=>row[0]===period);
      const from=period==='Gün'?start:period==='Hafta'?week_(start):start.slice(0,6);
      if(sheet.getLastRow()>1){
        const prior=sheet.getRange(2,1,sheet.getLastRow()-1,12).getValues();
        for(const r of prior) if(r[0]===period && (String(r[1])<from ||
           (period==='Hafta' && String(r[1])===from && start!==from))){
          const index=rows.findIndex(x=>x[1]===String(r[1])&&x[2]===r[2]&&x[3]===r[3]);
          if(index>=0) rows[index]=r;
          else rows.push(r);
        }
      }
      if(sheet.getMaxRows()<=rows.length) sheet.insertRowsAfter(sheet.getMaxRows(),rows.length-sheet.getMaxRows()+50);
      const title=['Dönem','Tarih', 'Uygulama','Tür / Birim','İstek','Eşleşen','Gösterim','Eşleşme %',
        'Gösterim %','eCPM','Tahmini '+account.currencyCode,'İlk kontrol'];
      const count=sheet.getLastRow();
      sheet.getRange(1,1,1+rows.length,title.length).setValues([title,...rows]);
      if(count>rows.length+1) sheet.getRange(rows.length+2,1,count-rows.length-1,title.length).clearContent();
      sheet.setFrozenRows(1);
      sheet.getRange('A1:L1').setBackground('#152024').setFontColor('#ffe3a1').setFontWeight('bold');
      sheet.getRange('A1').setNote(start+' – '+end+' · '+account.reportingTimeZone+' · İlk hafta ve son dönem eksik olabilir');
      if(rows.length) {
        sheet.getRange(2,8,rows.length,2).setNumberFormat('0.00%');
        sheet.getRange(2,10,rows.length,2).setNumberFormat('0.0000');
      }
      [84,96,132,period==='Birim'?395:90,66,80,87,95,108,89,115,230].forEach((w,i)=>sheet.setColumnWidth(i+1,w));
    }
    overview_(book,data,end,account);
  } finally {lock.releaseLock();}
}
function installAdMob() {
  refreshAdMob();
  if(!ScriptApp.getProjectTriggers().some(t=>t.getHandlerFunction()==='refreshAdMob'))
    ScriptApp.newTrigger('refreshAdMob').timeBased().atHour(9).everyDays(1).create();
}
if(typeof module!=='undefined') module.exports={aggregate_,apps,metrics,shift_,week_};

function overview_(book,data,end,account){
  const empty=book.getSheetByName('Sayfa1');
  if(!book.getSheetByName('Özet')&&empty&&empty.getLastRow()===0) empty.setName('Özet');
  const sheet=book.getSheetByName('Özet')||book.insertSheet('Özet',0);
  const fmt=s=>s.slice(6)+'.'+s.slice(4,6)+'.'+s.slice(0,4);
  const date=Utilities.formatDate(new Date(),'Europe/Istanbul','dd.MM.yyyy HH:mm');
  const daily=data.filter(r=>r[0]==='Gün');
  const navy='#112c31',gold='#f4d38b',teal='#126c62';
  const wide=(n,text,bg,fg,size)=>sheet.getRange(n,1,1,8).merge().setValue(text).setBackground(bg).setFontColor(fg).setFontSize(size).setFontWeight('bold').setHorizontalAlignment('left');
  sheet.setHiddenGridlines(true);
  sheet.setFrozenRows(2);
  [173,74,84,87,90,90,90,102].forEach((w,i)=>sheet.setColumnWidth(i+1,w));
  sheet.setRowHeights(1,30,27);
  sheet.setRowHeight(1,44);
  sheet.getRange('A1:H30').setFontFamily('Arial').setVerticalAlignment('middle');
  wide(1,'   KIRTAG APPS     /     AdMob Ağı     •     '+account.currencyCode,navy,gold,15);
  wide(2,'   Son güncelleme   '+date+' (İstanbul)       •       Veriler '+fmt(end)+' dahil       •       '+account.reportingTimeZone,'#e0ebe8',navy,10);
  const periods=[['Dün',end],['Son 7 gün',shift_(end,-6)],['Son 30 gün',shift_(end,-29)],['Ay başından son kapalı güne',end.slice(0,6)+'01']];
  periods.forEach(([title,start],j)=>{
    const n=3+j*(Object.keys(apps).length+3);
    const stats=name=>{
      const sums=[0,0,0,0];
      daily.filter(row=>row[1]>=start&&row[1]<=end&&(!name||name===row[2])).forEach(row=>[4,5,6,10].forEach((k,i)=>sums[i]+=row[k]));
      const [r,m,i,e]=sums;
      return [name||'Toplam',r,m,i,r?m/r:'',m?i/m:'',i?e*1000/i:'',e];
    };
    wide(n,'   '+title+'      /      '+fmt(start)+' – '+fmt(end),navy,'#ffffff',11);
    sheet.getRange(n+1,1,1,8).setValues([['Uygulama','İstek','Eşleşen','Gösterim','Eşleşme','Gösterim %','eCPM','Gelir']]).setBackground('#d8e5e2').setFontColor(navy).setFontWeight('bold');
    const rows=Object.values(apps).map(stats);
    rows.push(stats(''));
    sheet.getRange(n+2,1,rows.length,8).setValues(rows).setBackground('#f5f8f7').setFontColor(navy);
    sheet.getRange(n+2,5,rows.length,2).setNumberFormat('0.00%');
    sheet.getRange(n+2,7,rows.length,2).setNumberFormat('0.0000');
    sheet.getRange(n+1+rows.length,1,1,8).setBackground('#f6ebd3').setFontWeight('bold');
    sheet.getRange(n+2,8,rows.length,1).setFontColor(teal).setFontWeight('bold');
  });
  wide(3+4*(Object.keys(apps).length+3),'   Eşleşme = eşleşen / istek     •     Gösterim % = gösterim / eşleşen     •     Gelir tahminidir.','#e0ebe8',navy,10);
}
