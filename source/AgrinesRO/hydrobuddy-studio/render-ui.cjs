const fs=require('node:fs'), path=require('node:path');
const {Resvg}=require(process.env.AGRINEST_RESVG);
const ui=path.join(__dirname,'assets','ui');
for(const name of fs.readdirSync(ui).filter(x=>x.endsWith('.svg'))){
 const svg=fs.readFileSync(path.join(ui,name),'utf8');
 const width=name==='brand-logo.svg'?1208:288;
 const png=new Resvg(svg,{fitTo:{mode:'width',value:width}}).render().asPng();
 fs.writeFileSync(path.join(ui,name.replace(/\.svg$/,'.png')),png);
}
