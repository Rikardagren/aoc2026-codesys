"""Generates PLCopenXML (CODESYS dialect) for a ladder (LD) function block.

Each network is a single rung: a series of elements from the left power rail to the right.
Element kinds:
  ('C', var)            normally open contact
  ('N', var)            negated contact
  ('B', op, [ins], out) box with EN/ENO, output assigned to variable `out`
  ('K', op, [ins])      comparison box with EN, boolean output Out1 continues the rung
  ('Y', var, storage)   coil, storage in {'none', 'set', 'reset'} (several coils allowed at the end)
"""
from xml.sax.saxutils import escape

ADDDATA_OPERATOR = """              <addData>
                <data name="http://www.3s-software.com/plcopenxml/fbdcalltype" handleUnknown="implementation">
                  <CallType xmlns="">operator</CallType>
                </data>
                <data name="http://www.3s-software.com/plcopenxml/inputparamtypes" handleUnknown="implementation">
                  <InputParamTypes xmlns="">BOOL</InputParamTypes>
                </data>
                <data name="http://www.3s-software.com/plcopenxml/outputparamtypes" handleUnknown="implementation">
                  <OutputParamTypes xmlns="" />
                </data>
              </addData>"""


class LdBody:
    def __init__(self):
        self.out = []
        self.next_id = 1  # 0 = left power rail

    def _id(self):
        i = self.next_id
        self.next_id += 1
        return i

    @staticmethod
    def _conn(prev):
        ref, param = prev
        if param:
            return f'<connection refLocalId="{ref}" formalParameter="{param}" />'
        return f'<connection refLocalId="{ref}" />'

    def network(self, comment, elements):
        cid = self._id()
        self.out.append(f'''            <comment localId="{cid}" height="0" width="0">
              <position x="0" y="0" />
              <content>
                <xhtml xmlns="http://www.w3.org/1999/xhtml">{escape(comment)}</xhtml>
              </content>
            </comment>''')
        vid = self._id()
        self.out.append(f'''            <vendorElement localId="{vid}">
              <position x="0" y="0" />
              <alternativeText>
                <xhtml xmlns="http://www.w3.org/1999/xhtml" />
              </alternativeText>
              <addData>
                <data name="http://www.3s-software.com/plcopenxml/fbdelementtype" handleUnknown="implementation">
                  <ElementType xmlns="">networktitle</ElementType>
                </data>
              </addData>
            </vendorElement>''')
        prev = (0, None)
        for el in elements:
            kind = el[0]
            if kind in ('C', 'N'):
                i = self._id()
                neg = 'true' if kind == 'N' else 'false'
                self.out.append(f'''            <contact localId="{i}" negated="{neg}" storage="none" edge="none">
              <position x="0" y="0" />
              <connectionPointIn>
                {self._conn(prev)}
              </connectionPointIn>
              <connectionPointOut />
              <variable>{escape(el[1])}</variable>
            </contact>''')
                prev = (i, None)
            elif kind in ('B', 'K'):
                op, ins = el[1], el[2]
                in_ids = []
                for expr in ins:
                    v = self._id()
                    in_ids.append(v)
                    self.out.append(f'''            <inVariable localId="{v}">
              <position x="0" y="0" />
              <connectionPointOut />
              <expression>{escape(expr)}</expression>
            </inVariable>''')
                b = self._id()
                inputs = [f'''                <variable formalParameter="EN">
                  <connectionPointIn>
                    {self._conn(prev)}
                  </connectionPointIn>
                </variable>''']
                for n, v in enumerate(in_ids, start=2):
                    inputs.append(f'''                <variable formalParameter="In{n}">
                  <connectionPointIn>
                    <connection refLocalId="{v}" />
                  </connectionPointIn>
                </variable>''')
                if kind == 'B':
                    outputs = f'''                <variable formalParameter="ENO">
                  <connectionPointOut />
                </variable>
                <variable formalParameter="Out2">
                  <connectionPointOut>
                    <expression>{escape(el[3])}</expression>
                  </connectionPointOut>
                </variable>'''
                    prev = (b, 'ENO')
                else:
                    outputs = '''                <variable formalParameter="Out1">
                  <connectionPointOut />
                </variable>'''
                    prev = (b, 'Out1')
                nl = '\n'
                self.out.append(f'''            <block localId="{b}" typeName="{op}">
              <position x="0" y="0" />
              <inputVariables>
{nl.join(inputs)}
              </inputVariables>
              <inOutVariables />
              <outputVariables>
{outputs}
              </outputVariables>
{ADDDATA_OPERATOR}
            </block>''')
            elif kind == 'Y':
                i = self._id()
                self.out.append(f'''            <coil localId="{i}" negated="false" storage="{el[2]}">
              <position x="0" y="0" />
              <connectionPointIn>
                {self._conn(prev)}
              </connectionPointIn>
              <connectionPointOut />
              <variable>{escape(el[1])}</variable>
            </coil>''')
                prev = (i, None)
            else:
                raise ValueError(kind)

    def xml(self):
        return '\n'.join(
            ['          <LD>', '            <!--ObjectVersion: LD1-->',
             '''            <leftPowerRail localId="0">
              <position x="0" y="0" />
              <connectionPointOut formalParameter="none" />
            </leftPowerRail>'''] + self.out +
            ['''            <rightPowerRail localId="2147483646">
              <position x="0" y="0" />
              <connectionPointIn />
            </rightPowerRail>''', '          </LD>'])


