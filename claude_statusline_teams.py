#!/usr/bin/env python3
# Claude Code status line: cwd, session, context, session meter, usage bands, model, tokens, session name, clock, account
# Example: ~/mariadb-qa abc123de 235k 🟢12 5h: 25%  13:10 wk: 23%  07:00 f5: 3%     Fri o55-m ↑1.2M ↓84k ↻96% corlogic-cf 11:02 t1 (t2: 5h:30% wk:20%)
# The 5h and weekly numbers arrive with every render, in the JSON Claude Code feeds
# this script, so they cost nothing and are always current. The Fable weekly number
# is not in that JSON. It is read from GET /api/oauth/usage by a detached background
# copy of this script and cached. That call spends no tokens, and it is paced because
# the endpoint is rate limited.
# Each render keeps the 5h and weekly numbers per account in ~/.cache/claude-statusline,
# for c, the session list in mariadb-qa
# With two or more Teams logins saved by claude_accounts.md, the 5h and weekly use of
# the other ones follows the account, as in t1 (t2: 5h:30% wk:20%). Each read of that
# endpoint keeps the use of its login in ~/.cache/claude-statusline, and a login that
# no session uses is read with its newest copy while its access is valid. So the last
# known use always shows, also after a restart, and a window past its reset shows 0%.
# The use kept per login also keeps another login's numbers out of the bands after a swap,
# and gives a new session the numbers of its login before its first reply
# Each render notes the part of the session cost spent on Teams, so after a swap to another
# login, claude_statusline.py shows the cost from the swap on
# The line follows the plan of the login in use: on an Enterprise login, claude_statusline.py draws it
# Install in ~/.claude/settings.json:
#   "statusLine": { "type": "command", "refreshInterval": 30,
#                   "command": "python3 ~/mariadb-qa/claude_statusline_teams.py" }
# To install without the rest of mariadb-qa, see claude_statusline_standalone_install.md

import glob
import json
import os
import tempfile
import re
import subprocess
import sys
if hasattr(sys.stdout, 'reconfigure'):
  sys.stdout.reconfigure(encoding='utf-8', errors='replace')  # Windows console is cp1252
import time
import urllib.request
from datetime import datetime
# Windows has no os.getuid and no /tmp; use the user name and the temp folder there
_UID = os.getuid() if hasattr(os, 'getuid') else (os.environ.get('USERNAME') or 'user')
_TMP = '/tmp' if os.name != 'nt' else tempfile.gettempdir()

# the folder this session reads its login from. A session on a login kept outside ~/.claude keeps usage numbers
# of its own, named after that folder
STORE = os.environ.get('CLAUDE_SECURESTORAGE_CONFIG_DIR') or os.path.expanduser('~/.claude')
REAL = os.path.realpath(STORE)
KEY = '' if REAL == os.path.realpath(os.path.expanduser('~/.claude')) else '.' + os.path.basename(REAL)
CACHE = f'{_TMP}/.claude_usage_teams{KEY}.{_UID}.json'
MARK = CACHE + '.pending'
SEEN = f'{_TMP}/.claude_limits_teams{KEY}.{_UID}.json'
CREDS = os.path.join(STORE, '.credentials.json')
# the last known 5h and weekly use of each Teams login saved by claude_accounts.md, kept across restarts
USE = os.path.join(os.environ.get('XDG_CACHE_HOME') or os.path.expanduser('~/.cache'), 'claude-statusline')
USAGE_URL = 'https://api.anthropic.com/api/oauth/usage'
POLL = 300      # seconds between Fable-number reads
STALE = 900     # seconds before the Fable number is drawn dimmed
BACKOFF = 1800  # seconds to wait after a read fails, so a rate limit is not hammered
BAR = 14        # width of a usage band, the same for all of them
CWD = 19        # width the current directory is cut back to
NAME = 16       # width the session name is cut back to
LIMITS = (('5h', 'five_hour'), ('wk', 'seven_day'))
SHORT = {'fable': 'f5', 'opus': 'op', 'sonnet': 'so'}
FAMILY = {'opus': 'o', 'sonnet': 's', 'haiku': 'h', 'fable': 'f', 'mythos': 'm'}
EFFORT = {'low': 'l', 'medium': 'me', 'high': 'h', 'xhigh': 'xh', 'max': 'm'}
TOP = ('fable', 'mythos')    # model lines that are current at any version
DROPPED = ('l', 'me', 'h')   # effort levels below xhigh
INP = ('input_tokens', 'cache_creation_input_tokens')
OUTP = ('output_tokens',)
READ = ('cache_read_input_tokens',)
HEAT = (1000000, 3000000, 7000000)  # tokens down that turn yellow, red, bright red
SCALE = 3        # tokens up are counted against those marks times this

