"""Draws the operator screen in a CODESYS project. Used by codesys_import.py.

Runs in the CODESYS script engine and needs CODESYS Visualization 4.10 or later.
The screen reads and writes PRG_Main only.

Setting a property by script takes about 10 MB that CODESYS does not give back, too
much for a whole screen. So one element of each kind is made by script, with a marker
in every property. It is exported, copied in the file with the real values, and the
file is imported as the finished screen. The property names are the ones that the
visualization editor shows in English.

Grey is normal. White means open or running. Colour is kept for abnormal states
(amber) and alarms (red).
"""
import io
import os
import re
import uuid
from xml.sax.saxutils import escape

import clr
clr.AddReference("System.Drawing")
clr.AddReference("PropertyView")
from System.Drawing import Color, Font, FontStyle  # noqa: E402
from _3S.CoDeSys.PropertyView import ColorFontView  # noqa: E402

NAME = "OperatorScreen"
CONTROL = "PRG_Main.fbControl."
FIELD = "PRG_Main.fbSim.stIn."
ALARMS = "PRG_Main.fbAlarms."

BACKGROUND = (212, 212, 212)
PANEL = (226, 226, 226)
OFF = (120, 120, 120)
ON = (255, 255, 255)
LINE = (110, 110, 110)
LIQUID = (160, 160, 160)
TEXT = (30, 30, 30)
DIM = (120, 120, 120)
AMBER = (255, 176, 0)
RED = (200, 0, 0)

REACTOR_FULL_L = 1000.0
VALVE_NAMES = {
    "XV201": "XV-201 Solvent",
    "XV202": "XV-202 Reactant A",
    "XV203": "XV-203 Reagent B",
    "XV220": "XV-220 Outlet",
}
ALARM_ROWS = [
    ("fbValve", "Valve fault"),
    ("fbAgitator", "Agitator M-200 fault"),
    ("fbPump", "Pump P-220 fault"),
    ("fbSensor", "Temperature probe fault"),
    ("fbTempHigh", "Temperature high"),
    ("fbTempHighHigh", "Temperature high high"),
    ("fbLevelHigh", "Level high high"),
    ("fbStep", "Step took too long"),
]
# button, variable that is TRUE while it is pressed
COMMANDS = [(n, "PRG_Main.stCmd.x" + n) for n in ("Start", "Hold", "Restart", "Stop", "Abort", "Reset")]
COMMANDS += [("Empty", "PRG_Main.xCmdEmpty"), ("Ack", "PRG_Main.xCmdAck")]


# Markers, one per property. Numbers that the screen itself never uses.
X, Y, WIDTH, HEIGHT = 7001, 7002, 7003, 7004
FONT_SIZE = 77
FILL, FRAME, ALARM_FILL, ALARM_FRAME, INK = [(1, 2, n) for n in range(3, 8)]
SHAPE = [("Position.X", X), ("Position.Y", Y), ("Position.Width", WIDTH),
         ("Position.Height", HEIGHT), ("Texts.Text", "@TEXT@")]
DRAWING = [
    ("Text properties.Horizontal alignment", "RIGHT"),
    ("Text variables.Text variable", "@VARIABLE@"),
    ("State variables.Invisible", "@HIDDEN@"),
    ("Color variables.Toggle color", "@SWITCH@"),
    ("Color variables.Normal state.Fill color", "@FILL@"),
    ("Color variables.Normal state.Frame color", "@FRAME@"),
    ("Font variables.Color", "@INK@"),
    ("Relative movement.Movement top-left.Y", "@MOVE@"),
    ("Appearance.Line style", "PS_HOLLOW"),
    ("Appearance.Fill attributes", "BS_HOLLOW"),
]
# Only written when the element uses them; otherwise CODESYS keeps its default.
OPTIONAL = ["@VARIABLE@", "@HIDDEN@", "@SWITCH@", "@FILL@", "@FRAME@", "@INK@", "@MOVE@",
            "PS_HOLLOW", "BS_HOLLOW"]
