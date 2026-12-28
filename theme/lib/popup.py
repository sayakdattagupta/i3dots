"""Small themed popup windows for the bar, for things rofi cannot draw, like sliders."""
import fcntl
import json
import os
import queue
import subprocess
import tempfile
import threading
import tkinter as tk
from tkinter import font as tkfont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.realpath(__file__))))
with open(os.path.join(ROOT, "popup", "theme.json"), encoding="utf-8") as f:
    T = json.load(f)


def px(value):
    return max(1, round(value * T["scale"]))


class Popup(tk.Tk):
    """Opens next to the bar, under the pointer. Escape or a click elsewhere closes it."""

    def __init__(self, name, width):
        super().__init__(className=name)
        self.closed = False
        self.results = queue.SimpleQueue()
        self.withdraw()
        self.overrideredirect(True)
        self.pointer = self.winfo_pointerx()
        self.tk.call("tk", "scaling", T["dpi"] / 72)   # else the font is scaled twice
        size = -round(T["font_size"] * T["dpi"] / 72)   # negative: pixels, same as the other apps
        self.font = tkfont.Font(family=T["font"], size=size)
        self.bold = tkfont.Font(family=T["font"], size=size, weight="bold")
        self.configure(bg=T["accent"])
        self.inner = px(width)
        self.body = tk.Frame(self, bg=T["bg"], padx=px(16), pady=px(14))
        self.body.pack(padx=T["border"], pady=T["border"])
        tk.Frame(self.body, bg=T["bg"], width=self.inner, height=0).pack()
        self.bind_all("<Escape>", lambda e: self.close())
        self.bind_all("<ButtonPress>", self._outside, add="+")
        self.poll()

    def show(self):
        self.place_window()
        self.deiconify()
        self.lift()
        self._grab(40)

    def place_window(self):
        self.update_idletasks()
        w, h = self.winfo_reqwidth(), self.winfo_reqheight()
        gap = px(6)
        x = min(max(self.pointer - w // 2, gap), self.winfo_screenwidth() - w - gap)
        y = self.winfo_screenheight() - T["bar_size"] - gap - h if T["bar_bottom"] else T["bar_size"] + gap
        self.geometry(f"{w}x{h}+{x}+{y}")

    def _grab(self, tries):
        # the click that opened us may still be held, then the pointer is not free yet
        try:
            self.grab_set_global()
            self.focus_force()
        except tk.TclError:
            if tries:
                self.after(25, self._grab, tries - 1)
            else:
                self.close()

    def _outside(self, event):
        if self.closed:   # the click was on something that closed the window
            return
        x, y = event.x_root - self.winfo_rootx(), event.y_root - self.winfo_rooty()
        if not (0 <= x < self.winfo_width() and 0 <= y < self.winfo_height()):
            self.close()

    def close(self):
        self.closed = True
        for job in self.tk.splitlist(self.tk.call("after", "info")):
            self.after_cancel(job)
        self.grab_release()
        self.withdraw()
        self.after(1, self.destroy)   # not right now: the click that got us here is still being handled

    # --- work in the background, so a slow answer never freezes the window
    def task(self, work, done):
        def run():
            try:
                self.results.put((done, work()))
            except Exception:   # a tool that is missing or too slow: treat it as no answer
                self.results.put((done, None))
        threading.Thread(target=run, daemon=True).start()

    def poll(self):
        while not self.results.empty():
            done, result = self.results.get()
            done(result)
            if self.closed:
                return
        self.after(30, self.poll)

    def fit(self, text, width, font=None):
        """Shortens text with .. so it fits into width pixels."""
        font = font or self.font
        if font.measure(text) <= width:
            return text
        while text and font.measure(text + "..") > width:
            text = text[:-1]
        return text.rstrip() + ".."

    def label(self, parent, text, color="fg", bold=False, **kw):
        return tk.Label(parent, text=text, bg=T["bg"], fg=T[color], font=self.bold if bold else self.font,
                        bd=0, padx=0, pady=0, **kw)

    def button(self, parent, text, command, color="fg", **kw):
        """A label that lights up under the pointer."""
        w = self.label(parent, text, color, **kw)
        w.color = color
        w.bind("<Enter>", lambda e: w.configure(bg=T["surface"]))
        w.bind("<Leave>", lambda e: w.configure(bg=T["bg"]))
        w.bind("<Button-1>", lambda e: command())
        return w


class Slider(tk.Canvas):
    """Drag, click anywhere on it, or scroll. Calls command(value) with 0 to 100."""

    def __init__(self, parent, width, command, step=5, released=None):
        self.knob_w, self.knob_h, self.line = px(10), px(20), px(6)
        super().__init__(parent, width=width, height=self.knob_h + px(4), bg=T["bg"], highlightthickness=0, bd=0)
        self.w, self.command, self.step, self.released = width, command, step, released
        self.value, self.dim, self.dragging = 0, False, False
        self.track = self.create_rectangle(0, 0, 0, 0, width=0, fill=T["overlay"])
        self.fill = self.create_rectangle(0, 0, 0, 0, width=0)
        make = self.create_oval if T["radius"] else self.create_rectangle
        self.knob = make(0, 0, 0, 0, width=0)
        self.bind("<Button-1>", self._press)
        self.bind("<B1-Motion>", self._move)
        self.bind("<ButtonRelease-1>", self._release)
        self.bind("<Button-4>", lambda e: self.nudge(self.step))
        self.bind("<Button-5>", lambda e: self.nudge(-self.step))
        self.draw()

    def draw(self):
        mid = (self.knob_h + px(4)) // 2
        x = self.knob_w / 2 + min(max(self.value, 0), 100) / 100 * (self.w - self.knob_w)
        top, bottom = mid - self.line // 2, mid + self.line - self.line // 2
        self.coords(self.track, 0, top, self.w, bottom)
        self.coords(self.fill, 0, top, x, bottom)
        self.coords(self.knob, x - self.knob_w / 2, mid - self.knob_h / 2, x + self.knob_w / 2, mid + self.knob_h / 2)
        self.itemconfigure(self.fill, fill=T["muted"] if self.dim else T["accent"])
        self.itemconfigure(self.knob, fill=T["fg_dim"] if self.dim else T["fg"])

    def show(self, value, dim=False):
        """Shows a value that changed elsewhere. Ignored while you are dragging."""
        if not self.dragging:
            self.value, self.dim = value, dim
            self.draw()

    def _set(self, value):
        value = min(max(round(value), 0), 100)
        if value != self.value or self.dim:
            self.value, self.dim = value, False
            self.draw()
            self.command(value)

    def nudge(self, amount):
        self._set(self.value + amount)
        if self.released:
            self.released(self.value)

    def _at(self, event):
        self._set((event.x - self.knob_w / 2) / (self.w - self.knob_w) * 100)

    def _press(self, event):
        self.dragging = True
        self._at(event)

    def _move(self, event):
        if self.dragging:
            self._at(event)

    def _release(self, event):
        self.dragging = False
        if self.released:
            self.released(self.value)


class Sender:
    """Runs one command at a time, always with the newest value, so dragging a slider stays smooth."""

    def __init__(self, popup, command):
        self.popup, self.command, self.waiting, self.running = popup, command, None, None

    def send(self, value):
        self.waiting = value
        self._next()

    def _next(self):
        if self.running and self.running.poll() is None:
            self.popup.after(10, self._next)
        elif self.waiting is not None:
            self.running = subprocess.Popen(self.command(self.waiting), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            self.waiting = None
            self.popup.after(10, self._next)

    def busy(self):
        return self.waiting is not None or (self.running is not None and self.running.poll() is None)

    def finish(self):
        """Before closing: the last bit of a drag may still be waiting."""
        if self.running:
            self.running.wait()
        if self.waiting is not None:
            subprocess.run(self.command(self.waiting), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            self.waiting = None


class Choices(tk.Frame):
    """A few options next to each other, the chosen one is filled."""

    def __init__(self, popup, parent, options, chosen, command):
        super().__init__(parent, bg=T["surface"])
        for value, text in options:
            on = value == chosen
            w = tk.Label(self, text=f" {text} ", font=popup.font, bd=0, padx=px(4), pady=px(2),
                         bg=T["accent"] if on else T["surface"], fg=T["on_accent"] if on else T["fg"])
            w.pack(side="left")
            if not on:
                w.bind("<Enter>", lambda e, w=w: w.configure(bg=T["overlay"]))
                w.bind("<Leave>", lambda e, w=w: w.configure(bg=T["surface"]))
                w.bind("<Button-1>", lambda e, v=value: command(v))


class Switch(tk.Canvas):
    """An on/off switch."""

    def __init__(self, parent, on, command):
        self.w, self.h, pad = px(38), px(20), px(3)
        super().__init__(parent, width=self.w, height=self.h, bg=T["bg"], highlightthickness=0, bd=0)
        self.create_rectangle(0, 0, self.w, self.h, width=0, fill=T["accent"] if on else T["overlay"])
        knob = self.h - 2 * pad
        x = self.w - pad - knob if on else pad
        self.create_rectangle(x, pad, x + knob, pad + knob, width=0, fill=T["on_accent"] if on else T["fg_dim"])
        self.bind("<Button-1>", lambda e: command())


class ListPopup(Popup):
    """A popup with a switch, a live list, a status line and a few links below.

    A subclass has load() (runs in the background, returns the data), rows(), links() and toggle_power()."""

    ROWS = 9          # more than this scrolls
    EVERY = 2500      # ms between looking for changes

    def __init__(self, name, title, backend, width=320):
        super().__init__(name, width)
        self.title_text, self.backend = title, os.path.join(ROOT, "theme", "bin", backend)
        self.data, self.on, self.offset, self.opened = None, None, 0, None
        self.status, self.failed, self.busy = "", False, None
        self.typing = False           # a text field is open: do not rebuild under your fingers
        self.loading = False
        self.bind_all("<Button-4>", lambda e: self.scroll(-1))
        self.bind_all("<Button-5>", lambda e: self.scroll(1))
        self.build()
        self.tick()

    def tick(self):
        self.reload()
        self.after(self.EVERY, self.tick)

    def reload(self):
        if not self.loading:
            self.loading = True
            self.task(self.load, self.loaded)

    def loaded(self, result):
        self.loading = False
        if result is not None and not self.typing and result != (self.on, self.data):
            self.on, self.data = result
            self.build()

    def act(self, key, text, *args, stdin=""):
        """Runs the backend script. Its last line becomes the status. It finishes even if the window closes."""
        if self.busy is not None:
            return
        self.busy, self.status, self.failed, self.opened, self.typing = key, text, False, None, False
        out = tempfile.TemporaryFile("w+")
        env = {**os.environ, "POPUP_PID": str(os.getpid())}
        process = subprocess.Popen([self.backend, *args], stdin=subprocess.PIPE, stdout=out,
                                   stderr=subprocess.DEVNULL, text=True, env=env, start_new_session=True)
        try:
            process.stdin.write(stdin + "\n")
            process.stdin.close()
        except OSError:
            pass

        def finished(code):
            out.seek(0)
            lines = [line for line in out.read().splitlines() if line]
            self.busy, self.failed = None, code != 0
            self.status = lines[-1] if lines else ""
            self.done(code == 0)
            self.build()
            self.reload()
        self.task(process.wait, finished)
        self.build()

    def done(self, ok):
        pass

    # --- drawing
    def scroll(self, step):
        last = max(0, len(self.rows()) - self.ROWS)
        offset = min(max(self.offset + step, 0), last)
        if offset != self.offset and not self.typing:
            self.offset = offset
            self.build()

    def build(self):
        for child in self.body.winfo_children()[1:]:
            child.destroy()
        head = tk.Frame(self.body, bg=T["bg"])
        head.pack(fill="x", pady=(0, px(8)))
        self.label(head, self.title_text, "fg_dim").pack(side="left")
        if self.on is not None:
            Switch(head, self.on, self.toggle_power).pack(side="right")
        rows = self.rows() if self.on else []
        self.offset = min(self.offset, max(0, len(rows) - self.ROWS))
        for row in rows[self.offset:self.offset + self.ROWS]:
            self.row(**row)
        hidden = len(rows) - self.ROWS
        if hidden > 0:
            below = hidden - self.offset
            self.label(self.body, f"scroll for {below} more" if below else "scroll up for the rest", "muted",
                       anchor="w").pack(fill="x", pady=(px(4), 0))
        text = self.status or (self.hint() if self.on else "")
        if text:
            tk.Label(self.body, text=text, bg=T["bg"], fg=T["urgent"] if self.failed else T["fg_dim"], font=self.font,
                     bd=0, padx=0, pady=0, anchor="w", justify="left", wraplength=self.inner).pack(fill="x", pady=(px(10), 0))
        links = self.links() if self.on else []
        for i, (text, command) in enumerate(links):
            self.button(self.body, text, command, "fg_dim", anchor="w").pack(fill="x", pady=(px(10) if i == 0 else 0, 0), ipady=px(3))
        self.place_window()

    def hint(self):
        return ""

    def row(self, key, icon, text, right="", chosen=False, click=None, more=None):
        """One line of the list. more() fills the space below it once it is opened."""
        line = tk.Frame(self.body, bg=T["bg"])
        line.pack(fill="x")
        color = "accent" if chosen else "fg"
        right = "…" if self.busy == key else right
        icon += " "   # the symbols are wider than a letter and would be cut off
        parts = [self.label(line, icon, color)]
        parts[0].pack(side="left", ipady=px(4))
        room = self.inner - self.font.measure(icon) - px(6)
        if more:
            dots = self.button(line, " ··· ", lambda: self.open(key), "fg_dim")
            dots.pack(side="right", ipady=px(4))
            room -= self.font.measure(" ··· ")
        if right:
            parts.append(self.label(line, right, "fg_dim"))
            parts[-1].pack(side="right", padx=(px(8), 0))
            room -= self.font.measure(right) + px(8)
        parts.append(self.label(line, self.fit(text, room), color, anchor="w"))
        parts[-1].pack(side="left", fill="x", expand=True, padx=(px(6), 0), ipady=px(4))

        def light(name):
            for w in [line, *parts]:
                w.configure(bg=T[name])
        for w in [line, *parts]:
            w.bind("<Enter>", lambda e: light("surface"))
            w.bind("<Leave>", lambda e: light("bg"))
            if click:
                w.bind("<Button-1>", lambda e: click())
        if more and self.opened == key:
            box = tk.Frame(self.body, bg=T["bg"])
            box.pack(fill="x", padx=(self.font.measure(icon) + px(6), 0), pady=(0, px(6)))
            more(box)

    def open(self, key):
        """Opens or closes the part below a row."""
        self.opened = None if self.opened == key else key
        self.typing = False
        self.status, self.failed = ("", False) if self.busy is None else (self.status, self.failed)
        self.build()

    def choice(self, box, text, command):
        self.button(box, f" {text} ", command).pack(side="left", padx=(0, px(8)), ipady=px(3))

    def field(self, box, hidden=False, value=""):
        """A text field that already has the focus."""
        self.typing = True
        entry = tk.Entry(box, font=self.font, bg=T["surface"], fg=T["fg"], insertbackground=T["accent"], relief="flat",
                         bd=px(4), highlightthickness=0, selectbackground=T["accent"], selectforeground=T["on_accent"],
                         show="•" if hidden else "")
        entry.insert(0, value)
        entry.pack(fill="x", pady=(px(2), px(4)))
        return entry

    def toggle_power(self):
        self.offset = 0
        self.act("power", "Turning off…" if self.on else "Turning on…", "off" if self.on else "on")


def only_one(name):
    """Ends the program if this popup is already open. Keep the result."""
    lock = open(os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), name + ".lock"), "w")
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        raise SystemExit
    return lock


def output(*command, timeout=5):
    return subprocess.run(command, capture_output=True, text=True, timeout=timeout, stdin=subprocess.DEVNULL).stdout
