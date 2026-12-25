"""Draws the Phase 2 report figures. The waveforms are plotted from the VCD files
written by the testbenches. Run from the repo root after ./run_tests.sh:

    vvp -n work/tb_alu +VCD
    uv run --no-project --with matplotlib python docs/figures/plot_figures.py
"""
import re
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Polygon, Rectangle

plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 8})
OUT = "docs/figures/"


def read_vcd(path, wanted):
    """Return {name: [(time_ns, value or None)]} for the full signal paths wanted."""
    ids, scope, data, t = {}, [], {w: [] for w in wanted}, 0
    for line in open(path):
        p = line.split()
        if not p:
            continue
        if p[0] == "$scope":
            scope.append(p[2])
        elif p[0] == "$upscope":
            scope.pop()
        elif p[0] == "$var":
            name = ".".join(scope + [p[4]])
            if name in data:
                ids.setdefault(p[3], []).append(name)
        elif p[0][0] == "#":
            t = int(p[0][1:]) / 1000
        else:
            m = re.match(r"b([01xz]+)$", p[0])
            val, key = (m.group(1), p[1]) if m else (p[0][0], p[0][1:])
            for name in ids.get(key, []):
                if data[name] and data[name][-1][0] == t:
                    data[name].pop()             # keep only the settled value
                new = None if re.search("[xz]", val) else int(val, 2)
                if not data[name] or data[name][-1][1] != new:
                    data[name].append((t, new))
    assert all(data.values()), [k for k, v in data.items() if not v]
    return data


def waves(path, rows, t0, t1, out, height):
    data = read_vcd(path, [r[0] for r in rows])
    fig, ax = plt.subplots(figsize=(7.4, height))
    for k, (sig, label, fmt) in enumerate(rows):
        y = -k * 1.35
        ax.text(t0 - (t1 - t0) * 0.012, y + 0.45, label, ha="right", va="center", family="monospace")
        ev = [e for e in data[sig] if e[0] < t1] + [(t1, None)]
        for (a, v), (b, _) in zip(ev, ev[1:]):
            a = max(a, t0)
            if b <= a or v is None:      # undefined before reset: leave blank
                continue
            if fmt == "bit":
                ax.plot([a, b], [y + 0.9 * v] * 2, color="#17365D", lw=1.1)
                if b < t1:
                    ax.plot([b, b], [y, y + 0.9], color="#17365D", lw=1.1)
            else:
                d = min((t1 - t0) * 0.003, (b - a) / 3)
                ax.add_patch(Polygon([(a, y + .45), (a + d, y + .9), (b - d, y + .9), (b, y + .45),
                                      (b - d, y), (a + d, y)], fc="#E8EFF7", ec="#17365D", lw=0.8))
                if (b - a) > (t1 - t0) * 0.03:
                    ax.text((a + b) / 2, y + 0.43, fmt(v), ha="center", va="center", fontsize=5.6,
                            family="monospace")
    ax.set_xlim(t0, t1)
    ax.set_ylim(-(len(rows) - 1) * 1.35 - 0.2, 1.1)
    ax.set_yticks([])
    ax.set_xticks(range(int(t0), int(t1) + 1, 10))
    ax.set_xlabel("time (ns)")
    ax.grid(axis="x", color="#cccccc", lw=0.5)
    ax.set_axisbelow(True)
    for s in ("top", "left", "right"):
        ax.spines[s].set_visible(False)
    fig.savefig(OUT + out, dpi=220, bbox_inches="tight")
    plt.close(fig)


OPS = {0: "ADD", 1: "SUB", 2: "SLL", 3: "SLT", 4: "SLTU", 5: "XOR", 6: "SRL", 7: "SRA", 8: "OR", 9: "AND", 15: "PASSB"}
hx = lambda v: f"{v:08x}"
waves("work/tb_alu.vcd", [
    ("tb_alu.ctrl", "ctrl", lambda v: OPS[v]), ("tb_alu.a", "a", hx), ("tb_alu.b", "b", hx),
    ("tb_alu.result", "result", hx), ("tb_alu.zero", "zero", "bit"), ("tb_alu.sign", "sign", "bit"),
    ("tb_alu.overflow", "overflow", "bit")], 0, 140, "wave_alu.png", 2.6)
T = "tb_cpu.dut."
waves("work/smoke.vcd", [
    (T + "clk", "clk", "bit"), (T + "rst", "rst", "bit"), (T + "pc", "pc", hx), (T + "instr", "instr", hx),
    (T + "alu_result", "alu_result", hx), (T + "reg_we", "reg_we", "bit"),
    (T + "u_regfile.rd", "rd", lambda v: f"x{v}"), (T + "wb_data", "wb_data", hx),
    (T + "mem_write", "mem_write", "bit"), (T + "mem_read", "mem_read", "bit"),
    ("tb_cpu.a0", "x10 (a0)", hx)], 0, 105, "wave_cpu.png", 3.7)

# ---- Datapath diagram ------------------------------------------------------
fig, ax = plt.subplots(figsize=(7.4, 3.9))
DARK, CTRL = "#17365D", "#B45309"