MEMBER = re.compile(r"(?ms)^( *)<Single Type=\"\{c694e3a2-[^\n]*\n.*?^\1</Single>\n")
ELEMENT = re.compile(r"(?ms)^( *)<Single Type=\"\{f86c2928-[^\n]*\n.*?^\1</Single>\n")


class Screen(object):
    """Collects the elements. finish() turns them into one visualization."""

    def __init__(self, app, element_type, event_type):
        self.app, self.types, self.events = app, element_type, event_type
        self.elements = []

    def element(self, kind, x, y, w, h, text="", size=10, bold=False, ink=TEXT, fill=PANEL,
                frame=LINE, switched=PANEL, switched_frame=LINE, align="LEFT", **optional):
        self.elements.append((kind, {
            X: x, Y: y, WIDTH: w, HEIGHT: h, X + WIDTH // 2: x + w // 2, Y + HEIGHT // 2: y + h // 2,
            argb(FILL): argb(fill), argb(FRAME): argb(frame),
            argb(ALARM_FILL): argb(switched), argb(ALARM_FRAME): argb(switched_frame),
            argb(INK): argb(ink), FONT_SIZE: size, "bold": bold, "RIGHT": align, "@TEXT@": text,
        }, optional))

    def box(self, x, y, w, h, fill, frame=None, kind="Rectangle", switch=None, switched=PANEL,
            hidden=None, move=None, fill_code=None, frame_code=None):
        """switch: expression that changes the fill to the colour in switched."""
        self.element(kind, x, y, w, h, fill=fill, frame=frame or fill, switched=switched,
                     switched_frame=frame or switched, SWITCH=switch, HIDDEN=hidden, MOVE=move,
                     FILL=fill_code, FRAME=frame_code)

    def text(self, x, y, w, h, text, variable=None, size=10, bold=False, ink=TEXT,
             align="LEFT", hidden=None, ink_code=None):
        self.element("Rectangle", x, y, w, h, text, size, bold, ink, align=align,
                     VARIABLE=variable, HIDDEN=hidden, INK=ink_code, hollow=True)

    def button(self, x, y, w, h, text, tap=None, code=None):
        """tap: variable that is TRUE while the button is pressed. code: runs on a click."""
        self.element("TapButton" if tap else "CodeButton", x, y, w, h, text, 11, True,
                     fill=(190, 190, 190), TAP=tap, CODE=code)

    def pipe(self, *points):
        for (x1, y1), (x2, y2) in zip(points, points[1:]):
            self.box(min(x1, x2) - 2, min(y1, y2) - 2, abs(x2 - x1) + 4, abs(y2 - y1) + 4, LINE)

    def valve(self, tag, x, y, dx=-50, align="HCENTER"):
        """x, y is the centre. dx places the texts."""
        is_open, is_closed = FIELD + "x%s_Open" % tag, FIELD + "x%s_Closed" % tag
        self.box(x - 12, y - 9, 24, 18, OFF, TEXT, switch=is_open, switched=ON)
        self.text(x + dx, y - 27, 120, 16, VALVE_NAMES[tag], align=align, size=9)
        self.text(x + dx, y + 11, 120, 15, "%s",
                  choose(is_open, is_closed, "'MOVING'", "'CLOSED'", "'OPEN'", "'SWITCH ERROR'"),
                  align=align, size=8)

    def control_valve(self, name, x, y, output):
        """x, y is the centre. output: opening in percent."""
        self.box(x - 14, y - 10, 28, 20, OFF, TEXT, switch=output + " > 0.0", switched=ON)
        self.text(x - 70, y - 28, 140, 16, name, align="HCENTER", size=9)
        self.text(x - 60, y + 11, 120, 15, "%.0f %%", output, align="HCENTER", size=9)

    def motor(self, x, y, running):
        self.box(x - 18, y - 18, 36, 36, OFF, TEXT, kind="Ellipse", switch=running, switched=ON)

    def value(self, x, y, tag, form, variable):
        self.box(x, y, 142, 22, PANEL, LINE)
        self.text(x + 4, y, 50, 22, tag, size=9)
        self.text(x + 52, y, 86, 22, form, variable, bold=True, align="RIGHT")

    def finish(self, folder):
        visu = self.app.create_visualobject(NAME)
        kinds = ["Rectangle", "RoundedRectangle", "Ellipse", "TapButton", "CodeButton"]
        for kind in kinds:
            self.make_template(visu, kind)
        file_name = os.path.join(folder, NAME + ".export")
        visu.export_native(file_name)
        visu.remove()
        with io.open(file_name, encoding="utf-8-sig") as f:
            xml = f.read().replace("\r\n", "\n")
        found = list(ELEMENT.finditer(xml))
        if len(found) != len(kinds):
            raise RuntimeError("screen template: %d elements in the export" % len(found))
        templates = dict(zip(kinds, [m.group(0) for m in found]))
        body = [fill_template(templates[kind], number, values, optional)
                for number, (kind, values, optional) in enumerate(self.elements)]
        with io.open(file_name, "w", encoding="utf-8") as f:
            f.write(xml[:found[0].start()] + u"".join(body) + xml[found[-1].end():])
        self.app.import_native(file_name)
        if not self.app.find(NAME, False):
            raise RuntimeError("the screen was not imported")

    def make_template(self, visu, kind):
        button = kind.endswith("Button")
        element = visu.visual_element_list.add_element(
            getattr(self.types, "Button" if button else kind))
        font = ColorFontView(color(INK), Font("Arial", FONT_SIZE, FontStyle.Bold))
        font.FontName = font.WindowsFontName = "Arial"  # not filled in by the constructor
        values = SHAPE + [("Text properties.Font", font)]
        if button:
            values.append(("Colors.Color", color(FILL)))
        else:
            values += DRAWING + [("Colors.%s state.%s color" % names, color(marker))
                                 for names, marker in ((("Normal", "Fill"), FILL),
                                                       (("Normal", "Frame"), FRAME),
                                                       (("Alarm", "Fill"), ALARM_FILL),
                                                       (("Alarm", "Frame"), ALARM_FRAME))]
        if kind == "TapButton":
            values.append(("Input configuration.Tap.Variable", "@TAP@"))
        for name, value in values:
            element.set_property(name, value)
        if kind == "CodeButton":
            element.add_input_action(visu.input_action_factory.create_execute_st_code("@CODE@"),
                                     self.events.OnMouseClick)


