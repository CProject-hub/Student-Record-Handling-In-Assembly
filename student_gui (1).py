"""Tkinter GUI for the MASM Student Record System.
Uses the same .dat files. Never run it at the same time as the .exe."""
import os
import re
import struct
import tkinter as tk
from tkinter import ttk, messagebox

FOLDER = os.path.dirname(os.path.abspath(__file__))
STUDENT_FILE = os.path.join(FOLDER, "student_courses.dat")
ADMIN_FILE = os.path.join(FOLDER, "admins.dat")

MAX_STUDENTS, MAX_ADMINS, MAX_COURSES = 200, 10, 6   # must match the .asm
STUDENT = struct.Struct("<I32sI40s8sI240s")          # 332 bytes
COURSE = struct.Struct("<32sI4s")                    # 40 bytes
ADMIN = struct.Struct("<20s20s")                     # 40 bytes
GRADES = [(85, "A"), (80, "A-"), (75, "B+"), (71, "B"), (68, "B-"), (64, "C+"),
          (60, "C"), (57, "C-"), (53, "D+"), (50, "D"), (0, "F")]


# ---------- data ----------
def text(raw):
    return raw.split(b"\0")[0].decode("cp1252", "replace")


def read_records(path, layout):
    if not os.path.exists(path):
        return []
    with open(path, "rb") as f:
        data = f.read()
    if len(data) % layout.size:
        raise ValueError(f"{os.path.basename(path)} is damaged. Nothing was changed.")
    return list(layout.iter_unpack(data))


def write_file(path, data):
    with open(path + ".tmp", "wb") as f:
        f.write(data)
    os.replace(path + ".tmp", path)      # no half-written files


def load_students():
    students = []
    for sid, name, sem, email, gpa, count, block in read_records(STUDENT_FILE, STUDENT):
        courses = [[text(n), m] for n, m, _ in list(COURSE.iter_unpack(block))[:count]]
        students.append(dict(id=sid, name=text(name), semester=sem, email=text(email),
                             gpa=text(gpa), courses=courses))
    return students


def grade(marks):
    return next(g for low, g in GRADES if marks >= low)


def save_students(students):
    data = b""
    for s in students:
        block = b"".join(COURSE.pack(n.encode(), m, grade(m).encode())
                         for n, m in s["courses"])
        data += STUDENT.pack(s["id"], s["name"].encode(), s["semester"],
                             s["email"].encode(), s["gpa"].encode(),
                             len(s["courses"]), block.ljust(240, b"\0"))
    write_file(STUDENT_FILE, data)


# ---------- validation ----------
def check_text(value, label, limit):
    if not value or len(value) > limit or not value.isascii():
        raise ValueError(f"{label}: enter 1 to {limit} plain English characters.")
    return value


def check_number(value, label, low, high):
    if not (value.isdecimal() and low <= int(value) <= high):
        raise ValueError(f"{label}: enter a number from {low} to {high}.")
    return int(value)


def check_details(v):
    check_text(v["name"], "Name", 30)
    semester = check_number(v["semester"], "Semester", 1, 8)
    if not re.fullmatch(r"[^@]+@.+", check_text(v["email"], "Email", 39)):
        raise ValueError("Email: use the form name@example.com.")
    if not re.fullmatch(r"[0-3]\.\d\d|4\.00", v["gpa"]):
        raise ValueError("GPA: use 0.00 to 4.00.")
    return dict(name=v["name"], semester=semester, email=v["email"], gpa=v["gpa"])


def describe(s):
    lines = [f"ID: {s['id']}", f"Name: {s['name']}", f"Semester: {s['semester']}",
             f"Email: {s['email']}", f"GPA: {s['gpa']}", ""]
    lines += [f"{n}: {m} ({grade(m)})" for n, m in s["courses"]] or ["No courses yet."]
    return "\n".join(lines)


# ---------- interface ----------
MAROON, SIENNA, TAN, WHEAT, SHELL = "#8B0000", "#A0522D", "#D2B48C", "#F5DEB3", "#FFF5EE"
INK = "#2E140C"
BODY, BOLD, HEAD = ("Segoe UI", 10), ("Segoe UI", 10, "bold"), ("Georgia", 20)


