.pragma library

function hex(value) {
    var text=String(value||"").trim().toLowerCase()
    if(/^#[0-9a-f]{8}$/.test(text))text="#"+text.slice(3)
    if(/^#[0-9a-f]{3}$/.test(text))text="#"+text[1]+text[1]+text[2]+text[2]+text[3]+text[3]
    return /^#[0-9a-f]{6}$/.test(text)?text:null
}
function unique(values) {
    var seen={},result=[]
    values.forEach(function(value){var color=hex(value);if(color&&!seen[color]){seen[color]=true;result.push(color)}})
    return result
}
function parse(text) {
    var colors=[]
    String(text||"").split("\n").forEach(function(line){
        var match=line.match(/^\s*[A-Za-z0-9_-]+\s*=\s*["']?(#[0-9a-fA-F]{6}(?![0-9a-fA-F])|#[0-9a-fA-F]{3}(?![0-9a-fA-F]))/)
        if(match)colors.push(match[1])
    })
    return unique(colors)
}
function linear(value) { return value<=0.04045?value/12.92:Math.pow((value+0.055)/1.055,2.4) }
function rgb(color) {return [parseInt(color.slice(1,3),16)/255,parseInt(color.slice(3,5),16)/255,parseInt(color.slice(5,7),16)/255]}
function luminance(color) {var c=rgb(color);return .2126*linear(c[0])+.7152*linear(c[1])+.0722*linear(c[2])}
function sorted(colors) {return colors.slice().sort(function(a,b){return luminance(a)-luminance(b)||a.localeCompare(b)})}
function encode(channel) {
    var srgb=channel<=.0031308?channel*12.92:1.055*Math.pow(channel,1/2.4)-.055
    return Math.round(Math.max(0,Math.min(1,srgb))*255).toString(16).padStart(2,"0")
}
function blend(a,b,t) {
    var x=rgb(a),y=rgb(b),color="#"
    for(var i=0;i<3;i++)color+=encode(linear(x[i])*(1-t)+linear(y[i])*t)
    return color
}
function palette(text,fallback) {
    var colors=sorted(parse(text)),roles=sorted(unique(fallback||[]))
    if(!colors.length)colors=roles.slice()
    if(colors.length===1)colors=sorted(unique(roles.concat(colors)))
    if(colors.length<2) {
        var base=colors[0]||"#808080"
        // Degenerate monochrome palettes still get derived tonal endpoints.
        colors=[blend(base,"#000000",.85),base,blend(base,"#ffffff",.85)]
    }
    if(colors.length<10&&luminance(colors[colors.length-1])-luminance(colors[0])<.08)
        colors=sorted(unique(colors.concat(roles)))
    // Background/shadow tokens are theme colors too, but make a segment look
    // missing. Select visible swatches before sampling the ten-color palette.
    var minimum=Math.min(.08,luminance(colors[colors.length-1])*.3)
    colors=colors.filter(function(color){return luminance(color)>=minimum})
    var result=[]
    for(var step=0;step<10;step++) {
        var position=step*(colors.length-1)/9
        if(colors.length>=10)result.push(colors[Math.round(position)])
        else {var left=Math.floor(position),right=Math.min(colors.length-1,left+1);result.push(blend(colors[left],colors[right],position-left))}
    }
    // Fixed interleave balances dark, midtone and bright colors without shuffling
    // when volume changes or the popup reopens.
    var order=[4,7,2,8,5,1,6,3,9,0]
    return order.map(function(index){return result[index]})
}

// Semantic accents keep actions consistent when switching Omarchy themes.
function accents(text,fallback) {
    var named={}
    String(text||"").split("\n").forEach(function(line){
        var match=line.match(/^\s*([A-Za-z0-9_-]+)\s*=\s*["']?(#[0-9a-fA-F]{6})(?![0-9a-fA-F])/)
        if(match)named[match[1]]=match[2].toLowerCase()
    })
    var base=palette(text,fallback)
    return ["blue","cyan","green","yellow","orange","red","magenta","foreground"].map(function(key,index){return named[key]||named["bright_"+key]||base[index]})
}