def fill_template(xml, number, values, optional):
    used = dict(("@%s@" % k, v) for k, v in optional.items() if v)
    if optional.get("hollow"):
        used["PS_HOLLOW"], used["BS_HOLLOW"] = "PS_HOLLOW", "BS_HOLLOW"

    def member(match):
        block = match.group(0)
        if ">%s<" % FONT_SIZE in block:
            block = block.replace('<Single Type="uint">2<',
                                  '<Single Type="uint">%d<' % (2 if values["bold"] else 0))
        for marker in OPTIONAL:
            if ">%s<" % marker in block and marker not in used:
                return ""
        return block

    xml = MEMBER.sub(member, xml)
    table = dict((str(k), v) for k, v in values.items())
    table.update(used)
    xml = re.sub(r">(%s)<" % "|".join(re.escape(k) for k in table),
                 lambda m: ">%s<" % escape(u"%s" % table[m.group(1)]), xml)
    for name, value in (("VisualElementIdentifier", "GenElemInst_%d" % (number + 1)),
                        ("VisualElementId", number),
                        ("VisualElementIdentification", uuid.uuid4())):
        xml = re.sub(r'(<Single Name="%s" Type="[^"]*">)[^<]*' % name,
                     lambda m: m.group(1) + str(value), xml)
    return xml


def color(rgb):
    return Color.FromArgb(255, *rgb)


def argb(rgb):
    return 0xFF000000 + rgb[0] * 65536 + rgb[1] * 256 + rgb[2]