BOLD = '\033[1m'                     # the cut marker on a shortened field
BLUE = '\033[38;2;110;160;230m'      # the token counter at rest
SESS = '\033[38;5;73m'               # the session id
LINE = '\033[38;2;145;145;145m'      # line text
INBAR = '\033[38;2;120;120;120m'     # text inside a band
FADED = '\033[38;2;80;80;80m'        # text inside a stale band
DARK = '\033[38;2;22;22;22m'         # text on a filled cell that grey cannot be read on
BARBG = '\033[48;2;28;28;28m'        # unfilled part of a band
GREEN = '\033[38;5;34m'              # the model field at max effort
RED = '\033[38;5;160m'               # the model field on an older model line, or below xhigh effort
RESET = '\033[0m'


def tokens(n):
  if n >= 1000000:
    return f'{n / 1000000:.1f}'.rstrip('0').rstrip('.') + 'M'
  if n >= 1000:
    return f'{round(n / 1000)}k'
  return str(n)


def spent(n):
  # the session token counter: 999, then 1k, then 1.2M
  if n >= 1000000:
    return f'{n / 1000000:.1f}M'
  if n >= 1000:
    return f'{round(n / 1000)}k'
  return str(n)


def share(pct, seen):
  # how much of the input came out of the cache: green is good, red is not. With no
  # input counted yet the 0% stands for nothing, so it is drawn as plain line text
  if not seen:
    return LINE
  if pct >= 90:
    return '\033[32m'
  if pct >= 70:
    return '\033[33m'
  return '\033[31m'


def heat(n, scale=1):
  # blue up to the first mark, then yellow, red, and bright red
  if n >= HEAT[2] * scale:
    return '\033[1;31m'
  if n >= HEAT[1] * scale:
    return '\033[31m'
  if n >= HEAT[0] * scale:
    return '\033[33m'
  return BLUE


def counted(path, start):
  # input, output and cache-read tokens in the part of a transcript that has not been
  # counted yet, and where to start next time. A half written last line is left over
  try:
    with open(path, 'rb') as f:
      f.seek(start)
      raw = f.read()
  except OSError:
    return 0, 0, 0, start
  end = raw.rfind(b'\n') + 1
  inp = outp = red = 0
  for line in raw[:end].splitlines():
    if b'"usage"' not in line:
      continue
    try:
      use = (json.loads(line).get('message') or {}).get('usage') or {}
    except ValueError:
      continue
    inp += sum(use.get(key) or 0 for key in INP)
    outp += sum(use.get(key) or 0 for key in OUTP)
    red += sum(use.get(key) or 0 for key in READ)
  return inp, outp, red, start + end


