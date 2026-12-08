# usage: blender -b cases_v2.blend --python runjob.py -- job.py
import sys, traceback, json
S = r"C:\Projects\Roblox\Kart\assets\cases\v2\src\\"
job = sys.argv[sys.argv.index('--') + 1]
log = job + '.log'
g = globals()
try:
    exec(open(S + "caselib2.py").read(), g); exec(open(S + "cases_v2.py").read(), g)
    exec(open(job).read(), g)
    open(log, 'w').write('OK ' + json.dumps(g.get('result', {})))
except Exception:
    open(log, 'w').write('ERR ' + traceback.format_exc())