def dword(rgb):
    return "DWORD#16#%08X" % argb(rgb)


def choose(first, second, neither, only_second, only_first, both):
    """ST expression that picks one of four values from two BOOLs."""
    return "SEL(%s, SEL(%s, %s, %s), SEL(%s, %s, %s))" % (
        first, second, neither, only_second, second, only_first, both)


def draw_process(s):
    s.box(10, 50, 700, 480, BACKGROUND, LINE)
    # Pipes first, so that the equipment covers their ends.
    for y in (140, 195, 250):
        s.pipe((30, y), (300, y))
    s.pipe((440, 330), (690, 330))
    s.pipe((440, 395), (690, 395))
    s.pipe((360, 400), (360, 490), (690, 490))

    # Jacket, then the reactor, 0 to 1000 L
    s.box(270, 275, 180, 152, (196, 196, 196), TEXT)
    s.box(290, 110, 140, 300, PANEL, TEXT)
    s.box(292, 112, 136, 296, LIQUID,
          move="LIMIT(0, REAL_TO_INT(296.0 * (1.0 - %srLT200_L / %s)), 296)" % (FIELD, REACTOR_FULL_L))
    s.box(290, 141, 140, 2, RED)
    s.text(384, 124, 44, 16, "900 L", size=8)
    s.box(358, 92, 5, 270, TEXT)
    s.box(325, 356, 71, 8, TEXT)
    s.motor(360, 76, FIELD + "xM200_Running")
    s.text(386, 58, 150, 18, "M-200 Agitator", bold=True, size=9)
    s.text(386, 75, 120, 16, "%s", "SEL(" + FIELD + "xM200_Running, 'STOPPED', 'RUNNING')", size=8)
    s.text(180, 66, 150, 20, "R-200 reactor", bold=True)
    s.text(278, 410, 60, 16, "Jacket", size=8)

    for tag, y in (("XV201", 140), ("XV202", 195), ("XV203", 250)):
        s.valve(tag, 100, y, dx=-60)
    s.value(20, 290, "FT-203", "%.1f L/min", FIELD + "rFT203_Lmin")
    s.value(540, 110, "LT-200", "%.0f L", FIELD + "rLT200_L")
    s.value(540, 136, "TT-200", u"%.1f \u00b0C", FIELD + "rTT200_C")
    s.value(540, 162, "AT-200", u"%.1f %% A", FIELD + "rAT200_pct")
    s.value(540, 214, "TIC-210", u"%.0f \u00b0C", CONTROL + "fbEquipment.fbTemp.rJacketSp_C")
    s.value(540, 240, "TT-210", u"%.1f \u00b0C", FIELD + "rTT210_C")
    s.text(440, 214, 98, 22, "Jacket setpoint", size=8, align="RIGHT")
    s.text(440, 240, 98, 22, "Jacket", size=8, align="RIGHT")
    s.text(440, 162, 98, 22, "Unreacted A", size=8, align="RIGHT")
    s.text(440, 136, 98, 22, "Reactor", size=8, align="RIGHT")
    s.text(440, 110, 98, 22, "Volume", size=8, align="RIGHT")
    s.control_valve("TV-210 Steam", 590, 330, CONTROL + "stOut.rTV210_pct")
    s.control_valve("TV-211 Cooling water", 590, 395, CONTROL + "stOut.rTV211_pct")

    s.valve("XV220", 450, 490, dx=-60)
    s.motor(580, 490, FIELD + "xP220_Running")
    s.text(605, 494, 90, 16, "P-220", bold=True, size=9)
    s.text(605, 509, 90, 15, "%s", "SEL(" + FIELD + "xP220_Running, 'STOPPED', 'RUNNING')", size=8)