def consumed(transcript, session):
  # every token this session and its subagents have used. Each transcript is read on
  # from where the last render stopped, so the count stays cheap on a long session
  store = f'{_TMP}/.claude_tokens_io.{_UID}.{session[:8]}.json'
  try:
    with open(store) as f:
      seen = json.load(f)
  except (OSError, ValueError):
    seen = {}
  subs = f'{os.path.dirname(transcript)}/{session}/subagents/*.jsonl'
  total = [0, 0, 0]
  for path in [transcript] + sorted(glob.glob(subs)):
    kept = seen.get(path)
    start, inp, outp, red = (kept if isinstance(kept, list) and len(kept) == 4
                             else (0, 0, 0, 0))
    try:
      size = os.path.getsize(path)
    except OSError:
      continue
    if size < start:
      start, inp, outp, red = 0, 0, 0, 0
    if size > start:
      add_in, add_out, add_red, start = counted(path, start)
      inp += add_in
      outp += add_out
      red += add_red
    seen[path] = (start, inp, outp, red)
    total[0] += inp
    total[1] += outp
    total[2] += red
  try:
    tmp = store + '.tmp'
    with open(tmp, 'w') as f:
      json.dump(seen, f)
    os.replace(tmp, store)
  except OSError:
    pass
  return total


def fill(pct):
  # background of a filled cell, plus the text colour it needs, empty to keep the band's
  if pct > 90.0:
    return '\033[48;2;55;0;0m', ''
  if pct > 77.5:
    return '\033[48;2;55;55;0m', DARK
  v = round(34 + 28 * min(pct, 77.5) / 77.5)
  return f'\033[48;2;{v};{v};{v}m', ''


def clock(epoch):
  if not epoch:
    return '', ''
  t = datetime.fromtimestamp(epoch)
  return t.strftime('%H:%M'), t.strftime('%a')


def band(label, pct, hhmm, stale):
  head = f'{label}: {round(pct)}%'
  if not hhmm:               # with no time to sit on the right, the value goes there
    head, hhmm = f'{label}:', f'{round(pct)}%'
  text = head + ' ' * (BAR - len(head) - len(hhmm)) + hhmm
  n = max(0, min(BAR, round(BAR * pct / 100)))
  ink = FADED if stale else INBAR
  bg, lit = fill(pct)
  return f'{lit or ink}{bg}{text[:n]}{ink}{BARBG}{text[n:]}{RESET}'


def short(name):
  # the model in two or three characters: Opus 5 -> o5, Sonnet 4.6 -> s46, Haiku 4.5 ->
  # h45. The context window is already on the line, so a 1M note is dropped here
  word = name.split(' (')[0].split()
  if not word:
    return ''
  return (FAMILY.get(word[0].lower(), word[0][:1].lower())
          + ''.join(word[1:]).replace('.', ''))


def dated(name):
  # true for a model line that is not current: an Opus below 5, and Sonnet or Haiku
  word = name.split(' (')[0].split()
  family = word[0].lower() if word else ''
  if family in TOP:
    return False
  if family != 'opus' or len(word) < 2:
    return True
  try:
    return float(word[1]) < 5
  except ValueError:
    return True


def claude_pid():
  # walk up to the claude process, which is what both the map file and the name are keyed by
  p = os.getppid()
  for _ in range(6):
    try:
      with open(f'/proc/{p}/comm') as f:
        comm = f.read().strip()
      if comm == 'claude':
        return p
      with open(f'/proc/{p}/stat') as f:
        p = int(f.read().rsplit(') ', 1)[1].split()[1])
    except (OSError, ValueError, IndexError):
      return None
    if p <= 1:
      return None
  return None


def sname():
  # the session name Claude Code shows to other sessions, e.g. corlogic-cf
  p = claude_pid()
  if p is None:
    return ''
  try:
    with open(f'{os.path.expanduser("~")}/.claude/sessions/{p}.json') as f:
      return json.load(f).get('name') or ''
  except (OSError, ValueError):
    return ''


def tty_of(p):
  # the terminal a process runs on, as pts-<n>, empty when it has none
  try:
    with open(f'/proc/{p}/stat') as f:
      nr = int(f.read().rsplit(') ', 1)[1].split()[4])
  except (OSError, ValueError, IndexError):
    return ''
  if (nr >> 8) & 0xfff != 136:
    return ''
  return f'pts-{(nr & 0xff) | ((nr >> 12) & 0xfff00)}'


