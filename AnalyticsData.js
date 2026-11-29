.pragma library

function dateKey(date) {
    return date.getFullYear() + "-" + String(date.getMonth()+1).padStart(2,"0") + "-" + String(date.getDate()).padStart(2,"0")
}
function date(value) {
    var parts=String(value).split("-").map(Number)
    return new Date(parts[0],parts[1]-1,parts[2],12)
}
function addDays(value, amount) { var d=new Date(value);d.setDate(d.getDate()+amount);return d }
function number(map,key) { var n=Number((map||{})[key]||0);return isFinite(n) ? Math.max(0,n) : 0 }
function duration(value) {
    if (!(Number(value)>0)) return "0m"
    var minutes=Math.floor(Math.max(0,Number(value)||0)/60)
    return minutes>=60 ? Math.floor(minutes/60)+"h "+(minutes%60)+"m" : minutes ? minutes+"m" : "<1m"
}
function shortNumber(n) { return n>=1000000 ? (n/1000000).toFixed(1)+"m" : n>=1000 ? (n/1000).toFixed(n<10000?1:0)+"k" : String(Math.round(n)) }
function span(mode,anchor) {
    var a=date(anchor),start,end
    if(mode==="year") {start=new Date(a.getFullYear(),0,1,12);end=new Date(a.getFullYear(),11,31,12)}
    else if(mode==="month") {start=new Date(a.getFullYear(),a.getMonth(),1,12);end=new Date(a.getFullYear(),a.getMonth()+1,0,12)}
    else {start=addDays(a,-((a.getDay()+6)%7));end=addDays(start,6)}
    return {start:start,end:end}
}
function shift(mode,anchor,amount) {
    var d=date(anchor)
    if(mode==="year") d=new Date(d.getFullYear()+amount,0,1,12)
    else if(mode==="month") d=new Date(d.getFullYear(),d.getMonth()+amount,1,12)
    else d=addDays(d,amount*7)
    return dateKey(d)
}
function totals(start,end,words,typing,tracked) {
    var result={words:0,seconds:0,tracked:0,days:0,active:0,best:0,bestDate:""}
    for(var d=new Date(start);d<=end;d=addDays(d,1)) {
        var key=dateKey(d),value=number(words,key)
        result.words+=value;result.seconds+=number(typing,key);result.tracked+=number(tracked,key);result.days++
        if(value>0) result.active++
        if(value>result.best) {result.best=value;result.bestDate=key}
    }
    result.pauses=Math.max(0,result.tracked-result.seconds)
    result.average=result.days ? result.words/result.days : 0
    return result
}
function period(mode,anchor,today,words,typing,tracked) {
    var range=span(mode,anchor),now=date(today),end=range.end>now ? now : range.end
    var result=totals(range.start,end,words,typing,tracked)
    var previous=span(mode,shift(mode,anchor,-1))
    var previousEnd=addDays(previous.start,Math.max(0,result.days-1))
    if(previousEnd>previous.end) previousEnd=previous.end
    var before=totals(previous.start,previousEnd,words,typing,tracked)
    result.comparisonDays=Math.min(result.days,before.days)
    var comparable=result.comparisonDays?totals(range.start,addDays(range.start,result.comparisonDays-1),words,typing,tracked).words:0
    result.change=before.words>0&&result.comparisonDays ? (comparable-before.words)/before.words*100 : null
    result.previousWords=result.comparisonDays?before.words:0
    result.start=dateKey(range.start);result.end=dateKey(range.end)
    result.title=mode==="year" ? String(range.start.getFullYear()) : mode==="month" ? range.start.toLocaleDateString(Qt.locale(),"MMMM yyyy") : range.start.toLocaleDateString(Qt.locale(),"MMM d")+" – "+range.end.toLocaleDateString(Qt.locale(),"MMM d, yyyy")
    result.points=[]
    if(mode==="year") {
        for(var m=0;m<12;m++) {
            var first=new Date(range.start.getFullYear(),m,1,12),last=new Date(range.start.getFullYear(),m+1,0,12)
            var sums=totals(first,last>now?now:last,words,typing,tracked)
            result.points.push({key:dateKey(first),label:first.toLocaleDateString(Qt.locale(),"MMM"),words:sums.words,seconds:sums.seconds,future:first>now})
        }
    } else {
        for(var p=new Date(range.start);p<=range.end;p=addDays(p,1)) {
            var k=dateKey(p)
            result.points.push({key:k,label:mode==="week"?p.toLocaleDateString(Qt.locale(),"ddd"):String(p.getDate()),words:p>now?0:number(words,k),seconds:p>now?0:number(typing,k),future:p>now})
        }
    }
    return result
}
function yearCalendar(year,today,words,typing) {
    var first=new Date(year,0,1,12),last=new Date(year,11,31,12),start=addDays(first,-((first.getDay()+6)%7))
    var columns=[],months=[],max=0,total=0,active=0
    for(var w=0;w<54;w++) {
        var week=[]
        for(var r=0;r<7;r++) {
            var d=addDays(start,w*7+r),key=dateKey(d),inside=d.getFullYear()===year,future=key>today,value=inside&&!future?number(words,key):0
            if(inside&&d.getDate()===1) months.push({column:w,label:d.toLocaleDateString(Qt.locale(),"MMM")})
            if(inside) {max=Math.max(max,value);total+=value;if(value>0) active++}
            week.push({key:key,words:value,seconds:inside&&!future?number(typing,key):0,inside:inside,future:future,today:key===today})
        }
        columns.push(week)
        if(addDays(start,(w+1)*7)>last) break
    }
    return {columns:columns,months:months,max:max,total:total,active:active,year:year}
}
function letters(counts) {
    var entries=[],total=0
    for(var i=0;i<26;i++) {var key=String.fromCharCode(65+i),count=number(counts,key);total+=count;entries.push({key:key,count:count})}
    entries.sort(function(a,b){return b.count-a.count || a.key.localeCompare(b.key)})
    var entropy=0,top=0
    entries.forEach(function(item,index){item.share=total?item.count/total:0;if(item.share)entropy-=item.share*Math.log(item.share)/Math.LN2;if(index<5)top+=item.count})
    var slices=entries.slice(0,5).filter(function(item){return item.count>0})
    var rest=entries.slice(5).reduce(function(sum,item){return sum+item.count},0)
    if(rest>0) slices.push({key:"Other",count:rest,share:rest/total})
    return {entries:entries,total:total,slices:slices,entropy:entropy,topShare:total?top/total:0}
}
function currentStreak(words,today) {
    var d=date(today),n=0
    if(!number(words,dateKey(d))) d=addDays(d,-1)
    while(number(words,dateKey(d))>0) {n++;d=addDays(d,-1)}
    return n
}
function milestones(words,keys,best,streak) {
    var specs=[
        ["First 100","Estimated words",words,100],["First 1K","Estimated words",words,1000],
        ["10K Club","Estimated words",words,10000],["100K Club","Estimated words",words,100000],
        ["Million words","Estimated words",words,1000000],["Keysmith","Key presses",keys,100000],
        ["Key hoarder","Key presses",keys,1000000],["Big day","Words in one day",best,5000],
        ["Monster day","Words in one day",best,10000],["Week warrior","Longest streak",streak,7],
        ["Month warrior","Longest streak",streak,30],["Century streak","Longest streak",streak,100]
    ]
    return specs.map(function(x){return {name:x[0],detail:x[1],value:x[2],target:x[3],progress:Math.min(1,x[2]/x[3]),unlocked:x[2]>=x[3]}})
}
function nextMilestone(items) {
    var locked=items.filter(function(item){return !item.unlocked})
    locked.sort(function(a,b){return b.progress-a.progress || a.target-b.target})
    return locked.length?locked[0]:null
}