def draw_status(s):
    state = CONTROL + "eState"
    normal = " OR ".join("%s = E_PhaseState.%s" % (state, n) for n in ("IDLE", "RUNNING", "COMPLETE"))
    fault = CONTROL + "eFault <> E_FaultCode.NONE"
    react = CONTROL + "iPhase = 4"
    s.box(720, 50, 294, 226, PANEL, LINE)
    s.text(730, 56, 100, 34, "Batch state")
    s.box(830, 58, 176, 30, ON, LINE, switch="NOT (%s)" % normal, switched=AMBER)
    s.text(830, 58, 176, 30, "%s", "PRG_Main.fbTexts.sState", size=14, bold=True, align="HCENTER")
    s.text(730, 94, 100, 24, "Phase")
    s.text(830, 94, 180, 24, "%s", "PRG_Main.fbTexts.sPhase", bold=True)
    s.text(730, 120, 100, 24, "Step")
    s.text(830, 120, 180, 24, "%s", "PRG_Main.fbTexts.sStep", bold=True)
    for y, name, form, value, target in (
            (146, "Reagent B", "%.1f L", "fbReact.rDosed_L", "of 100 L"),
            (172, "Ageing", "%.0f s", "fbReact.rAged_s", "min. 600 s")):
        s.text(730, y, 100, 24, name)
        s.text(830, y, 76, 24, form, CONTROL + value, bold=True, hidden="NOT (%s)" % react)
        s.text(908, y, 100, 24, target, hidden="NOT (%s)" % react)
        s.text(830, y, 100, 24, "-", bold=True, hidden=react)
    s.text(730, 202, 100, 20, "Active fault")
    s.box(730, 226, 276, 40, PANEL, LINE, switch=fault, switched=RED)
    s.text(738, 226, 262, 40, "%s", "PRG_Main.fbTexts.sFault", size=12, bold=True,
           ink_code="SEL(%s, %s, %s)" % (fault, dword(TEXT), dword(ON)))


def draw_alarms(s):
    s.box(720, 286, 294, 244, PANEL, LINE)
    s.text(730, 289, 270, 22, "Alarms", bold=True)
    for row, (block, name) in enumerate(ALARM_ROWS):
        y = 312 + 27 * row
        active, unacked = ALARMS + block + ".xActive", ALARMS + block + ".xUnacked"
        ink = choose(active, unacked, dword(DIM), dword(TEXT), dword(RED), dword(ON))
        s.box(728, y, 278, 24, PANEL,
              fill_code=choose(active, unacked, dword(PANEL), dword(AMBER), dword(PANEL), dword(RED)),
              frame_code=choose(active, unacked, dword(PANEL), dword(AMBER), dword(RED), dword(RED)))
        s.text(734, y, 146, 24, name, size=9, ink_code=ink)
        s.text(880, y, 122, 24, "%s", choose(
            active, unacked, "'Normal'", "'CLEARED, NOT ACK'", "'ACTIVE, ACK'",
            "'ACTIVE, NOT ACK'"), size=8, align="RIGHT", ink_code=ink)


def draw_commands(s):
    s.box(10, 540, 700, 70, PANEL, LINE)
    for i, (name, variable) in enumerate(COMMANDS):
        s.button(18 + 86 * i, 552, 80, 46, name, tap=variable)
    s.box(720, 540, 294, 70, PANEL, LINE)
    s.text(730, 543, 190, 20, "Simulation speed", size=9)
    s.text(930, 543, 76, 20, "x %d", "PRG_Main.iSpeedUp", bold=True, align="RIGHT")
    for i, speed in enumerate((1, 10, 50)):
        s.button(730 + 94 * i, 566, 86, 36, "x %d" % speed, code="PRG_Main.iSpeedUp := %d;" % speed)


def draw(app, element_type, event_type, folder):
    s = Screen(app, element_type, event_type)
    s.box(0, 0, 1024, 620, BACKGROUND)
    s.text(14, 8, 500, 34, "Batch reactor", size=18, bold=True)
    s.text(514, 8, 500, 34, "Simulated process", ink=DIM, align="RIGHT")
    draw_process(s)
    draw_status(s)
    draw_alarms(s)
    draw_commands(s)
    s.finish(folder)
    return "%s, %d elements" % (NAME, len(s.elements))