def record(session):
  # pid -> session id map file for the screen lister, keyed by the claude process.
  # The same id is kept under tty/, so the lister can still name the session that
  # ran in a screen window once it has ended
  p = claude_pid()
  if p is None:
    return
  d = f'{_TMP}/.claude_session_ids.{_UID}'
  t = tty_of(p)
  try:
    os.makedirs(f'{d}/tty' if t else d, exist_ok=True)
    tmp = f'{d}/.{p}.tmp'
    with open(tmp, 'w') as f:
      f.write(session)
    os.replace(tmp, f'{d}/{p}')
    if t:
      with open(tmp, 'w') as f:
        f.write(session)
      os.replace(tmp, f'{d}/tty/{t}')
  except OSError:
    return


def load(path):
  # a JSON object from a file, or an empty one when the file is missing or holds something else
  try:
    with open(path) as f:
      got = json.load(f)
  except (OSError, ValueError):
    return {}
  return got if isinstance(got, dict) else {}


def account():
  # the account this session uses, by the name claude_accounts.md saves its login under, made short: t1 for
  # ~/claude_teams1, ent for ~/claude_ent. Empty when no login is saved that way
  store = os.path.expanduser('~/.claude_accounts')
  if not os.path.isdir(store):
    return ''
  if REAL != os.path.realpath(os.path.expanduser('~/.claude')):
    # a login kept outside ~/.claude is in a folder named after its account
    name = os.path.basename(REAL)
  elif os.path.exists(f'{store}/picked.json'):
    # when logins are kept outside ~/.claude, picked.json names the account in ~/.claude
    name = load(f'{store}/picked.json').get('claude')
  else:
    # else ~/.claude.json names the account of the login in ~/.claude
    acct = load(os.path.expanduser('~/.claude.json')).get('oauthAccount') or {}
    name = ''
    for path in glob.glob(f'{store}/*.json'):
      kept = load(path).get('oauthAccount') or {}
      if acct.get('accountUuid') and all(kept.get(k) == acct.get(k) for k in ('accountUuid', 'organizationUuid')):
        name = os.path.basename(path)[:-5]
  m = re.fullmatch(r'(teams|ent)(\d*)', name or '')
  return ('t' if m[1] == 'teams' else 'ent') + m[2] if m else ''


def keep(login, rate, transcript):
  # the 5h and weekly use in this render, kept per account for c, the session list in mariadb-qa. The numbers
  # came with the last reply of the session, so the copy from the newest reply stays. A reply from before the
  # login last changed, by a swap or a renewal, can be from another login, so it is not kept
  if not isinstance(rate, dict) or not rate or not transcript:
    return
  path = f"{USE}/rate_limits{'_' + login if login else ''}.json"
  try:
    at = os.path.getmtime(transcript)
    if at < (os.path.getmtime(CREDS) if os.path.exists(CREDS) else 0) or at < (load(path).get('at') or 0):
      return
    os.makedirs(USE, mode=0o700, exist_ok=True)
    tmp = f'{path}.{os.getpid()}.tmp'
    with open(tmp, 'w') as f:
      json.dump({'at': at, 'rate_limits': rate}, f)
    os.replace(tmp, path)
  except OSError:
    pass


def teams_cost(session, cost, team):
  # the part of the session cost spent on a Teams login, kept for each claude process, as each one counts its own
  # cost. The cost added since the last render goes to the login that render was on, so after a swap from a Teams
  # login claude_statusline.py shows the cost from the swap on. A cost lower than the last one starts the count over
  p = claude_pid()
  path = f"/tmp/.claude_cost.{os.getuid()}.{session[:8]}{f'.{p}' if p else ''}.json"
  last = load(path)
  if cost < (last.get('cost') or 0):
    last = {}
  part = last.get('teams') or 0
  if last.get('team', team):
    part += cost - (last.get('cost') or 0)
  try:
    tmp = f'{path}.{os.getpid()}.tmp'
    with open(tmp, 'w') as f:
      json.dump({'cost': cost, 'teams': part, 'team': team}, f)
    os.replace(tmp, path)
  except OSError:
    pass
  return part


