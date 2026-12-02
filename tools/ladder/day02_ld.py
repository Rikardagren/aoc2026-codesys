from gen_ld import LdBody, project

C = lambda v: ('C', v)
N = lambda v: ('N', v)
B = lambda op, ins, out: ('B', op, ins, out)
K = lambda op, ins: ('K', op, ins)
Y = lambda v, s='none': ('Y', v, s)

body = LdBody()

# ---------------------------------------------------------------- Init
body.network('Start: reset all results and counters, enter the scan phase', [
    C('xStart'),
    B('MOVE', ['0'], 'udiPos'),
    B('MOVE', ['0'], 'lPos'),
    B('MOVE', ['0'], 'lPart1'),
    B('MOVE', ['0'], 'lPart2'),
    B('MOVE', ['aZeroCounts'], 'aCount'),
    B('MOVE', ['0'], 'lRemaining'),
    Y('xPhaseScan', 'set'), Y('xBusy', 'set'), Y('xDone', 'reset'), Y('xPhaseGreedy', 'reset'),
])

# ---------------------------------------------------------------- Scan phase: one character per PLC cycle
body.network('Scan: fetch the next character, colour unknown until matched', [
    C('xPhaseScan'),
    B('MOVE', ['pData[udiPos]'], 'byChar'),
    B('MOVE', ['-1'], 'lColour'),
])
for colour, (letter, code) in enumerate([('r', '16#72'), ('o', '16#6F'), ('y', '16#79'),
                                          ('g', '16#67'), ('b', '16#62'), ('v', '16#76')]):
    body.network(f"Scan: '{letter}' = colour {colour}", [
        C('xPhaseScan'), K('EQ', ['byChar', code]), B('MOVE', [str(colour)], 'lColour'),
    ])
body.network('Part 1: distance forward to the target colour = (colour + 6 - pos) MOD 6', [
    C('xPhaseScan'),
    K('GE', ['lColour', '0']),
    B('ADD', ['lColour', '6'], 'lTmp'),
    B('SUB', ['lTmp', 'lPos'], 'lTmp'),
    B('MOD', ['lTmp', '6'], 'lDist'),
    Y('xValid'),
])
body.network('Part 1: same colour means a full lap of 6', [
    C('xValid'), K('EQ', ['lDist', '0']), B('MOVE', ['6'], 'lDist'),
])
body.network('Part 1: accumulate distance, move robot, count colour for part 2', [
    C('xValid'),
    B('ADD', ['lPart1', 'lDist'], 'lPart1'),
    B('MOVE', ['lColour'], 'lPos'),
    B('ADD', ['aCount[lColour]', '1'], 'aCount[lColour]'),
    B('ADD', ['lRemaining', '1'], 'lRemaining'),
])
body.network('Scan: next character', [
    C('xPhaseScan'), B('ADD', ['udiPos', '1'], 'udiPos'),
])
body.network('Scan done: robot back to red, switch to the greedy phase', [
    C('xPhaseScan'),
    K('GE', ['udiPos', 'udiLength']),
    B('MOVE', ['0'], 'lPos'),
    Y('xPhaseScan', 'reset'), Y('xPhaseGreedy', 'set'),
])

# ---------------------------------------------------------------- Greedy phase: one instruction per PLC cycle
body.network('Part 2 done when no instructions remain', [
    C('xPhaseGreedy'),
    K('LE', ['lRemaining', '0']),
    Y('xPhaseGreedy', 'reset'), Y('xBusy', 'reset'), Y('xDone', 'set'),
])
cand = [B('MOVE', ['lPos'], 'lCand0')]
for k in range(1, 6):
    cand += [B('ADD', ['lPos', str(6 - k)], 'lTmp'), B('MOD', ['lTmp', '6'], f'lCand{k}')]
body.network('Part 2: candidate colours in order of distance 6, 5, 4, 3, 2, 1',
             [C('xPhaseGreedy')] + cand)
for k in range(6):
    body.network(f'Part 2: is candidate {k} (distance {6 - k}) still available?', [
        C('xPhaseGreedy'), K('GT', [f'aCount[lCand{k}]', '0']), Y(f'xHas{k}'),
    ])
for k in range(6):
    interlock = [N(f'xHas{j}') for j in range(k)]
    body.network(f'Part 2: take candidate {k} if no longer move is available', interlock + [
        C(f'xHas{k}'),
        B('MOVE', [f'lCand{k}'], 'lBest'),
        B('MOVE', [str(6 - k)], 'lBestDist'),
    ])
body.network('Part 2: use the chosen instruction and move the robot', [
    C('xPhaseGreedy'),
    B('SUB', ['aCount[lBest]', '1'], 'aCount[lBest]'),
    B('ADD', ['lPart2', 'lBestDist'], 'lPart2'),
    B('MOVE', ['lBest'], 'lPos'),
    B('SUB', ['lRemaining', '1'], 'lRemaining'),
])

inputs = [
    ('xStart', 'BOOL', 'TRUE for one call starts a new run'),
    ('pData', 'POINTER TO BYTE', 'Puzzle input'),
    ('udiLength', 'UDINT', 'Length of the puzzle input'),
]
outputs = [
    ('xBusy', 'BOOL', 'Run in progress'),
    ('xDone', 'BOOL', 'Both parts finished'),
    ('lPart1', 'LINT', None),
    ('lPart2', 'LINT', None),
    ('udiPos', 'UDINT', 'Scan progress (characters)'),
]
locals_ = [
    ('xPhaseScan', 'BOOL', 'Phase 1: scan input, solve part 1, count colours'),
    ('xPhaseGreedy', 'BOOL', 'Phase 2: greedy reordering for part 2'),
    ('xValid', 'BOOL', 'Current character is a colour'),
    ('byChar', 'BYTE', None),
    ('lColour', 'LINT', 'Colour index 0..5 (r o y g b v), -1 = no colour'),
    ('lPos', 'LINT', 'Current robot colour'),
    ('lTmp', 'LINT', None),
    ('lDist', 'LINT', None),
    ('lRemaining', 'LINT', 'Instructions left in part 2'),
    ('aCount', 'ARRAY[0..5] OF LINT', 'Remaining instructions per colour'),
    ('aZeroCounts', 'ARRAY[0..5] OF LINT', 'All zero, used to clear aCount'),
] + [(f'lCand{k}', 'LINT', f'Colour giving distance {6 - k}') for k in range(6)] \
  + [(f'xHas{k}', 'BOOL', None) for k in range(6)] + [
    ('lBest', 'LINT', 'Chosen colour'),
    ('lBestDist', 'LINT', 'Distance of the chosen colour'),
]

xml = project('FB_Day02_LD', inputs, outputs, locals_, body, ['Days', 'Day02'])
out = 'FB_Day02_LD.xml'
with open(out, 'w', encoding='utf-8') as f:
    f.write(xml)
print(out, len(xml), 'bytes,', body.next_id, 'elements')
