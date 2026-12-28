"""Private token subscriptions served over TLS. Never expose server configs or controller keys."""
import hmac,http.server,json,os,pathlib,re,secrets,socket,socketserver,ssl,stat,subprocess,sys,tempfile,threading,time,urllib.parse
OWNER='SKYBYTE HTTPS subscriptions v1'
FORMATS={'shadowrocket':'shadowrocket-native-subscription.txt','v2rayn':'v2rayn-subscription.txt','clash':'clash-verge.yaml','singbox':'sing-box-client.json'}

def atomic(p,d):
 if p.is_symlink():raise ValueError('Subscription state symlink')
 fd,tmp=tempfile.mkstemp(dir=p.parent)
 try:
  with os.fdopen(fd,'w') as f:json.dump(d,f,indent=2);f.flush();os.fsync(f.fileno())
  os.replace(tmp,p)
 finally:
  if os.path.exists(tmp):os.unlink(tmp)

def read(base):
 p=pathlib.Path(base)/'subscriptions.json'
 if p.parent.is_symlink() or p.is_symlink() or not p.is_file() or p.stat().st_size>1048576:raise ValueError('Unsafe subscription settings')
 d=json.loads(p.read_text())
 if d.get('owner')!=OWNER or d.get('schema')!=1 or type(d['port']) is not int or not 1024<=d['port']<=65535:raise ValueError('Invalid subscription settings')
 if len(d['host'])>253 or not re.fullmatch(r'(?:[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?\.)+[A-Za-z]{2,63}',d['host']):raise ValueError('Invalid subscription hostname')
 # A legacy token map must never authorize a main-node export.
 if 'tokens' in d:
  if 'node_token' in d or not isinstance(d['tokens'],dict):raise ValueError('Ambiguous subscription settings')
  del d['tokens']
  d['node_token']=None
 token=d['node_token']
 if token is not None and (not isinstance(token,str) or not re.fullmatch('[A-Za-z0-9_-]{43}',token)):raise ValueError('Invalid subscription token')
 return d

def authorize(base,token):
 current=read(base)['node_token']
 return bool(current and hmac.compare_digest(current,token))

def links(d):
 token=d['node_token']
 if not token:raise ValueError('Subscription revoked or not issued')
 return {kind:'https://'+d['host']+(':'+str(d['port']) if d['port']!=443 else '')+'/s/'+token+'/'+kind for kind in FORMATS}

def handler(base,manager,exporter=None):
 base=pathlib.Path(base)
 export_lock=threading.Lock()
 def export_fresh():
  sources=[base/'state.json',pathlib.Path('/etc/sing-box/config.json')]
  if (base/'argo-state.json').exists() or (base/'argo-state.json').is_symlink():
   sources.extend([base/'argo-state.json',base/'argo-server.json'])
  if any(p.is_symlink() or not p.is_file() for p in sources):return False
  latest=max(p.stat().st_mtime_ns for p in sources)
  for name in FORMATS.values():
   target=base/name
   if target.is_symlink() or not target.is_file() or target.stat().st_mtime_ns<latest:return False
  return True
 def export():
  with export_lock:
   if export_fresh():return
   subprocess.run(['/bin/bash',str(manager),'--subscription-export'],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,timeout=20,check=True)
 export=exporter or export
 class Handler(http.server.BaseHTTPRequestHandler):
  protocol_version='HTTP/1.1';server_version='SKYBYTE';sys_version=''
  def log_message(self,*_):pass
  def setup(self):
   self.request.settimeout(10)
   if isinstance(self.request,ssl.SSLSocket):self.request.do_handshake()
   super().setup()
  def reply(self,code,payload=b'',headers=None):
   self.send_response(code);self.send_header('Content-Length',str(len(payload)));self.send_header('Cache-Control','no-store');self.send_header('Connection','close')
   for key,value in (headers or {}).items():self.send_header(key,value)
   self.end_headers();self.close_connection=True
   if self.command!='HEAD' and payload:self.wfile.write(payload)
  def do_GET(self):self.deliver()
  def do_HEAD(self):self.deliver()
  def deliver(self):
   try:
    path=urllib.parse.urlsplit(self.path)
    match=re.fullmatch(r'/s/([A-Za-z0-9_-]{43})/(shadowrocket|v2rayn|clash|singbox)',path.path)
    if not match or self.path!=path.path or path.query or path.fragment:return self.reply(404)
    token,kind=match.groups()
    if not authorize(base,token):return self.reply(404)
    if not self.server.allow():return self.reply(429)
    export()
    p=base/FORMATS[kind]
    if base.is_symlink():return self.reply(503)
    # Validate and read the same descriptor across atomic file replacements.
    limit=8*1024*1024
    with os.fdopen(os.open(p,os.O_RDONLY|os.O_NOFOLLOW|os.O_NONBLOCK),'rb') as source:
     info=os.fstat(source.fileno())
     if not stat.S_ISREG(info.st_mode) or info.st_nlink!=1 or not 0<info.st_size<=limit:return self.reply(503)
     payload=source.read(limit+1)
     if len(payload)!=info.st_size:return self.reply(503)
    if not authorize(base,token):return self.reply(404)
    headers={'Content-Type':'application/json' if kind=='singbox' else 'text/yaml; charset=utf-8' if kind=='clash' else 'text/plain; charset=utf-8',
             'X-Content-Type-Options':'nosniff','Content-Disposition':'attachment; filename="'+FORMATS[kind]+'"'}
    self.reply(200,payload,headers)
   except (ValueError,KeyError,TypeError,OSError,subprocess.SubprocessError):self.reply(503)
 return Handler