def teams(login):
  # for a session on one of two or more Teams logins saved by claude_accounts.md: the name its login is saved
  # under, and the names of the others, as ('teams1', ['teams2']). Else ('', [])
  names = [os.path.basename(path)[:-5] for path in glob.glob(os.path.expanduser('~/.claude_accounts/teams*.json'))]
  names = sorted(name for name in names if re.fullmatch(r'teams\d*', name))
  mine = 'teams' + login[1:] if login[:1] == 't' else ''
  if mine not in names or len(names) < 2:
    return '', []
  return mine, [name for name in names if name != mine]


def kept(name):
  return f'{USE}/usage_{name}.json'


def pending(name):
  return f'/tmp/.claude_usage_other.{name}.{os.getuid()}.pending'


def keep_use(name, usage):
  # the 5h and weekly use from a read of the usage endpoint, kept under the name the login is saved under
  keep = {}
  for _, key in LIMITS:
    one = usage.get(key) or {}
    try:
      keep[key] = {'pct': float(one['utilization']), 'resets': datetime.fromisoformat(one['resets_at']).timestamp()}
    except (KeyError, TypeError, ValueError):
      pass
  if keep:
    os.makedirs(USE, mode=0o700, exist_ok=True)
    tmp = f'{USE}/.usage_{name}.{os.getpid()}.tmp'
    with open(tmp, 'w') as f:
      json.dump(keep, f)
    os.replace(tmp, kept(name))


def stored(name, key):
  # one window of the use kept for a login, as {'pct': 30.0, 'resets': <epoch>}, or None
  one = load(kept(name)).get(key)
  if isinstance(one, dict) and all(isinstance(one.get(k), (int, float)) for k in ('pct', 'resets')):
    return one
  return None


def newest(name):
  # the newest copy of a saved login. Claude Code renews the copy sessions use: the one in ~/.claude when
  # picked.json names the account, else the one in the folder of its own
  store = os.path.expanduser('~/.claude_accounts')
  paths = [f'{store}/{name}.json', f'{store}/home/{name}/.credentials.json']
  if load(f'{store}/picked.json').get('claude') == name:
    paths.append(os.path.expanduser('~/.claude/.credentials.json'))
  found = [load(path).get('claudeAiOauth') for path in paths]
  return max([one for one in found if isinstance(one, dict)] or [{}], key=lambda one: one.get('expiresAt') or 0)


def fetch_other(name):
  # the 5h and weekly use of a saved login that no session here keeps current. A copy whose access has run out is
  # left alone, as renewing it is Claude Code's job, so the last known use stays
  login = newest(name)
  if (login.get('expiresAt') or 0) / 1000 < time.time() + 60:
    return
  req = urllib.request.Request(USAGE_URL, headers={
    'authorization': f"Bearer {login.get('accessToken')}", 'content-type': 'application/json'})
  try:
    with urllib.request.urlopen(req, timeout=15) as r:
      usage = json.load(r)
  except Exception:
    defer(pending(name))
    return
  keep_use(name, usage)


def others(login):
  # the last known 5h and weekly use of the other Teams logins: ' (t2: 5h:30% wk:20%)'. A window past its reset
  # time shows 0%. Sessions on a login keep its use current, so it is read from here only when they do not
  shown = []
  for name in teams(login)[1]:
    try:
      due = time.time() - os.path.getmtime(kept(name)) >= 2 * POLL
    except OSError:
      due = True
    if due:
      spawn(pending(name), '--other', name)
    use = []
    for label, key in LIMITS:
      one = stored(name, key)
      if one:
        use.append(f"{label}:{round(one['pct'] if one['resets'] > time.time() else 0)}%")
    if use:
      shown.append(f"t{name[5:]}: {' '.join(use)}")
  return f" ({', '.join(shown)})" if shown else ''