def box(x, y, w, h, text, fc="#E8EFF7", fs=7):
    ax.add_patch(Rectangle((x, y), w, h, fc=fc, ec=DARK, lw=1.1, zorder=3))
    ax.text(x + w / 2, y + h / 2, text, ha="center", va="center", fontsize=fs, zorder=4)


def wire(pts, color=DARK, ls="-", arrow=True, dot=False):
    xs, ys = zip(*pts)
    ax.plot(xs[:-1] if arrow else xs, ys[:-1] if arrow else ys, color=color, ls=ls, lw=1, zorder=2)
    if arrow:
        ax.annotate("", pts[-1], pts[-2], zorder=2,
                    arrowprops=dict(arrowstyle="-|>", color=color, lw=1, ls=ls, shrinkA=0, shrinkB=0, mutation_scale=7))
    if dot:
        ax.plot(*pts[0], "o", color=color, ms=2.6, zorder=4)


def note(x, y, s, color=DARK, **k):
    ax.text(x, y, s, fontsize=5.8, color=color, zorder=5, **k)


box(0.6, 3.4, 0.8, 1.4, "PC")
box(2.2, 3.2, 1.6, 1.8, "Instruction\nRAM\n4 KiB")
box(1.7, 6.5, 2.1, 1.2, "Next PC\nPC+4 / PC+imm /\nALU result (JALR)", fs=6)
box(4.9, 6.5, 2.2, 1.2, "Control unit", fc="#FDF0E1")
box(4.9, 3.0, 2.0, 2.0, "Register file\n32 × 32\n2 read, 1 write")
box(4.9, 1.1, 2.0, 0.9, "Immediate\ngenerator")
box(8.0, 4.0, 0.5, 1.0, "mux\nA", fs=5.5)
box(8.0, 2.4, 0.5, 1.0, "mux\nB", fs=5.5)
box(9.4, 2.7, 1.4, 2.0, "ALU")
box(12.0, 2.5, 1.7, 2.0, "Data RAM\n8 KiB")
box(14.7, 2.5, 0.5, 2.0, "WB\nmux", fs=5.5)

wire([(1.4, 4.1), (2.2, 4.1)])
wire([(1.8, 4.1), (1.8, 5.6), (7.6, 5.6), (7.6, 4.8), (8.0, 4.8)], dot=True)
wire([(2.6, 5.6), (2.6, 6.5)], dot=True)
wire([(1.7, 7.1), (0.25, 7.1), (0.25, 4.1), (0.6, 4.1)])
wire([(3.8, 4.1), (4.9, 4.1)])
wire([(4.4, 4.1), (4.4, 7.1), (4.9, 7.1)], dot=True)
wire([(4.4, 4.1), (4.4, 1.55), (4.9, 1.55)])
wire([(6.9, 4.3), (8.0, 4.3)])
wire([(6.9, 3.15), (8.0, 3.15)])
wire([(6.9, 1.55), (7.65, 1.55), (7.65, 2.65), (8.0, 2.65)])
wire([(7.45, 3.15), (7.45, 0.75), (11.6, 0.75), (11.6, 2.9), (12.0, 2.9)], dot=True)
wire([(8.5, 4.4), (9.4, 4.4)])
wire([(8.5, 2.95), (9.4, 2.95)])
wire([(10.8, 3.7), (12.0, 3.7)])
wire([(11.3, 3.7), (11.3, 4.95), (14.3, 4.95), (14.3, 4.2), (14.7, 4.2)], dot=True)
wire([(13.7, 3.5), (14.7, 3.5)])
wire([(14.2, 2.8), (14.7, 2.8)])
wire([(15.2, 3.5), (15.6, 3.5), (15.6, 0.3), (4.65, 0.3), (4.65, 3.3), (4.9, 3.3)])
note(3.85, 4.2, "instr"); note(6.95, 4.4, "rs1"); note(6.95, 3.25, "rs2"); note(6.95, 1.65, "imm")
note(10.85, 3.8, "result"); note(13.75, 3.6, "load"); note(13.72, 2.88, "PC+4", ha="left")
note(9.2, 0.85, "store data (rs2)"); note(9.2, 0.4, "write-back data")
note(5.0, 5.68, "PC")

wire([(7.1, 7.1), (14.95, 7.1), (14.95, 4.5)], CTRL, "--")
for x, y, s in ((6.4, 5.0, "reg_write"), (8.25, 5.0, "alu_src_a/b"), (10.1, 4.7, "alu_ctrl"), (12.85, 4.5, "mem_read,\nmem_write")):
    wire([(x, 6.5 if x < 7 else 7.1), (x, y)], CTRL, "--")
    note(x + 0.08, 6.0, s, CTRL)
wire([(8.25, 4.0), (8.25, 3.4)], CTRL, "--")
note(15.0, 6.0, "wb_sel", CTRL)
wire([(4.9, 7.45), (3.8, 7.45)], CTRL, "--")
note(3.95, 7.85, "branch, jal, jalr", CTRL)
wire([(9.8, 4.7), (9.8, 8.3), (2.7, 8.3), (2.7, 7.7)], CTRL, "--")
note(7.4, 8.38, "Zero, result[0], result", CTRL)
ax.set_xlim(0, 16); ax.set_ylim(0, 8.7); ax.axis("off")
fig.savefig(OUT + "datapath.png", dpi=220, bbox_inches="tight")
