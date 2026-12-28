"""Recréer le rapport sous Windows avec Python, ReportLab et les polices système."""
from pathlib import Path
from reportlab.pdfgen.canvas import Canvas
from reportlab.pdfbase import pdfmetrics as fonts
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.lib.utils import simpleSplit
from reportlab.lib.colors import HexColor
from reportlab.lib.pagesizes import A4

root = Path(__file__).resolve().parent
for face, file in [('R', 'arial'), ('B', 'arialbd')]:
    fonts.registerFont(TTFont(face, f'C:/Windows/Fonts/{file}.ttf'))
pages = (root / 'Rapport_ORCL19.md').read_text(encoding='utf8').split('\n## ')[1:]
pdf = Canvas(str(root / 'Rapport_ORCL19.pdf'), pagesize=A4, invariant=1)
pdf.setTitle('Administration et optimisation Oracle 19c')
pdf.setAuthor('Projet LSI')
navy, teal, ink = '#153048', '#00726D', '#243B50'
W, H = A4


def box(x, y, width, height, color):
    pdf.setFillColor(HexColor(color))
    pdf.rect(x, y, width, height, stroke=0, fill=1)


def label(x, y, text, size=11, face='R', color=ink):
    assert x + fonts.stringWidth(text, face, size) <= W-32, text
    pdf.setFillColor(HexColor(color))
    pdf.setFont(face, size)
    pdf.drawString(x, y, text)


for page, block in enumerate(pages, 1):
    head, body = block.split('\n', 1)
    box(0, H-8, W, 8, teal)
    label(44, 799, 'ORACLE 19c     /     ADMINISTRATION ET OPTIMISATION', 9, 'B', teal)
    label(478, 799, 'LSI     /     2026', 9, 'B', teal)
    label(44, 750, head, 23, 'B', navy)
    y = 714
    for part in body.strip().split('\n\n'):
        if part.startswith('### '):
            title, part = part.split('\n', 1)
            label(44, y, title[4:], 14, 'B', teal)
            y -= 21
        if part.startswith('|'):
            for i, row in enumerate(part.splitlines()):
                if row.startswith('|---'):
                    continue
                cells = row.strip('|').split('|')
                widths = {3:[151,176,180],5:[120,70,100,146,71],
                          6:[110,64,87,82,82,82]}[len(cells)]
                x = 44
                box(x, y-18, 507, 24, navy if not i else ('#E7F3F2' if i%2 else '#F2F6F9'))
                for cell, width in zip(cells, widths):
                    face = 'B' if not i else 'R'
                    size = min(10, (width-14)/fonts.stringWidth(cell, face, 1))
                    assert size >= 8, cell
                    label(x+7, y-10, cell, size, face, ink if i else '#FFFFFF')
                    x += width
                y -= 24
            y -= 8
        else:
            for line in simpleSplit(part, 'R', 11.4, 507):
                label(44, y, line, 11.4)
                y -= 16
        y -= 14
    assert y >= 49, (head,y)
    print(page, 'bottom', y)
    if page == 4:
        import statistics
        source = root.parent / 'preuves/03_optimisation/chrono_avant_index_VALIDE.txt'
        series = {}
        for row in source.read_bytes().decode('latin1').splitlines():
            if row.startswith('MESURE;R'):
                _, name, rep, ms, _, _ = row.split(';')
                series.setdefault(name, []).append(float(ms))
        assert len(series) == 5 and y >= 177
        label(44, 178, 'Dispersion des cinq passages', 12, 'B', teal)
        label(320, 178, 'Points : temps individuels    |    Trait : médiane', 9)
        for tick in range(0, 901, 150):
            x = 145 + tick * .42
            box(x, 81, .5, 78, '#CFDFE5')
            label(x-4, 68, str(tick), 8)
        label(543, 68, 'ms', 8)
        for n, (name, values) in enumerate(series.items()):
            assert len(values) == 5 and max(values) <= 900
            yy = 151 - n * 15.5
            label(44, yy-3, name, 8.5, 'B', navy)
            for i, value in enumerate(values):
                pdf.setFillColor(HexColor(teal))
                pdf.circle(145+value*.42, yy+(i-2)*1.7, 2.1, fill=1, stroke=0)
            box(144+statistics.median(values)*.42, yy-6, 2, 12, '#C15A16')
    box(44, 54, 507, 1, '#AEC4CE')
    label(44, 33, 'ORCL     /     APP_OWNER1      ·      Rapport technique intermédiaire', 9, 'R', navy)
    label(508, 33, f'{page:02} / {len(pages):02}', 9, 'B', teal)
    pdf.showPage()
pdf.save()