def cached():
  try:
    age = time.time() - os.path.getmtime(CACHE)
    with open(CACHE) as f:
      return json.load(f), age
  except (OSError, ValueError):
    return None, None


def limits(rate):
  # the 5h and weekly numbers are absent from the first renders of a session, and a
  # render can carry one without the other. Each is kept as it arrives, and drawn
  # faded once old, so a band is there from the first render on
  try:
    with open(SEEN) as f:
      keep = json.load(f)
  except (OSError, ValueError):
    keep = {}
  if not isinstance(keep, dict):
    keep = {}
  now = time.time()
  # an idle session replays the last numbers it saw, so a window whose reset time has
  # already passed is left out, and a kept window is never replaced by an older one,
  # nor by a lower number for the same window, since use only climbs within one.
  # Without that, one idle session wipes the band for every session, since all of them
  # read and write this one file
  fresh = {key: {'pct': one.get('used_percentage'),
                 'resets': one.get('resets_at'), 'seen': now}
           for key, one in rate.items()
           if isinstance(one, dict) and one.get('used_percentage') is not None
           and (one.get('resets_at') or 0) > now}
  own = fresh
  fresh = {key: one for key, one in fresh.items()
           if (one['resets'], one['pct']) >= ((keep.get(key) or {}).get('resets') or 0,
                                              (keep.get(key) or {}).get('pct') or 0)}
  keep.update(fresh)
  # Claude Code drops a window from its own JSON once the window has reset, so a kept
  # one goes the same way rather than showing a number that no longer stands
  keep = {key: one for key, one in keep.items()
          if isinstance(one, dict) and one.get('pct') is not None
          and (one.get('resets') or 0) > now}
  if fresh:
    try:
      tmp = f'{SEEN}.{os.getpid()}.tmp'
      with open(tmp, 'w') as f:
        json.dump(keep, f)
      os.replace(tmp, SEEN)
    except OSError:
      pass
  # a login has one window of each kind at a time, so a window that resets at another
  # time is from another login. Each session then shows its own window
  return {**keep, **{key: one for key, one in own.items()
                     if one['resets'] != (keep.get(key) or {}).get('resets')}}


def replied(login, mine):
  # the 5h and weekly use of the newest reply on this login, as keep() keeps it for c: {'five_hour': {'pct': 30,
  # 'resets': <epoch>, 'seen': <epoch>}}. Idle sessions still carry the numbers of the login before a swap, and those
  # can reach the file. Both windows of a reply are of one login, so the reply counts only when its week is the week
  # kept for this login
  got = load(f'{USE}/rate_limits_{login}.json')
  out = {}
  for key, one in (got.get('rate_limits') or {}).items():
    if isinstance(one, dict) and one.get('used_percentage') is not None and one.get('resets_at'):
      out[key] = {'pct': one['used_percentage'], 'resets': one['resets_at'], 'seen': got.get('at') or 0}
  week = stored(mine, 'seven_day')
  if not week or abs((out.get('seven_day') or {}).get('resets', 0) - week['resets']) >= 60:
    return {}
  return out