class Server(socketserver.ThreadingMixIn,http.server.HTTPServer):
 daemon_threads=True;allow_reuse_address=True
 def __init__(self,*args,**kwargs):
  self.slots=threading.BoundedSemaphore(16);self.rate_lock=threading.Lock();self.window=time.monotonic();self.count=0;super().__init__(*args,**kwargs)
 def process_request(self,request,address):
  if not self.slots.acquire(blocking=False):self.shutdown_request(request);return
  try:super().process_request(request,address)
  except BaseException:self.slots.release();raise
 def process_request_thread(self,request,address):
  try:super().process_request_thread(request,address)
  finally:self.slots.release()
 def handle_error(self,*_):pass
 def allow(self):
  # One token, one shared limit across formats and source addresses.
  with self.rate_lock:
   now=time.monotonic()
   if now-self.window>=60:self.window,self.count=now,0
   if self.count>=60:return False
   self.count+=1
   return True
 def get_request(self):
  request,address=self.socket.accept();request.settimeout(10)
  try:return (self.context.wrap_socket(request,server_side=True,do_handshake_on_connect=False),address) if hasattr(self,'context') else (request,address)
  except BaseException:request.close();raise

class DualServer(Server):
 address_family=socket.AF_INET6
 def server_bind(self):self.socket.setsockopt(socket.IPPROTO_IPV6,socket.IPV6_V6ONLY,0);super().server_bind()

def serve(base,manager):
 d=read(base);context=ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER);context.minimum_version=ssl.TLSVersion.TLSv1_2;context.load_cert_chain(d['cert'],d['key'])
 try:server=DualServer(('::',d['port']),handler(base,manager))
 except OSError:server=Server(('0.0.0.0',d['port']),handler(base,manager))
 server.context=context
 with server:server.serve_forever(poll_interval=.5)

if __name__=='__main__':
 base,manager,action,*args=sys.argv[1:];base=pathlib.Path(base);p=base/'subscriptions.json'
 if action=='serve':serve(base,manager)
 elif action=='guard':
  if p.exists():read(base)
 elif action=='init':
  if p.exists() or p.is_symlink():raise ValueError('Subscription settings already exist')
  host,port,cert,key=args;d={'owner':OWNER,'schema':1,'host':host,'port':int(port),'cert':cert,'key':key,'node_token':None};atomic(p,d)
  try:read(base)
  except BaseException:p.unlink();raise
 elif action in ('issue','revoke','links'):
  if args:raise ValueError('Unexpected token arguments')
  d=read(base)
  if action in ('issue','revoke'):
   d['node_token']=secrets.token_urlsafe(32) if action=='issue' else None
   atomic(p,d)
  if action!='revoke':
   if not d['node_token']:sys.exit('请先签发主节点 Token / Issue a main node token first')
   for kind,url in links(d).items():print(kind+'\n'+url+'\n'+'-'*64)
 else:raise ValueError('Unknown subscription operation')
