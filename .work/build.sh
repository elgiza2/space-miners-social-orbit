set -e
W=/dev-server/.work; cd $W
[ -d vw ] || git clone -q --depth 1 https://github.com/elgiza2/vaultwise-token-harbor.git vw
rm -rf vw/.git
PGBIN=$(nix shell nixpkgs#postgresql -c bash -c 'dirname $(which initdb)' 2>/dev/null); echo $PGBIN > bin
P=/tmp/pgw; rm -rf $P; mkdir -p $P; chown nobody $P
cat > $P/run.sh <<EOF
export PATH=$PGBIN:\$PATH
initdb -D $P/data -A trust -U postgres >$P/init.log 2>&1
pg_ctl -D $P/data -o "-p 5544 -k $P" -l $P/log start
EOF
chmod 755 $P/run.sh; su -s /bin/bash nobody -c "$P/run.sh" >/dev/null
export PATH=$PGBIN:$PATH PGHOST=$P PGPORT=5544 PGUSER=postgres; unset PGPASSWORD PGDATABASE
cat > stub.sql <<'EOF'
create role anon nologin; create role authenticated nologin; create role service_role nologin bypassrls;
create schema auth; create schema extensions; create schema cron; create schema net; create schema storage;
create table auth.users(id uuid primary key default gen_random_uuid(), email text, raw_user_meta_data jsonb default '{}', created_at timestamptz default now());
create function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('request.jwt.claim.sub', true),'')::uuid $$;
create function auth.role() returns text language sql stable as $$ select 'anon'::text $$;
create function auth.jwt() returns jsonb language sql stable as $$ select '{}'::jsonb $$;
create function cron.schedule(text,text,text) returns bigint language sql as 'select 1::bigint';
create function cron.unschedule(text) returns boolean language sql as 'select true';
create table cron.job(jobname text);
create function net.http_post(url text, body jsonb default '{}', params jsonb default '{}', headers jsonb default '{}', timeout_milliseconds int default 1000) returns bigint language sql as 'select 1::bigint';
create publication supabase_realtime;
create extension if not exists pgcrypto schema extensions; create extension if not exists "uuid-ossp" schema extensions;
grant usage on schema public to anon, authenticated, service_role;
alter default privileges in schema public grant all on tables to anon, authenticated, service_role;
alter default privileges in schema public grant all on functions to anon, authenticated, service_role;
alter database postgres set search_path = public, extensions;
EOF
psql -q -f stub.sql >/dev/null 2>&1
for f in vw/supabase/migrations/*.sql; do grep -vE '^CREATE EXTENSION IF NOT EXISTS (pg_cron|pg_net);' $f > cur.sql; psql -q -f cur.sql >/dev/null 2>&1 || true; done
pg_dump --schema=public --schema-only --no-owner --no-privileges --no-comments --no-publications -f schema.sql postgres
pg_dump --schema=public --data-only --no-owner --column-inserts -t public.servers -t public.pvp_characters -t public.pvp_weapons -t public.staking_plans -t public.tasks -f data.sql postgres
python3 - <<'EOF'
import re
s=open('schema.sql').read()
s='\n'.join(l for l in s.split('\n') if not re.match(r'^(SET |SELECT pg_catalog|--|\\(un)?restrict )',l))
s=s.replace('CREATE SCHEMA public;\n','')
s=re.sub(r"CREATE FUNCTION public\.__exec_sql\(sql text\).*?\$\$;\n",'',s,flags=re.S)
s='\n'.join(l.rstrip() for l in s.split('\n'))
s=re.sub(r'\n{2,}','\n',s).strip()+'\n'
blocks=re.split(r'\n(?=CREATE |ALTER )',s)
chunks=[];cur=''
for b in blocks:
    if len(cur)+len(b)>40000 and cur: chunks.append(cur);cur=''
    cur+=b+'\n'
chunks.append(cur)
for i,c in enumerate(chunks): open(f'chunk{i}.sql','w').write(c)
print([len(c) for c in chunks])
EOF