def type_xml(t):
    if t.startswith('ARRAY'):
        # ARRAY[lo..hi] OF BASE
        rng, base = t[len('ARRAY['):].split('] OF ')
        lo, hi = rng.split('..')
        return (f'<array><dimension lower="{lo}" upper="{hi}" />'
                f'<baseType><{base} /></baseType></array>')
    if t.startswith('POINTER TO '):
        return f'<pointer><baseType><{t[len("POINTER TO "):]} /></baseType></pointer>'
    return f'<{t} />'


def var_block(tag, vars_):
    lines = [f'          <{tag}>']
    for name, t, comment in vars_:
        lines.append(f'            <variable name="{name}">')
        lines.append(f'              <type>{type_xml(t)}</type>')
        if comment:
            lines.append(f'              <documentation><xhtml xmlns="http://www.w3.org/1999/xhtml">{escape(comment)}</xhtml></documentation>')
        lines.append('            </variable>')
    lines.append(f'          </{tag}>')
    return '\n'.join(lines)


def project(pou_name, inputs, outputs, locals_, body, folders):
    iface = '\n'.join([var_block('inputVars', inputs), var_block('outputVars', outputs),
                       var_block('localVars', locals_)])
    open_f = ''.join(f'<Folder Name="{f}">' for f in folders)
    close_f = '</Folder>' * len(folders)
    return f'''<?xml version="1.0" encoding="utf-8"?>
<project xmlns="http://www.plcopen.org/xml/tc6_0200">
  <fileHeader companyName="" productName="CODESYS" productVersion="CODESYS V3.5 SP22 Patch 3" creationDateTime="2026-12-02T22:30:00" />
  <contentHeader name="AdventOfCode.project" modificationDateTime="2026-12-02T22:30:00">
    <coordinateInfo>
      <fbd><scaling x="1" y="1" /></fbd>
      <ld><scaling x="1" y="1" /></ld>
      <sfc><scaling x="1" y="1" /></sfc>
    </coordinateInfo>
  </contentHeader>
  <types>
    <dataTypes />
    <pous>
      <pou name="{pou_name}" pouType="functionBlock">
        <interface>
{iface}
        </interface>
        <body>
{body.xml()}
        </body>
      </pou>
    </pous>
  </types>
  <instances>
    <configurations />
  </instances>
  <addData>
    <data name="http://www.3s-software.com/plcopenxml/projectstructure" handleUnknown="discard">
      <ProjectStructure>{open_f}<Object Name="{pou_name}" />{close_f}</ProjectStructure>
    </data>
  </addData>
</project>
'''