class App(tk.Tk):
    def __init__(self):
        super().__init__()
        self.title("Student register")
        self.geometry("1100x620")
        self.minsize(980, 560)
        self.configure(bg=SHELL)
        self.apply_style()
        self.students = load_students()
        self.admins = [(text(u), text(p)) for u, p in read_records(ADMIN_FILE, ADMIN)]
        self.page = None
        self.show_login()

    def apply_style(self):
        st = ttk.Style(self)
        st.theme_use("clam")          # the Windows theme ignores custom colours
        st.configure(".", background=SHELL, foreground=INK, font=BODY)
        st.configure("TEntry", fieldbackground="white", bordercolor=TAN, padding=6)
        st.map("TEntry", bordercolor=[("focus", SIENNA)])
        self.button_style("TButton", MAROON, SHELL, SIENNA)
        self.button_style("Side.TButton", MAROON, SHELL, SIENNA, anchor="w")
        self.button_style("Quiet.TButton", WHEAT, INK, TAN)
        st.configure("Treeview", background=SHELL, fieldbackground=SHELL,
                     rowheight=32, borderwidth=0)
        st.map("Treeview", background=[("selected", SIENNA)],
               foreground=[("selected", SHELL)])
        st.configure("Treeview.Heading", background=WHEAT, foreground=MAROON,
                     font=BOLD, relief="flat", padding=8)
        st.map("Treeview.Heading", background=[("active", TAN)])

    def button_style(self, name, bg, fg, hover, anchor="center"):
        st = ttk.Style(self)
        st.configure(name, background=bg, foreground=fg, borderwidth=0, font=BOLD,
                     padding=(14, 9), anchor=anchor, focuscolor=TAN)
        st.map(name, background=[("pressed", hover), ("active", hover)])

    def new_page(self):
        if self.page:
            self.page.destroy()
        self.unbind("<Return>")
        self.page = tk.Frame(self, bg=SHELL)
        self.page.pack(fill="both", expand=True)

    def label(self, parent, value, font=BODY, fg=INK, **options):
        return tk.Label(parent, text=value, font=font, fg=fg, bg=parent["bg"], **options)

    def field(self, parent, caption, secret=False):
        self.label(parent, caption).pack(anchor="w", pady=(10, 3))
        entry = ttk.Entry(parent, width=30, show="*" if secret else "")
        entry.pack(anchor="w")
        return entry

    def attempt(self, action):
        try:
            action()
        except (ValueError, OSError) as error:
            messagebox.showerror("That didn\u2019t work", str(error))

    def form(self, title, fields, submit):
        """fields: (key, label, start value). submit raises ValueError to reject."""
        win = tk.Toplevel(self, bg=SHELL)
        win.title(title)
        win.resizable(False, False)
        win.transient(self)
        box = tk.Frame(win, bg=SHELL, padx=24, pady=18)
        box.pack()
        self.label(box, title, HEAD, MAROON).pack(anchor="w")
        entries = {}
        for key, caption, value in fields:
            entries[key] = self.field(box, caption, key == "password")
            entries[key].insert(0, value)

        def done(_=None):
            try:
                submit({k: e.get().strip() for k, e in entries.items()})
            except (ValueError, OSError) as error:
                messagebox.showerror("Not saved", str(error), parent=win)
                return
            win.destroy()

        ttk.Button(box, text=title, command=done).pack(anchor="e", pady=(16, 0))
        win.bind("<Return>", done)
        entries[fields[0][0]].focus()
        win.grab_set()

    # ----- login -----
    def show_login(self):
        self.new_page()
        side = tk.Frame(self.page, bg=MAROON, width=400)
        side.pack(side="left", fill="y")
        side.pack_propagate(False)
        self.label(side, "Student\nregister", ("Georgia", 34), SHELL,
                   justify="left").place(x=48, rely=0.34)
        for i, colour in enumerate((SIENNA, TAN, WHEAT)):
            tk.Frame(side, bg=colour, height=14).place(relx=0, rely=1, y=-42 + i * 14,
                                                       relwidth=1)
        box = tk.Frame(self.page, bg=SHELL)
        box.place(x=480, rely=0.5, anchor="w")
        self.label(box, "Admin log in", HEAD, MAROON).pack(anchor="w")
        user = self.field(box, "Username")
        password = self.field(box, "Password", secret=True)
        log_in = lambda _=None: self.attempt(
            lambda: self.login(dict(user=user.get().strip(), password=password.get())))
        ttk.Button(box, text="Log in", command=log_in).pack(anchor="w", pady=14)
        tk.Frame(box, bg=TAN, height=1).pack(fill="x", pady=14)
        self.label(box, "Students", BOLD, SIENNA).pack(anchor="w")
        sid = self.field(box, "Your student ID")
        show = lambda _=None: self.attempt(lambda: messagebox.showinfo(
            "Your record", describe(self.find(sid.get().strip()))))
        ttk.Button(box, text="Show my record", style="Quiet.TButton",
                   command=show).pack(anchor="w", pady=10)
        user.bind("<Return>", log_in)
        password.bind("<Return>", log_in)
        sid.bind("<Return>", show)
        user.focus()

    def login(self, v):
        account = (v["user"], v["password"])
        if account != ("admin", "1234") and account not in self.admins:
            raise ValueError("Incorrect username or password.")
        self.show_main(v["user"] == "admin")

    # ----- main screen -----
    def show_main(self, is_main):
        self.new_page()
        rail = tk.Frame(self.page, bg=MAROON, padx=12, pady=18)
        rail.pack(side="left", fill="y")
        self.label(rail, "Student\nregister", ("Georgia", 17), SHELL,
                   justify="left").pack(anchor="w", padx=12, pady=(0, 18))
        actions = [("Add student", self.add), ("Edit student", self.update_student),
                   ("Add course", self.add_course), ("Delete student", self.delete),
                   ("Sort by ID", self.sort)]
        if is_main:
            actions += [("Add admin", self.add_admin), ("View admins", self.view_admins)]
        for caption, command in actions:
            ttk.Button(rail, text=caption, command=command, width=14,
                       style="Side.TButton").pack(fill="x", pady=1)
        ttk.Button(rail, text="Log out", command=self.show_login,
                   style="Quiet.TButton").pack(side="bottom", fill="x")

        panel = tk.Frame(self.page, bg=WHEAT, width=270, padx=20, pady=22)
        panel.pack(side="right", fill="y")
        panel.pack_propagate(False)
        self.label(panel, "Record", HEAD, MAROON).pack(anchor="w")
        tk.Frame(panel, bg=SIENNA, height=2).pack(fill="x", pady=10)
        self.record = self.label(panel, "", justify="left", anchor="nw", wraplength=230)
        self.record.pack(fill="both", expand=True)

        main = tk.Frame(self.page, bg=SHELL, padx=18, pady=18)
        main.pack(side="left", fill="both", expand=True)
        top = tk.Frame(main, bg=SHELL)
        top.pack(fill="x", pady=(0, 14))
        self.count = self.label(top, "", HEAD, MAROON)
        self.count.pack(side="left")
        self.query = ttk.Entry(top, width=14)
        ttk.Button(top, text="Find ID", style="Quiet.TButton",
                   command=self.search).pack(side="right")
        self.query.pack(side="right", padx=8)
        self.query.bind("<Return>", lambda _: self.search())

        columns = ("ID", "Name", "Semester", "GPA", "Courses")
        self.table = ttk.Treeview(main, columns=columns, show="headings",
                                  selectmode="browse")
        for c, width in zip(columns, (80, 180, 70, 60, 65)):
            self.table.heading(c, text=c, anchor="w")
            self.table.column(c, width=width, minwidth=50)
        self.table.tag_configure("band", background="#FBEBD6")
        self.table.pack(fill="both", expand=True)
        self.table.bind("<<TreeviewSelect>>", lambda _: self.show_record())
        self.refresh()

    def refresh(self):
        chosen = self.table.selection()
        self.table.delete(*self.table.get_children())
        for row, s in enumerate(self.students):
            self.table.insert("", "end", iid=str(s["id"]), tags=("band",) if row % 2 else (),
                              values=(s["id"], s["name"], s["semester"], s["gpa"],
                                      len(s["courses"])))
        if chosen and self.table.exists(chosen[0]):
            self.table.selection_set(chosen[0])
        total = len(self.students)
        self.count.config(text=f"{total} student{'' if total == 1 else 's'}")
        self.show_record()

    def show_record(self):
        chosen = self.table.selection()
        if chosen:
            value = describe(self.find(chosen[0]))
        elif self.students:
            value = "Click a student to see their courses and grades."
        else:
            value = "No students yet. Use Add student to create one."
        self.record.config(text=value)

    def commit(self):
        save_students(self.students)
        self.refresh()

    def find(self, value):
        sid = check_number(value, "Student ID", 0, 4294967295)
        for s in self.students:
            if s["id"] == sid:
                return s
        raise ValueError("Student not found.")

    def selected(self):
        chosen = self.table.selection()
        if chosen:
            return self.find(chosen[0])
        messagebox.showinfo("Select a student", "Click a student in the table first.")

    def add(self):
        def submit(v):
            if len(self.students) >= MAX_STUDENTS:
                raise ValueError("Student storage is full.")
            sid = check_number(v["id"], "Student ID", 1, 2147483647)
            if any(s["id"] == sid for s in self.students):
                raise ValueError("That Student ID already exists.")
            self.students.append(dict(id=sid, courses=[], **check_details(v)))
            self.commit()

        self.form("Add student", [("id", "Student ID", ""), ("name", "Name", ""),
                  ("semester", "Semester (1-8)", ""), ("email", "Email", ""),
                  ("gpa", "GPA (0.00-4.00)", "")], submit)

    def update_student(self):
        if not (s := self.selected()):
            return
        fields = [(k, k.title(), str(s[k])) for k in ("name", "semester", "email", "gpa")]
        fields += [(f"c{i}", f"Marks: {n}", str(m)) for i, (n, m) in enumerate(s["courses"])]

        def submit(v):
            details = check_details(v)
            marks = [check_number(v[f"c{i}"], n, 0, 100)
                     for i, (n, _) in enumerate(s["courses"])]
            s.update(details)          # only after every field passed
            for course, m in zip(s["courses"], marks):
                course[1] = m
            self.commit()

        self.form("Save changes", fields, submit)

    def delete(self):
        s = self.selected()
        if s and messagebox.askyesno("Delete", f"Delete {s['name']} (ID {s['id']})?"):
            self.students.remove(s)
            self.commit()

    def add_course(self):
        if not (s := self.selected()):
            return

        def submit(v):
            if len(s["courses"]) >= MAX_COURSES:
                raise ValueError("Student already has 6 courses.")
            name = check_text(v["course"], "Course", 31)
            if any(n == name for n, _ in s["courses"]):
                raise ValueError("This student already has that course.")
            s["courses"].append([name, check_number(v["marks"], "Marks", 0, 100)])
            self.commit()

        self.form("Add course", [("course", "Course", ""), ("marks", "Marks", "")], submit)

    def search(self):
        def go():
            s = self.find(self.query.get().strip())
            self.table.selection_set(str(s["id"]))
            self.table.see(str(s["id"]))

        self.attempt(go)

    def sort(self):
        self.students.sort(key=lambda s: s["id"])
        self.commit()

    def add_admin(self):
        def submit(v):
            user = check_text(v["user"], "Username", 19)
            password = check_text(v["password"], "Password", 19)
            if len(self.admins) >= MAX_ADMINS:
                raise ValueError("Admin storage is full.")
            if user in ("admin", "exit", "student") or any(u == user for u, _ in self.admins):
                raise ValueError("That username is not available.")
            admins = self.admins + [(user, password)]
            write_file(ADMIN_FILE, b"".join(
                ADMIN.pack(u.encode("cp1252"), p.encode("cp1252")) for u, p in admins))
            self.admins = admins

        self.form("Add admin", [("user", "Username", ""), ("password", "Password", "")], submit)

    def view_admins(self):
        names = ["admin (main admin)"] + [u for u, _ in self.admins]
        messagebox.showinfo("Admin accounts", "\n".join(names))


if __name__ == "__main__":
    try:
        App().mainloop()
    except (ValueError, OSError) as error:
        messagebox.showerror("Cannot start", str(error))
