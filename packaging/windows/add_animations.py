# -*- coding: utf-8 -*-
"""Inject smooth staggered entrance animations + soft fade transitions into a PPTX."""
import sys, shutil, zipfile, re
from lxml import etree

SRC = sys.argv[1]
DST = sys.argv[2] if len(sys.argv) > 2 else SRC

P = 'http://schemas.openxmlformats.org/presentationml/2006/main'
A = 'http://schemas.openxmlformats.org/drawingml/2006/main'
NS = {'p': P, 'a': A}
def q(tag):
    return '{%s}%s' % (P, tag)

STAGGER = 130       # ms between shapes
FADE_DUR = 500      # ms fade length
MAX_DELAY = 2500

# shape types we animate (skip decorative background rects/ovals is hard; we animate all visible)
def build_timing(shape_ids):
    """Construct a <p:timing> tree with sequential (afterEffect) fade entrances."""
    timing = etree.Element(q('timing'))
    tnLst = etree.SubElement(timing, q('tnLst'))
    par_root = etree.SubElement(tnLst, q('par'))
    ctn_root = etree.SubElement(par_root, q('cTn'), id='1', dur='indefinite', restart='never', nodeType='tmRoot')
    child_root = etree.SubElement(ctn_root, q('childTnLst'))
    seq = etree.SubElement(child_root, q('seq'), concurrent='1', nextAc='seek')
    ctn_seq = etree.SubElement(seq, q('cTn'), id='2', dur='indefinite', nodeType='mainSeq')
    child_seq = etree.SubElement(ctn_seq, q('childTnLst'))
    par_main = etree.SubElement(child_seq, q('par'))
    ctn_main = etree.SubElement(par_main, q('cTn'), id='3', fill='hold')
    stc_main = etree.SubElement(ctn_main, q('stCondLst'))
    etree.SubElement(stc_main, q('cond'), delay='indefinite')
    cond = etree.SubElement(stc_main, q('cond'), evt='onBegin', delay='0')
    etree.SubElement(cond, q('tn'), val='2')
    child_main = etree.SubElement(ctn_main, q('childTnLst'))

    idc = [4]
    for i, spid in enumerate(shape_ids):
        delay = min(i * STAGGER, MAX_DELAY)
        par = etree.SubElement(child_main, q('par'))
        ctn = etree.SubElement(par, q('cTn'), id=str(idc[0]), presetID='10',
                               presetClass='entr', presetSubtype='0', fill='hold',
                               grpId='0', nodeType='afterEffect')
        idc[0] += 1
        stc = etree.SubElement(ctn, q('stCondLst'))
        etree.SubElement(stc, q('cond'), delay=str(delay))
        cchild = etree.SubElement(ctn, q('childTnLst'))
        # set visibility
        st = etree.SubElement(cchild, q('set'))
        bhv = etree.SubElement(st, q('cBhvr'))
        etree.SubElement(bhv, q('cTn'), id=str(idc[0]), dur='1', fill='hold')
        idc[0] += 1
        tgt = etree.SubElement(bhv, q('tgtEl'))
        etree.SubElement(tgt, q('spTgt'), spid=str(spid))
        al = etree.SubElement(bhv, q('attrNameLst'))
        etree.SubElement(al, q('attrName')).text = 'style.visibility'
        toel = etree.SubElement(st, q('to'))
        etree.SubElement(toel, q('strVal'), val='visible')
        # fade effect
        ae = etree.SubElement(cchild, q('animEffect'), transition='in', filter='fade')
        bhv2 = etree.SubElement(ae, q('cBhvr'))
        etree.SubElement(bhv2, q('cTn'), id=str(idc[0]), dur=str(FADE_DUR))
        idc[0] += 1
        tgt2 = etree.SubElement(bhv2, q('tgtEl'))
        etree.SubElement(tgt2, q('spTgt'), spid=str(spid))
    return timing


def collect_shape_ids(root):
    ids = []
    spTree = root.find('.//' + q('spTree'))
    if spTree is None:
        return ids
    for el in spTree:
        tag = el.tag
        if tag in (q('sp'), q('pic'), q('graphicFrame'), q('cxnSp'), q('grpSp')):
            cNvPr = el.find('.//' + q('cNvPr'))
            if cNvPr is not None:
                ids.append(int(cNvPr.get('id')))
    return ids


def process(xml_bytes):
    root = etree.fromstring(xml_bytes)
    ids = collect_shape_ids(root)
    # remove any existing timing
    for t in root.findall(q('timing')):
        root.remove(t)
    if ids:
        root.append(build_timing(ids))
    # soft fade transition
    for t in root.findall(q('transition')):
        root.remove(t)
    trans = etree.Element(q('transition'), spd='slow')
    etree.SubElement(trans, q('fade'))
    csld = root.find(q('cSld'))
    if csld is not None:
        csld.addnext(trans)
    return etree.tostring(root, xml_declaration=True, encoding='UTF-8', standalone=True)


def main():
    tmp = DST + '.tmp'
    with zipfile.ZipFile(SRC, 'r') as zin, zipfile.ZipFile(tmp, 'w', zipfile.ZIP_DEFLATED) as zout:
        for item in zin.infolist():
            data = zin.read(item.filename)
            if re.match(r'ppt/slides/slide\d+\.xml$', item.filename):
                data = process(data)
            zout.writestr(item, data)
    shutil.move(tmp, DST)
    n = len([1 for i in zipfile.ZipFile(DST).namelist() if re.match(r'ppt/slides/slide\d+\.xml$', i)])
    print('ANIMATED:%d slides -> %s' % (n, DST))


if __name__ == '__main__':
    main()