def ours(rate, login):
  # after a swap, a session shows the numbers of its old login until its next request, and they reach the shared
  # file too, so a new session can start with them. With two or more Teams logins saved, the use kept for each
  # tells the logins apart. A login has one window of each kind at a time, so a window that resets at another time
  # than the one kept for this login is another login's, and the kept one takes its place. With nothing kept for
  # this login, a window that resets when another login's does is that login's, and goes
  mine, names = teams(login)
  if not mine:
    return rate
  now = time.time()
  try:
    at = os.path.getmtime(kept(mine))
  except OSError:
    at = 0
  last = replied(login, mine)
  out = {}
  for _, key in LIMITS:
    one = rate.get(key)
    use = stored(mine, key)
    # the use of this login, from the last read and from the newest reply: of the two, the window that resets later,
    # and in one window the higher number, as use only climbs
    copies = [copy for copy in (use and dict(use, seen=at), last.get(key)) if copy and copy['resets'] > now]
    if copies:
      end = max(copy['resets'] for copy in copies)
      same = [copy for copy in copies if end - copy['resets'] < 60]
      use = {'pct': max(copy['pct'] for copy in same), 'resets': end, 'seen': max(copy['seen'] for copy in same)}
    if use and use['resets'] > now:
      if not one or abs(one['resets'] - use['resets']) >= 60:
        one = use
      elif use['pct'] > one['pct']:
        one = dict(one, pct=use['pct'])
    elif one and any(theirs and abs(one['resets'] - theirs['resets']) < 60
                     for theirs in (stored(name, key) for name in names)):
      one = None
    elif one and key == 'five_hour' and not use and at and one['resets'] < at + 4 * 3600:
      # the last read of this login had no 5h window, so one that started after it resets about 5 hours later. An
      # earlier reset is the window of the login before a swap, shown by a session that has not asked since
      one = None
    if one:
      out[key] = one
  return out


def spawn(mark=MARK, *how):
  try:
    if time.time() - os.path.getmtime(mark) < POLL:
      return
  except OSError:
    pass
  open(mark, 'w').close()
  subprocess.Popen([sys.executable, os.path.realpath(__file__), *(how or ('--fetch',))],
                   stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                   stderr=subprocess.DEVNULL, start_new_session=True)


def defer(mark=MARK):
  later = time.time() + BACKOFF - POLL
  open(mark, 'w').close()
  os.utime(mark, (later, later))


def fetch():
  # the name the login is saved under is taken next to the read of the login, so a swap does not mix the two up
  mine = teams(account())[0]
  with open(CREDS) as f:
    login = json.load(f)['claudeAiOauth']
  # an access token that ran out, such as the one a swap puts in place, is renewed by Claude Code at its next
  # request. A read before that fails, so the next render tries again instead of waiting out the backoff
  if login.get('expiresAt') and login['expiresAt'] / 1000 < time.time() + 60:
    return
  req = urllib.request.Request(USAGE_URL, headers={
    'authorization': f"Bearer {login['accessToken']}", 'content-type': 'application/json'})
  try:
    with urllib.request.urlopen(req, timeout=15) as r:
      usage = json.load(r)
  except Exception:
    defer()
    return
  scoped = None
  for limit in usage.get('limits') or []:
    if limit.get('kind') == 'weekly_scoped':
      name = (((limit.get('scope') or {}).get('model') or {}).get('display_name') or '')
      scoped = [SHORT.get(name.lower(), name[:2].lower()), limit.get('percent') or 0]
      break
  tmp = f'{CACHE}.{os.getpid()}.tmp'
  with open(tmp, 'w') as f:
    json.dump(scoped, f)
  os.replace(tmp, CACHE)
  if mine:
    keep_use(mine, usage)


if '--fetch' in sys.argv:
  fetch()
  sys.exit(0)

if '--other' in sys.argv:
  fetch_other(sys.argv[-1])
  sys.exit(0)

if os.path.exists(os.path.expanduser('~/mariadb-qa/nostatusline')):
  sys.exit(0)

# the plan of the login in use, also after a swap. An Enterprise login gets the line with the session cost. A plan
# that cannot be read keeps this line
plan = (load(CREDS).get('claudeAiOauth') or {}).get('subscriptionType') or ''
other = os.path.join(os.path.dirname(os.path.realpath(__file__)), 'claude_statusline.py')
if plan == 'enterprise' and os.path.exists(other):
  os.execv(sys.executable, [sys.executable, other])

try:
  data = json.load(sys.stdin)
except Exception:
  sys.exit(0)

