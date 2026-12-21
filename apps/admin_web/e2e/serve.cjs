const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const root = path.resolve('build/web');
const types = {'.wasm':'application/wasm','.js':'text/javascript','.html':'text/html','.json':'application/json','.ttf':'font/ttf'};
http.createServer((req,res)=>{
 const url = new URL(req.url,'http://localhost');
 const name = decodeURIComponent(url.pathname.replace(/^\/admin\//,'')) || 'index.html';
 const file = path.resolve(root,name);
 if (!file.startsWith(root+path.sep) || !fs.existsSync(file) || !fs.statSync(file).isFile()) {
   res.writeHead(404).end();return;
 }
 res.setHeader('Content-Type',types[path.extname(file)]||'application/octet-stream');
 fs.createReadStream(file).pipe(res);
}).listen(4173,'127.0.0.1');