def clip(text, width):
  # keep the head of an over-long field and mark the cut
  return text if len(text) <= width else f'{text[:width]}{BOLD}>{RESET}'


parts = []

cwd = data.get('workspace', {}).get('current_dir') or data.get('cwd') or ''
home = os.path.expanduser('~')
if cwd == home:
  cwd = '~'
elif cwd.startswith(home + os.sep):
  cwd = '~' + cwd[len(home):]
if cwd:
  parts.append(f'{LINE}{clip(cwd, CWD)}{RESET}')

session_id = data.get('session_id') or ''
session = session_id[:8]
if session:
  parts.append(f'{SESS}{session}{RESET}')
  record(session_id)

ctx = data.get('context_window') or {}
used = ctx.get('total_input_tokens')
size = ctx.get('context_window_size')
if used is not None:
  if used > 750000:
    color = '\033[1;31m'
  elif used > 500000:
    color = '\033[31m'
  elif used > 300000:
    color = '\033[33m'
  else:
    color = LINE
  # the window size is shown only when it is under 1M
  room = '' if not size or size >= 1000000 else f'/{tokens(size)}'
  parts.append(f'{color}{tokens(used)}{room}{RESET}')

# the session meter: a 0 to 100 friction score for this session, see claude/session_meter/README.md
meter = os.path.join(os.path.dirname(os.path.realpath(__file__)), 'claude', 'session_meter', 'session_meter.py')
if os.path.exists(meter):
  try:
    said = subprocess.run([sys.executable, meter, '--segment'], input=json.dumps(data),
                          capture_output=True, text=True, timeout=3).stdout.strip()
  except Exception:
    said = ''
  if said:
    parts.append(f'{LINE}{said}{RESET}')

cost = (data.get('cost') or {}).get('total_cost_usd')
if session_id and cost is not None:
  teams_cost(session_id, cost, True)

bands = []
days = []
login = account()
keep(login, data.get('rate_limits'), data.get('transcript_path'))
rate = ours(limits(data.get('rate_limits') or {}), login)
for label, key in LIMITS:
  limit = rate.get(key)
  if not limit:
    continue
  hhmm, day = clock(limit['resets'])
  bands.append(band(label, limit['pct'], hhmm, time.time() - limit['seen'] >= STALE))
  days.append(day)

days = [day for day in days if day]
day = days[-1] if days else ''

scoped, age = cached()
if age is None or age >= POLL:
  spawn()
if scoped:
  bands.append(band(scoped[0], scoped[1], day, age >= STALE))
  day = ''

if bands and day:
  bands[-1] += f' {LINE}{day}{RESET}'
if bands:
  parts.append(' '.join(bands))

named = (data.get('model') or {}).get('display_name') or ''
model = short(named)
effort = EFFORT.get((data.get('effort') or {}).get('level'), '')
if model:
  if effort in DROPPED or dated(named):
    tint = RED
  elif effort == 'm' or named.split()[0].lower() in TOP:
    tint = GREEN
  else:
    tint = LINE
  parts.append(f'{tint}{model}-{effort}{RESET}' if effort else f'{tint}{model}{RESET}')

transcript = data.get('transcript_path') or ''
if session_id and transcript:
  inp, outp, red = consumed(transcript, session_id)
  hit = round(100 * red / (red + inp)) if red + inp else 0
  parts.append(f'{heat(inp, SCALE)}\u2191{spent(inp)}{RESET} '
               f'{heat(outp)}\u2193{spent(outp)}{RESET} '
               f'{BOLD}{LINE}\u21bb{RESET}{share(hit, red + inp)}{hit}%{RESET}')

name = sname()
if name:
  parts.append(f'{LINE}{clip(name, NAME)}{RESET}')

parts.append(f'{LINE}{datetime.now().strftime("%H:%M")}{RESET}')

if login:
  parts.append(f'{LINE}{login}{others(login)}{RESET}')

print(' '.join(parts))
